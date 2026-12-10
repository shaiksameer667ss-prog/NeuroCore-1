`timescale 1ns/1ps

module neurocore_shared_parallel_ref_opt #(parameter integer N = 8) (

    input wire clk,
    input wire rst_n,

    // Eight 16-bit external input channels.
    // Channel 0 occupies bits [15:0].
    input wire [N*16-1:0] external_inputs_flat,

    // One spike output per neuron.
    output wire [N-1:0] spikes,

    // Eight membrane voltage values.
    output wire [N*16-1:0] voltage_flat,

    // Eight learned synaptic weights.
    output wire [N*16-1:0] weights_flat

);


    // ==============================================
    // INTERNAL NEURON SIGNALS
    // ==============================================

    wire signed [15:0] neuron_voltage [0:N-1];

    reg signed [15:0] neuron_input [0:N-1];


    // ==============================================
    // INTERNAL SYNAPSE SIGNALS
    // ==============================================

    wire signed [15:0] synaptic_weight [0:N-1];

    wire signed [23:0] pre_trace [0:N-1];

    wire signed [23:0] post_trace [0:N-1];


    // ==============================================
    // EVENT ROUTER ACCUMULATORS
    // ==============================================

    reg signed [31:0] synaptic_sum [0:N-1];

    reg signed [31:0] total_input;

    integer i;


    // ==============================================
    // CIRCULAR EVENT ROUTER
    // ==============================================

    // Connections:
    //
    // Neuron 0 -> Neuron 1
    // Neuron 1 -> Neuron 2
    // Neuron 2 -> Neuron 3
    // Neuron 3 -> Neuron 4
    // Neuron 4 -> Neuron 5
    // Neuron 5 -> Neuron 6
    // Neuron 6 -> Neuron 7
    // Neuron 7 -> Neuron 0
    //
    // Active spikes are multiplied by their
    // corresponding synaptic weights.
    //
    // Multiple incoming events are accumulated.

    always @* begin

        // Clear all accumulators.
        for (i = 0; i < N; i = i + 1) begin

            synaptic_sum[i] = 32'sd0;

        end


        // Route each active spike.
        for (i = 0; i < N; i = i + 1) begin

            if (spikes[i]) begin

                if (i == N-1) begin

                    synaptic_sum[0] =
                        synaptic_sum[0]
                        + {{16{synaptic_weight[i][15]}},
                           synaptic_weight[i]};

                end

                else begin

                    synaptic_sum[i+1] =
                        synaptic_sum[i+1]
                        + {{16{synaptic_weight[i][15]}},
                           synaptic_weight[i]};

                end

            end

        end


        // Add external inputs and saturate to 16 bits.
        for (i = 0; i < N; i = i + 1) begin

            total_input =
                synaptic_sum[i]
                + {{16{external_inputs_flat[i*16+15]}},
                   external_inputs_flat[i*16 +: 16]};

            if (total_input > 32'sd32767) begin

                neuron_input[i] = 16'sh7FFF;

            end

            else if (total_input < -32'sd32768) begin

                neuron_input[i] = 16'sh8000;

            end

            else begin

                neuron_input[i] = total_input[15:0];

            end

        end

    end


    // ==============================================
    // EIGHT NEURON CORES
    // ==============================================

    genvar n;

    generate

        for (n = 0; n < N; n = n + 1) begin : NEURON_BANK

            lif_neuron #(

                // Threshold = approximately 0.60.
                .THRESHOLD_Q(16'sd2458),

                .LEAK_Q(16'sd3686),

                .REST_Q(16'sd0),

                .RESET_Q(16'sd0),

                .REFRACTORY_STEPS(2)

            ) neuron_core (

                .clk(clk),

                .rst_n(rst_n),

                .input_current_q(neuron_input[n]),

                .voltage_q(neuron_voltage[n]),

                .spike(spikes[n])

            );


            // Pack voltage into the output bus.
            assign voltage_flat[n*16 +: 16] =
                neuron_voltage[n];

        end

    endgenerate


    // ==============================================
    // EIGHT LEARNING SYNAPSES
    // ==============================================

    genvar e;

    generate

        for (e = 0; e < N; e = e + 1) begin : SYNAPSE_BANK

            stdp_synapse_opt #(

                .INITIAL_WEIGHT_Q(16'sd2867),

                .A_PLUS_Q(16'sd205),

                .A_MINUS_Q(16'sd102),

                .PRE_DECAY_Q(16'sd3896),

                .POST_DECAY_Q(16'sd3896),

                .MIN_WEIGHT_Q(16'sd0),

                .MAX_WEIGHT_Q(16'sd4096)

            ) synaptic_connection (

                .clk(clk),

                .rst_n(rst_n),

                .pre_spike(spikes[e]),

                // Connect to the next neuron.
                .post_spike(spikes[(e+1)%N]),

                .weight_q(synaptic_weight[e]),

                .pre_trace_q(pre_trace[e]),

                .post_trace_q(post_trace[e])

            );


            // Pack synaptic weight into output bus.
            assign weights_flat[e*16 +: 16] =
                synaptic_weight[e];

        end

    endgenerate


endmodule
