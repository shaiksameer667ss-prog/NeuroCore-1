`timescale 1ns/1ps

module neurocore_shared_bram_fullopt_top #(parameter integer N = 8) (

    input wire clk,
    input wire rst_n,
    input wire step_start,

    input wire [N-1:0] event_inputs,

    output wire busy,
    output wire step_done,

    output wire [N-1:0] spikes

);

    // Convert each external event into Q3.12 current.
    wire [N*16-1:0] external_inputs_flat;

    wire [N*16-1:0] internal_voltage;
    wire [N*16-1:0] internal_weights;

    genvar i;

    generate

        for (i = 0; i < N; i = i + 1) begin : INPUT_CONVERSION

            assign external_inputs_flat[i*16 +: 16] =
                event_inputs[i]
                ? 16'sd4915
                : 16'sd0;

        end

    endgenerate


    // Main eight-neuron shared network.
    neurocore_shared_bram_fullopt #(.N(N)) core (

        .clk(clk),

        .rst_n(rst_n),

        .step_start(step_start),

        .external_inputs_flat(external_inputs_flat),

        .busy(busy),

        .step_done(step_done),

        .spikes(spikes),

        .voltage_flat(internal_voltage),

        .weights_flat(internal_weights)

    );

endmodule
