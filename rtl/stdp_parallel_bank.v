`timescale 1ns/1ps

module stdp_parallel_bank_opt (

    input wire clk,
    input wire rst_n,

    input wire [7:0] pre_spikes,
    input wire [7:0] post_spikes,

    output wire [127:0] weights_flat,

    output wire [191:0] pre_traces_flat,

    output wire [191:0] post_traces_flat

);

    genvar k;

    generate

        for (k = 0; k < 8; k = k + 1) begin : PARALLEL_SYNAPSES

            stdp_synapse_opt #(

                .INITIAL_WEIGHT_Q(16'sd2867),

                .A_PLUS_Q(16'sd205),

                .A_MINUS_Q(16'sd102),

                .PRE_DECAY_Q(16'sd3896),

                .POST_DECAY_Q(16'sd3896),

                .MIN_WEIGHT_Q(16'sd0),

                .MAX_WEIGHT_Q(16'sd4096)

            ) reference_synapse (

                .clk(clk),

                .rst_n(rst_n),

                .pre_spike(pre_spikes[k]),

                .post_spike(post_spikes[k]),

                .weight_q(weights_flat[k*16 +: 16]),

                .pre_trace_q(pre_traces_flat[k*24 +: 24]),

                .post_trace_q(post_traces_flat[k*24 +: 24])

            );

        end

    endgenerate

endmodule
