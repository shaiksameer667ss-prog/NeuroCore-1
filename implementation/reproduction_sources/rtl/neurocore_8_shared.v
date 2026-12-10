`timescale 1ns/1ps

module neurocore_8_shared (

    input wire clk,
    input wire rst_n,

    // One-cycle request to perform a logical network step.
    input wire step_start,

    input wire [127:0] external_inputs_flat,

    output wire busy,
    output reg step_done,

    output wire [7:0] spikes,

    output wire [127:0] voltage_flat,

    output wire [127:0] weights_flat

);


    // ==============================================
    // 1. NETWORK SCHEDULER
    // ==============================================

    localparam [2:0]

        ST_IDLE       = 3'd0,

        ST_NEURON     = 3'd1,

        ST_CAPTURE    = 3'd2,

        ST_WAIT_LEARN = 3'd3;


    reg [2:0] state;


    assign busy = (state != ST_IDLE);


    wire neuron_step_enable;

    assign neuron_step_enable =
        (state == ST_NEURON);


    wire learning_start;

    assign learning_start =
        (state == ST_CAPTURE);


    // ==============================================
    // 2. STORED INPUTS AND PREVIOUS SPIKES
    // ==============================================

    reg [127:0] external_latched;

    reg [127:0] pending_synaptic_inputs;

    reg [7:0] previous_spikes;

    reg [7:0] current_spikes_latched;


    // The shared learning engine updates the spike
    // history from the preceding logical network step.
    //
    // This preserves the timing of the original
    // parallel architecture.

    wire [7:0] learning_post_spikes;

    assign learning_post_spikes =
        {previous_spikes[0], previous_spikes[7:1]};


    // ==============================================
    // 3. INPUT SUMMATION
    // ==============================================

    function signed [15:0] sat_add16;

        input signed [15:0] a;
        input signed [15:0] b;

        reg signed [16:0] sum;

        begin

            sum = {a[15], a} + {b[15], b};

            if (sum > 17'sd32767)
                sat_add16 = 16'sh7FFF;

            else if (sum < -17'sd32768)
                sat_add16 = 16'sh8000;

            else
                sat_add16 = sum[15:0];

        end

    endfunction


    wire [127:0] neuron_inputs;

    genvar i;

    generate

        for (i = 0; i < 8; i = i + 1) begin : INPUT_BANK

            assign neuron_inputs[i*16 +: 16] =
                sat_add16(
                    $signed(external_latched[i*16 +: 16]),
                    $signed(pending_synaptic_inputs[i*16 +: 16])
                );

        end

    endgenerate


    // ==============================================
    // 4. EIGHT CLOCK-ENABLED NEURONS
    // ==============================================

    wire signed [15:0] neuron_voltage [0:7];


    genvar n;

    generate

        for (n = 0; n < 8; n = n + 1) begin : NEURON_BANK

            lif_neuron_ce #(

                .THRESHOLD_Q(16'sd2458),

                .LEAK_Q(16'sd3686),

                .REST_Q(16'sd0),

                .RESET_Q(16'sd0),

                .REFRACTORY_STEPS(2)

            ) neuron_core (

                .clk(clk),

                .rst_n(rst_n),

                .step_enable(neuron_step_enable),

                .input_current_q(
                    $signed(neuron_inputs[n*16 +: 16])
                ),

                .voltage_q(neuron_voltage[n]),

                .spike(spikes[n])

            );


            assign voltage_flat[n*16 +: 16] =
                neuron_voltage[n];

        end

    endgenerate


    // ==============================================
    // 5. CAPTURE CURRENT NEURON SPIKES
    // ==============================================

    // Each target receives an event from its previous
    // neuron in the circular ring.

    wire [127:0] routed_currents;

    genvar r;

    generate

        for (r = 0; r < 8; r = r + 1) begin : ROUTER

            localparam integer SOURCE_INDEX = (r + 7) % 8;

            assign routed_currents[r*16 +: 16] =

                current_spikes_latched[SOURCE_INDEX]

                ? weights_flat[SOURCE_INDEX*16 +: 16]

                : 16'sd0;

        end

    endgenerate


    // ==============================================
    // 6. SHARED STDP ENGINE
    // ==============================================

    wire learning_busy;

    wire learning_done;


    stdp_shared_engine #(

        .SYNAPSE_COUNT(8),

        .INITIAL_WEIGHT_Q(16'sd2867),

        .A_PLUS_Q(16'sd205),

        .A_MINUS_Q(16'sd102),

        .PRE_DECAY_Q(16'sd3896),

        .POST_DECAY_Q(16'sd3896),

        .MIN_WEIGHT_Q(16'sd0),

        .MAX_WEIGHT_Q(16'sd4096)

    ) learning_engine (

        .clk(clk),

        .rst_n(rst_n),

        .start(learning_start),

        .pre_spikes(previous_spikes),

        .post_spikes(learning_post_spikes),

        .busy(learning_busy),

        .done(learning_done),

        .weights_flat(weights_flat),

        .pre_traces_flat(),

        .post_traces_flat()

    );


    // ==============================================
    // 7. NETWORK STEP CONTROL
    // ==============================================

    always @(posedge clk) begin

        if (!rst_n) begin

            state <= ST_IDLE;

            external_latched <= 128'd0;

            pending_synaptic_inputs <= 128'd0;

            previous_spikes <= 8'd0;

            current_spikes_latched <= 8'd0;

            step_done <= 1'b0;

        end

        else begin

            // Completion is a one-cycle pulse.
            step_done <= 1'b0;


            case (state)


                // ----------------------------------
                // IDLE: ACCEPT EXTERNAL INPUT
                // ----------------------------------

                ST_IDLE: begin

                    if (step_start) begin

                        external_latched <=
                            external_inputs_flat;

                        state <= ST_NEURON;

                    end

                end


                // ----------------------------------
                // UPDATE ALL EIGHT NEURONS ONCE
                // ----------------------------------

                ST_NEURON: begin

                    state <= ST_CAPTURE;

                end


                // ----------------------------------
                // CAPTURE THE NEW SPIKE VECTOR
                // ----------------------------------

                ST_CAPTURE: begin

                    current_spikes_latched <= spikes;

                    // The learning engine samples the OLD
                    // previous_spikes value on this same edge.
                    // This preserves parallel-model timing.
                    previous_spikes <= spikes;

                    state <= ST_WAIT_LEARN;

                end


                // ----------------------------------
                // WAIT FOR ALL EIGHT STDP UPDATES
                // ----------------------------------

                ST_WAIT_LEARN: begin

                    if (learning_done) begin

                        // The weights have now completed
                        // their updates. Route the captured
                        // spikes using the UPDATED weights.
                        pending_synaptic_inputs <=
                            routed_currents;

                        state <= ST_IDLE;

                        step_done <= 1'b1;

                    end

                end


                default: begin

                    state <= ST_IDLE;

                end

            endcase

        end

    end


endmodule
