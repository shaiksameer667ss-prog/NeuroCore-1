`timescale 1ns/1ps

module neurocore_pair_tb;


    reg clk;

    reg rst_n;

    reg signed [15:0] input_current_pre_q;


    wire pre_spike;

    wire post_spike;


    wire signed [15:0] pre_voltage_q;

    wire signed [15:0] post_voltage_q;


    wire signed [15:0] synaptic_weight_q;


    wire signed [23:0] pre_trace_q;

    wire signed [23:0] post_trace_q;


    integer errors;


    // ==============================================
    // INTEGRATED NEUROCORE
    // ==============================================

    neurocore_pair dut (

        .clk(clk),

        .rst_n(rst_n),

        .input_current_pre_q(input_current_pre_q),

        .pre_spike(pre_spike),

        .post_spike(post_spike),

        .pre_voltage_q(pre_voltage_q),

        .post_voltage_q(post_voltage_q),

        .synaptic_weight_q(synaptic_weight_q),

        .pre_trace_q(pre_trace_q),

        .post_trace_q(post_trace_q)

    );


    // ==============================================
    // CLOCK GENERATOR
    // ==============================================

    initial begin

        clk = 1'b0;

        forever #5 clk = ~clk;

    end


    // ==============================================
    // MAIN TEST
    // ==============================================

    initial begin

        rst_n = 1'b0;

        input_current_pre_q = 16'sd0;

        errors = 0;


        $dumpfile("build/neurocore_pair.vcd");

        $dumpvars(0, neurocore_pair_tb);


        // Apply synchronous reset.
        repeat (2) @(posedge clk);


        @(negedge clk);

        rst_n = 1'b1;


        $display("");

        $display("================================================");

        $display("       NEUROCORE-1 INTEGRATED HARDWARE");

        $display("================================================");

        $display("");

        $display("Step | A spike | B spike | A voltage | B voltage | Weight");

        $display("---------------------------------------------------------");


        // ==========================================
        // STEP 1: STIMULATE NEURON A
        // ==========================================

        @(negedge clk);

        // 1.2 in Q3.12.
        input_current_pre_q = 16'sd4915;


        @(posedge clk);

        #1;


        $display(
            "  1  |    %b    |    %b    | %8d | %8d | %0d",
            pre_spike,
            post_spike,
            $signed(pre_voltage_q),
            $signed(post_voltage_q),
            $signed(synaptic_weight_q)
        );


        if (pre_spike !== 1'b1) begin

            $display("FAIL: Neuron A did not spike.");

            errors = errors + 1;

        end
        else begin

            $display("PASS: Neuron A generated a spike.");

        end


        if (post_spike !== 1'b0) begin

            $display("FAIL: Neuron B fired before event routing.");

            errors = errors + 1;

        end
        else begin

            $display("PASS: Event routing delay is correct.");

        end


        // ==========================================
        // STEP 2: ROUTE SIGNAL TO NEURON B
        // ==========================================

        @(negedge clk);

        input_current_pre_q = 16'sd0;


        @(posedge clk);

        #1;


        $display(
            "  2  |    %b    |    %b    | %8d | %8d | %0d",
            pre_spike,
            post_spike,
            $signed(pre_voltage_q),
            $signed(post_voltage_q),
            $signed(synaptic_weight_q)
        );


        if (post_spike !== 1'b1) begin

            $display("FAIL: Neuron B did not receive the event.");

            errors = errors + 1;

        end
        else begin

            $display("PASS: Neuron B received and fired from the event.");

        end


        if (synaptic_weight_q !== 16'sd2867) begin

            $display("FAIL: Initial weight changed unexpectedly.");

            errors = errors + 1;

        end
        else begin

            $display("PASS: Initial connection weight is correct.");

        end


        // ==========================================
        // STEP 3: STDP LEARNING UPDATE
        // ==========================================

        @(posedge clk);

        #1;


        $display(
            "  3  |    %b    |    %b    | %8d | %8d | %0d",
            pre_spike,
            post_spike,
            $signed(pre_voltage_q),
            $signed(post_voltage_q),
            $signed(synaptic_weight_q)
        );


        if (synaptic_weight_q !== 16'sd3062) begin

            $display("FAIL: Synaptic weight did not update correctly.");

            errors = errors + 1;

        end
        else begin

            $display("PASS: STDP strengthened the connection.");

        end


        // ==========================================
        // STEP 4: TRACE VERIFICATION
        // ==========================================

        if (
            pre_trace_q !== 24'sd3896 ||
            post_trace_q !== 24'sd4096
        ) begin

            $display("FAIL: Integrated synaptic traces.");

            errors = errors + 1;

        end
        else begin

            $display("PASS: Synaptic traces updated correctly.");

        end


        // ==========================================
        // FINAL RESULT
        // ==========================================

        $display("");

        $display("================================================");

        $display("INITIAL WEIGHT: 2867");

        $display("FINAL WEIGHT:   %0d", synaptic_weight_q);

        $display("TOTAL ERRORS:   %0d", errors);

        $display("================================================");


        if (errors == 0) begin

            $display("");

            $display("INTEGRATED NEUROCORE HARDWARE: PASS");

            $display("Neuron A -> Synapse -> Neuron B verified.");

            $display("STDP learning successfully integrated.");

            $finish;

        end

        else begin

            $fatal(1, "INTEGRATED HARDWARE TEST FAILED");

        end

    end


    // Watchdog.
    initial begin

        #2000;

        $fatal(1, "Simulation timeout.");

    end


endmodule
