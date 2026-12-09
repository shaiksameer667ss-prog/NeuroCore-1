`timescale 1ns/1ps

module neurocore_pair (

    input wire clk,
    input wire rst_n,

    // External signal entering Neuron A.
    input wire signed [15:0] input_current_pre_q,

    // Neuron outputs.
    output wire pre_spike,
    output wire post_spike,

    output wire signed [15:0] pre_voltage_q,
    output wire signed [15:0] post_voltage_q,

    // Synaptic learning information.
    output wire signed [15:0] synaptic_weight_q,

    output wire signed [23:0] pre_trace_q,
    output wire signed [23:0] post_trace_q

);


    // ==============================================
    // 1. EVENT ROUTING
    // ==============================================

    // When Neuron A fires, its spike activates
    // the weighted connection to Neuron B.

    wire signed [15:0] routed_current_q;

    assign routed_current_q =
        pre_spike
        ? synaptic_weight_q
        : 16'sd0;


    // ==============================================
    // 2. NEURON A
    // ==============================================

    lif_neuron #(

        .THRESHOLD_Q(16'sd4096),

        .LEAK_Q(16'sd3686),

        .REST_Q(16'sd0),

        .RESET_Q(16'sd0),

        .REFRACTORY_STEPS(2)

    ) neuron_a (

        .clk(clk),

        .rst_n(rst_n),

        .input_current_q(input_current_pre_q),

        .voltage_q(pre_voltage_q),

        .spike(pre_spike)

    );


    // ==============================================
    // 3. NEURON B
    // ==============================================

    // Threshold is 0.60 in Q3.12.
    // This allows a synaptic weight of 0.70
    // to activate Neuron B.

    lif_neuron #(

        .THRESHOLD_Q(16'sd2458),

        .LEAK_Q(16'sd3686),

        .REST_Q(16'sd0),

        .RESET_Q(16'sd0),

        .REFRACTORY_STEPS(2)

    ) neuron_b (

        .clk(clk),

        .rst_n(rst_n),

        .input_current_q(routed_current_q),

        .voltage_q(post_voltage_q),

        .spike(post_spike)

    );


    // ==============================================
    // 4. LEARNING SYNAPSE
    // ==============================================

    stdp_synapse #(

        .INITIAL_WEIGHT_Q(16'sd2867),

        .A_PLUS_Q(16'sd205),

        .A_MINUS_Q(16'sd102),

        .PRE_DECAY_Q(16'sd3896),

        .POST_DECAY_Q(16'sd3896),

        .MIN_WEIGHT_Q(16'sd0),

        .MAX_WEIGHT_Q(16'sd4096)

    ) synapse_ab (

        .clk(clk),

        .rst_n(rst_n),

        .pre_spike(pre_spike),

        .post_spike(post_spike),

        .weight_q(synaptic_weight_q),

        .pre_trace_q(pre_trace_q),

        .post_trace_q(post_trace_q)

    );


endmodule
