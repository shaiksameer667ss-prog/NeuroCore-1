`timescale 1ns/1ps

module stdp_synapse_tb;


    reg clk;
    reg rst_n;


    // Potentiation test inputs.
    reg pre_pot;
    reg post_pot;

    // Depression test inputs.
    reg pre_dep;
    reg post_dep;

    // Simultaneous spike test inputs.
    reg pre_same;
    reg post_same;

    // Weight saturation test inputs.
    reg pre_clip;
    reg post_clip;


    // Output weights.
    wire signed [15:0] weight_pot;
    wire signed [15:0] weight_dep;
    wire signed [15:0] weight_same;
    wire signed [15:0] weight_clip;


    // Trace outputs.
    wire signed [23:0] pre_trace_pot;
    wire signed [23:0] post_trace_pot;

    wire signed [23:0] pre_trace_dep;
    wire signed [23:0] post_trace_dep;


    integer errors;


    // ==============================================
    // 1. POTENTIATION INSTANCE
    // ==============================================

    stdp_synapse dut_pot (

        .clk(clk),
        .rst_n(rst_n),

        .pre_spike(pre_pot),
        .post_spike(post_pot),

        .weight_q(weight_pot),

        .pre_trace_q(pre_trace_pot),
        .post_trace_q(post_trace_pot)

    );


    // ==============================================
    // 2. DEPRESSION INSTANCE
    // ==============================================

    stdp_synapse dut_dep (

        .clk(clk),
        .rst_n(rst_n),

        .pre_spike(pre_dep),
        .post_spike(post_dep),

        .weight_q(weight_dep),

        .pre_trace_q(pre_trace_dep),
        .post_trace_q(post_trace_dep)

    );


    // ==============================================
    // 3. SIMULTANEOUS SPIKE INSTANCE
    // ==============================================

    stdp_synapse dut_same (

        .clk(clk),
        .rst_n(rst_n),

        .pre_spike(pre_same),
        .post_spike(post_same),

        .weight_q(weight_same),

        .pre_trace_q(),
        .post_trace_q()

    );


    // ==============================================
    // 4. WEIGHT SATURATION INSTANCE
    // ==============================================

    stdp_synapse #(

        .INITIAL_WEIGHT_Q(16'sd4000),

        .A_PLUS_Q(16'sd4096),

        .A_MINUS_Q(16'sd0),

        .MAX_WEIGHT_Q(16'sd4096)

    ) dut_clip (

        .clk(clk),
        .rst_n(rst_n),

        .pre_spike(pre_clip),
        .post_spike(post_clip),

        .weight_q(weight_clip),

        .pre_trace_q(),
        .post_trace_q()

    );


    // ==============================================
    // CLOCK
    // ==============================================

    initial begin

        clk = 1'b0;

        forever #5 clk = ~clk;

    end


    // ==============================================
    // MAIN TEST SEQUENCE
    // ==============================================

    initial begin

        rst_n = 1'b0;

        errors = 0;


        pre_pot = 0;
        post_pot = 0;

        pre_dep = 0;
        post_dep = 0;

        pre_same = 0;
        post_same = 0;

        pre_clip = 0;
        post_clip = 0;


        $dumpfile("build/stdp_synapse.vcd");

        $dumpvars(0, stdp_synapse_tb);


        // Initialize all synapses.
        repeat (2) @(posedge clk);


        @(negedge clk);

        rst_n = 1'b1;


        $display("");

        $display("==============================================");

        $display(" NEUROCORE-1 DIGITAL STDP SYNAPSE TEST");

        $display("==============================================");


        // ------------------------------------------
        // FIRST CYCLE
        // ------------------------------------------

        // Potentiation: pre fires first.
        pre_pot = 1'b1;

        // Depression: post fires first.
        post_dep = 1'b1;

        // Simultaneous event.
        pre_same = 1'b1;
        post_same = 1'b1;

        // Saturation test: pre fires first.
        pre_clip = 1'b1;


        @(posedge clk);

        #1;


        // ------------------------------------------
        // SECOND CYCLE
        // ------------------------------------------

        @(negedge clk);

        // Potentiation: now post fires.
        pre_pot = 1'b0;
        post_pot = 1'b1;

        // Depression: now pre fires.
        pre_dep = 1'b1;
        post_dep = 1'b0;

        // No second simultaneous spike.
        pre_same = 1'b0;
        post_same = 1'b0;

        // Saturation test: now post fires.
        pre_clip = 1'b0;
        post_clip = 1'b1;


        @(posedge clk);

        #1;


        $display("");

        $display("RESULTS");

        $display("----------------------------------------------");

        $display(
            "Potentiation weight: %0d",
            $signed(weight_pot)
        );

        $display(
            "Depression weight:   %0d",
            $signed(weight_dep)
        );

        $display(
            "Simultaneous weight: %0d",
            $signed(weight_same)
        );

        $display(
            "Clipped weight:      %0d",
            $signed(weight_clip)
        );


        // ==========================================
        // CHECK 1: POTENTIATION
        // ==========================================

        if (weight_pot !== 16'sd2243) begin

            $display("FAIL: Potentiation");

            errors = errors + 1;

        end

        else begin

            $display("PASS: Potentiation");

        end


        // ==========================================
        // CHECK 2: DEPRESSION
        // ==========================================

        if (weight_dep !== 16'sd1951) begin

            $display("FAIL: Depression");

            errors = errors + 1;

        end

        else begin

            $display("PASS: Depression");

        end


        // ==========================================
        // CHECK 3: SIMULTANEOUS SPIKES
        // ==========================================

        if (weight_same !== 16'sd2048) begin

            $display("FAIL: Simultaneous spikes");

            errors = errors + 1;

        end

        else begin

            $display("PASS: Simultaneous spikes");

        end


        // ==========================================
        // CHECK 4: WEIGHT CLIPPING
        // ==========================================

        if (weight_clip !== 16'sd4096) begin

            $display("FAIL: Weight clipping");

            errors = errors + 1;

        end

        else begin

            $display("PASS: Weight clipping");

        end


        // ==========================================
        // CHECK 5: TRACE UPDATES
        // ==========================================

        if (
            pre_trace_pot !== 24'sd3896 ||
            post_trace_pot !== 24'sd4096
        ) begin

            $display("FAIL: Potentiation trace updates");

            errors = errors + 1;

        end

        else begin

            $display("PASS: Potentiation trace updates");

        end


        if (
            pre_trace_dep !== 24'sd4096 ||
            post_trace_dep !== 24'sd3896
        ) begin

            $display("FAIL: Depression trace updates");

            errors = errors + 1;

        end

        else begin

            $display("PASS: Depression trace updates");

        end


        // ==========================================
        // FINAL RESULT
        // ==========================================

        $display("");

        $display("==============================================");

        $display(" TOTAL ERRORS: %0d", errors);

        $display("==============================================");


        if (errors == 0) begin

            $display("");

            $display("STDP HARDWARE SIMULATION: PASS");

            $display("Digital synapse verified.");

            $finish;

        end

        else begin

            $fatal(1, "STDP HARDWARE SIMULATION FAILED");

        end

    end


    // Simulation watchdog.
    initial begin

        #2000;

        $fatal(1, "Simulation timeout.");

    end


endmodule
