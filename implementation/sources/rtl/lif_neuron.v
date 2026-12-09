`timescale 1ns/1ps

module lif_neuron #(

    // Q3.12 fixed-point configuration.
    parameter signed [15:0] THRESHOLD_Q = 16'sd4096,
    parameter signed [15:0] LEAK_Q      = 16'sd3686,
    parameter signed [15:0] REST_Q      = 16'sd0,
    parameter signed [15:0] RESET_Q     = 16'sd0,

    parameter integer REFRACTORY_STEPS = 2

)(

    input  wire clk,
    input  wire rst_n,

    input  wire signed [15:0] input_current_q,

    output reg signed [15:0] voltage_q,
    output reg spike

);

    // Calculate the minimum width needed for the counter.
    localparam integer REFRACTORY_WIDTH =
        (REFRACTORY_STEPS < 1)
        ? 1
        : $clog2(REFRACTORY_STEPS + 1);

    // Internal refractory counter.
    reg [REFRACTORY_WIDTH-1:0] refractory_count;


    // ==============================================
    // SATURATING 16-BIT ADDITION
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


    // ==============================================
    // SATURATING 16-BIT SUBTRACTION
    // ==============================================

    function signed [15:0] sat_sub16;

        input signed [15:0] a;
        input signed [15:0] b;

        reg signed [16:0] difference;

        begin

            difference = {a[15], a} - {b[15], b};

            if (difference > 17'sd32767)
                sat_sub16 = 16'sh7FFF;

            else if (difference < -17'sd32768)
                sat_sub16 = 16'sh8000;

            else
                sat_sub16 = difference[15:0];

        end

    endfunction


    // ==============================================
    // Q3.12 FIXED-POINT MULTIPLICATION
    // ==============================================

    function signed [15:0] qmul16;

        input signed [15:0] a;
        input signed [15:0] b;

        reg signed [31:0] product;
        reg signed [31:0] rounded;

        begin

            // Q12 x Q12 produces a Q24 intermediate.
            product = a * b;

            // Round to nearest integer before shifting.
            if (product >= 0)
                rounded =
                    (product + 32'sd2048) >>> 12;

            else
                rounded =
                    -(((-product + 32'sd2048) >>> 12));

            // Saturate the result.
            if (rounded > 32'sd32767)
                qmul16 = 16'sh7FFF;

            else if (rounded < -32'sd32768)
                qmul16 = 16'sh8000;

            else
                qmul16 = rounded[15:0];

        end

    endfunction


    // ==============================================
    // MEMBRANE VOLTAGE CALCULATION
    // ==============================================

    wire signed [15:0] voltage_delta_q;

    wire signed [15:0] leaked_delta_q;

    wire signed [15:0] integrated_q;

    wire signed [15:0] next_voltage_q;


    assign voltage_delta_q =
        sat_sub16(voltage_q, REST_Q);


    assign leaked_delta_q =
        qmul16(LEAK_Q, voltage_delta_q);


    assign integrated_q =
        sat_add16(leaked_delta_q, input_current_q);


    assign next_voltage_q =
        sat_add16(REST_Q, integrated_q);


    // ==============================================
    // CLOCKED NEURON STATE MACHINE
    // ==============================================

    // Active-low synchronous reset.
    always @(posedge clk) begin

        if (!rst_n) begin

            voltage_q <= REST_Q;
            spike <= 1'b0;
            refractory_count <= 0;

        end

        else begin

            // Spike is a one-clock-cycle pulse.
            spike <= 1'b0;


            // --------------------------------------
            // REFRACTORY PERIOD
            // --------------------------------------

            if (refractory_count != 0) begin

                refractory_count <=
                    refractory_count - 1'b1;

                voltage_q <= RESET_Q;

            end


            // --------------------------------------
            // THRESHOLD DETECTION
            // --------------------------------------

            else if (next_voltage_q >= THRESHOLD_Q) begin

                // Generate output spike.
                spike <= 1'b1;

                // Reset membrane voltage.
                voltage_q <= RESET_Q;

                // Start refractory timer.
                refractory_count <= REFRACTORY_STEPS;

            end


            // --------------------------------------
            // NORMAL MEMBRANE OPERATION
            // --------------------------------------

            else begin

                voltage_q <= next_voltage_q;

            end

        end

    end

endmodule
