`timescale 1ns/1ps

module stdp_synapse_compare_tb;

    reg clk;
    reg rst_n;

    reg pre_spike;
    reg post_spike;

    wire signed [15:0] ref_weight;
    wire signed [15:0] opt_weight;

    wire signed [23:0] ref_pre_trace;
    wire signed [23:0] opt_pre_trace;

    wire signed [23:0] ref_post_trace;
    wire signed [23:0] opt_post_trace;

    integer errors;
    integer i;

    // Original multiplier-based synapse.
    stdp_synapse reference (

        .clk(clk),
        .rst_n(rst_n),

        .pre_spike(pre_spike),
        .post_spike(post_spike),

        .weight_q(ref_weight),

        .pre_trace_q(ref_pre_trace),
        .post_trace_q(ref_post_trace)

    );

    // Shift-add optimised synapse.
    stdp_synapse_opt optimized (

        .clk(clk),
        .rst_n(rst_n),

        .pre_spike(pre_spike),
        .post_spike(post_spike),

        .weight_q(opt_weight),

        .pre_trace_q(opt_pre_trace),
        .post_trace_q(opt_post_trace)

    );

    // Clock generation.
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Main equivalence test.
    initial begin

        rst_n = 0;
        pre_spike = 0;
        post_spike = 0;
        errors = 0;

        $dumpfile("build/stdp_synapse_compare.vcd");
        $dumpvars(0, stdp_synapse_compare_tb);

        repeat (2) @(posedge clk);

        @(negedge clk);
        rst_n = 1;

        $display("");
        $display("==============================================");
        $display(" REFERENCE VS OPTIMISED STDP");
        $display("==============================================");

        // Run 256 deterministic spike combinations.
        for (i = 0; i < 256; i = i + 1) begin

            @(negedge clk);

            // Repeatable mixed spike activity.
            case (i % 8)

                0: begin pre_spike = 1; post_spike = 0; end
                1: begin pre_spike = 0; post_spike = 0; end
                2: begin pre_spike = 0; post_spike = 1; end
                3: begin pre_spike = 0; post_spike = 0; end
                4: begin pre_spike = 0; post_spike = 1; end
                5: begin pre_spike = 1; post_spike = 0; end
                6: begin pre_spike = 1; post_spike = 1; end
                7: begin pre_spike = 0; post_spike = 0; end

            endcase

            @(posedge clk);
            #1;

            // Compare every state variable exactly.
            if (
                ref_weight !== opt_weight ||
                ref_pre_trace !== opt_pre_trace ||
                ref_post_trace !== opt_post_trace
            ) begin

                $display(
                    "MISMATCH at cycle %0d: ref_weight=%0d opt_weight=%0d",
                    i,
                    $signed(ref_weight),
                    $signed(opt_weight)
                );

                errors = errors + 1;

            end

            if ((i % 32) == 0) begin

                $display(
                    "Cycle %0d: weight=%0d",
                    i,
                    $signed(opt_weight)
                );

            end

        end

        $display("");
        $display("Cycles tested: 256");
        $display("State mismatches: %0d", errors);

        if (errors == 0) begin

            $display("EXACT EQUIVALENCE: PASS");
            $finish;

        end

        else begin

            $fatal(1, "EQUIVALENCE TEST FAILED");

        end

    end

    initial begin
        #10000;
        $fatal(1, "Simulation timeout.");
    end

endmodule
