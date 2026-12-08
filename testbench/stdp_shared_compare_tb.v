`timescale 1ns/1ps

module stdp_shared_compare_tb;


    reg clk;

    // Separate reference clock:
    // one reference tick equals one logical update.
    reg ref_clk;

    reg rst_n;

    reg start;

    reg [7:0] pre_events;

    reg [7:0] post_events;


    wire busy;

    wire done;


    wire [127:0] shared_weights;

    wire [191:0] shared_pre_traces;

    wire [191:0] shared_post_traces;


    wire [127:0] reference_weights;

    wire [191:0] reference_pre_traces;

    wire [191:0] reference_post_traces;


    integer errors;

    integer cycle;

    integer n;


    // ==============================================
    // SYSTEM CLOCK
    // ==============================================

    initial begin

        clk = 1'b0;

        forever #5 clk = ~clk;

    end


    // ==============================================
    // PARALLEL REFERENCE BANK
    // ==============================================

    // The reference bank updates all eight synapses
    // simultaneously on one reference clock pulse.

    stdp_parallel_bank_opt parallel_reference (

        .clk(ref_clk),

        .rst_n(rst_n),

        .pre_spikes(pre_events),

        .post_spikes(post_events),

        .weights_flat(reference_weights),

        .pre_traces_flat(reference_pre_traces),

        .post_traces_flat(reference_post_traces)

    );


    // ==============================================
    // SHARED LEARNING ENGINE
    // ==============================================

    stdp_shared_engine #(

        .SYNAPSE_COUNT(8),

        .INITIAL_WEIGHT_Q(16'sd2867),

        .A_PLUS_Q(16'sd205),

        .A_MINUS_Q(16'sd102),

        .PRE_DECAY_Q(16'sd3896),

        .POST_DECAY_Q(16'sd3896),

        .MIN_WEIGHT_Q(16'sd0),

        .MAX_WEIGHT_Q(16'sd4096)

    ) shared_engine (

        .clk(clk),

        .rst_n(rst_n),

        .start(start),

        .pre_spikes(pre_events),

        .post_spikes(post_events),

        .busy(busy),

        .done(done),

        .weights_flat(shared_weights),

        .pre_traces_flat(shared_pre_traces),

        .post_traces_flat(shared_post_traces)

    );


    // ==============================================
    // ONE LOGICAL UPDATE
    // ==============================================

    task run_logical_update;

        input [7:0] pre_value;

        input [7:0] post_value;

        begin

            // Present one logical spike event.
            @(negedge clk);

            pre_events = pre_value;

            post_events = post_value;

            start = 1'b1;


            // Advance the parallel reference exactly once.
            #1;

            ref_clk = 1'b1;

            #1;

            ref_clk = 1'b0;


            // Shared engine accepts the same snapshot.
            @(posedge clk);

            #1;

            start = 1'b0;


            // Wait until all eight synapses are processed.
            wait(done === 1'b1);

            #1;


            // Compare all weights and all traces.
            if (

                reference_weights !== shared_weights ||

                reference_pre_traces !== shared_pre_traces ||

                reference_post_traces !== shared_post_traces

            ) begin

                $display("");

                $display(
                    "MISMATCH at logical cycle %0d",
                    cycle
                );

                $display(
                    "Reference weights: %h",
                    reference_weights
                );

                $display(
                    "Shared weights:    %h",
                    shared_weights
                );

                $display(
                    "Reference pre traces: %h",
                    reference_pre_traces
                );

                $display(
                    "Shared pre traces:    %h",
                    shared_pre_traces
                );

                $display(
                    "Reference post traces: %h",
                    reference_post_traces
                );

                $display(
                    "Shared post traces:    %h",
                    shared_post_traces
                );

                errors = errors + 1;

            end

        end

    endtask


    // ==============================================
    // MAIN TEST
    // ==============================================

    initial begin

        rst_n = 1'b0;

        ref_clk = 1'b0;

        start = 1'b0;

        pre_events = 8'b0;

        post_events = 8'b0;

        errors = 0;

        cycle = 0;


        $dumpfile("build/shared_engine_equivalence.vcd");

        $dumpvars(0, stdp_shared_compare_tb);


        // Reset the shared engine using system clock.
        repeat (3) @(posedge clk);


        // Reset the reference bank using its own clock.
        #1;

        ref_clk = 1'b1;

        #1;

        ref_clk = 1'b0;

        #1;


        @(negedge clk);

        rst_n = 1'b1;


        $display("");

        $display("======================================================");

        $display(" NEUROCORE-1 SHARED STDP EQUIVALENCE TEST");

        $display("======================================================");

        $display("");

        $display("Parallel architecture: 8 learning engines");

        $display("Shared architecture:   1 learning engine");

        $display("Logical updates:       256");

        $display("");

        $display("Starting equivalence comparison...");


        // ==========================================
        // 256 DETERMINISTIC SPIKE PATTERNS
        // ==========================================

        for (cycle = 0; cycle < 256; cycle = cycle + 1) begin

            // Generate different deterministic events
            // for each synapse.
            for (n = 0; n < 8; n = n + 1) begin

                pre_events[n] =
                    (((cycle * 3 + n * 5) % 11) < 3);

                post_events[n] =
                    (((cycle * 7 + n * 2) % 13) < 4);

            end


            run_logical_update(
                pre_events,
                post_events
            );


            if ((cycle % 32) == 0) begin

                $display(

                    "Completed logical update %0d / 256",

                    cycle + 1

                );

            end

        end


        // ==========================================
        // FINAL EQUIVALENCE RESULT
        // ==========================================

        $display("");

        $display("======================================================");

        $display("LOGICAL UPDATES: 256");

        $display("STATE MISMATCHES: %0d", errors);

        $display("======================================================");


        if (errors == 0) begin

            $display("");

            $display("SHARED STDP EXACT EQUIVALENCE: PASS");

            $display("All weights match.");

            $display("All pre-traces match.");

            $display("All post-traces match.");

            $display("Shared engine verified.");

            $finish;

        end

        else begin

            $fatal(1, "SHARED STDP EQUIVALENCE FAILED");

        end

    end


    // Watchdog.
    initial begin

        #200000;

        $fatal(1, "Shared engine simulation timeout.");

    end


endmodule
