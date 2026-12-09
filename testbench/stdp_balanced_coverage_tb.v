`timescale 1ns/1ps

module stdp_balanced_coverage_tb;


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
    integer phase;
    integer event_depression_count;
    integer event_potentiation_count;
    integer event_simultaneous_count;
    integer event_inactive_count;
    integer linear_weight_samples;
    integer minimum_weight_samples;
    integer maximum_weight_samples;
    integer upper_clamp_count;
    integer lower_clamp_count;
    integer sample_index;
    reg signed [15:0] sample_weight;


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
    task reset_both;
        begin
            @(negedge clk);
            rst_n = 1'b0;
            start = 1'b0;
            pre_events = 8'h00;
            post_events = 8'h00;
            repeat (3) @(posedge clk);
            #1;
            ref_clk = 1'b1;
            #1;
            ref_clk = 1'b0;
            #1;
            @(negedge clk);
            rst_n = 1'b1;
        end
    endtask

    always @(posedge clk) begin
        if (rst_n && shared_engine.busy) begin
            if ((shared_engine.weight_candidate) > 18'sd4096)
                upper_clamp_count = upper_clamp_count + 1;
            if ((shared_engine.weight_candidate) < 18'sd0)
                lower_clamp_count = lower_clamp_count + 1;
        end
    end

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


            for (sample_index = 0; sample_index < 8; sample_index = sample_index + 1) begin
                sample_weight = reference_weights[sample_index*16 +: 16];
                if (sample_weight == 16'sd0)
                    minimum_weight_samples = minimum_weight_samples + 1;
                else if (sample_weight == 16'sd4096)
                    maximum_weight_samples = maximum_weight_samples + 1;
                else
                    linear_weight_samples = linear_weight_samples + 1;
            end

            for (sample_index = 0; sample_index < 8; sample_index = sample_index + 1) begin
                if (pre_value[sample_index] && post_value[sample_index])
                    event_simultaneous_count = event_simultaneous_count + 1;
                else if (pre_value[sample_index])
                    event_depression_count = event_depression_count + 1;
                else if (post_value[sample_index])
                    event_potentiation_count = event_potentiation_count + 1;
                else
                    event_inactive_count = event_inactive_count + 1;
            end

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
        phase = 0;
        event_depression_count = 0;
        event_potentiation_count = 0;
        event_simultaneous_count = 0;
        event_inactive_count = 0;
        linear_weight_samples = 0;
        minimum_weight_samples = 0;
        maximum_weight_samples = 0;
        upper_clamp_count = 0;
        lower_clamp_count = 0;

        cycle = 0;


        $dumpfile("build/stdp_balanced_coverage.vcd");

        $dumpvars(0, stdp_balanced_coverage_tb);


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

        $display(" NEUROCORE-1 BALANCED STDP COVERAGE TEST");

        $display("======================================================");

        $display("");

        $display("Parallel architecture: 8 learning engines");

        $display("Shared architecture:   1 learning engine");

        $display("Logical updates:       32");

        $display("");

        $display("Starting balanced coverage/reference comparison...");


        // ==========================================
        // 32 balanced deterministic updates in four reset-isolated phases.
        for (cycle = 0; cycle < 32; cycle = cycle + 1) begin
            if ((cycle > 0) && ((cycle % 8) == 0))
                reset_both();
            if ((cycle % 8) == 0)
                $display("Starting balanced phase %0d", cycle / 8);
            pre_events = 8'h00;
            post_events = 8'h00;
            for (n = 0; n < 8; n = n + 1) begin
                case ((n + (cycle % 8) + (cycle / 8)) % 4)
                    0: begin pre_events[n] = 1'b0; post_events[n] = 1'b0; end
                    1: begin pre_events[n] = 1'b1; post_events[n] = 1'b0; end
                    2: begin pre_events[n] = 1'b0; post_events[n] = 1'b1; end
                    3: begin pre_events[n] = 1'b1; post_events[n] = 1'b1; end
                endcase
            end
            run_logical_update(pre_events, post_events);
        end

        if (event_depression_count != 64 || event_potentiation_count != 64 || event_simultaneous_count != 64 || event_inactive_count != 64) $fatal(1, "Balanced event coverage failed");
        if (linear_weight_samples + minimum_weight_samples + maximum_weight_samples != 256) $fatal(1, "Weight sample count failed");

        // FINAL EQUIVALENCE RESULT

        // ==========================================

        $display("");

        $display("======================================================");

        $display("LOGICAL UPDATES: 32");

        $display("SYNAPSE_UPDATE_OPPORTUNITIES: 256");
        $display("DEPRESSION_ONLY: %0d", event_depression_count);
        $display("POTENTIATION_ONLY: %0d", event_potentiation_count);
        $display("SIMULTANEOUS: %0d", event_simultaneous_count);
        $display("INACTIVE: %0d", event_inactive_count);
        $display("LINEAR_WEIGHT_SAMPLES: %0d", linear_weight_samples);
        $display("ZERO_WEIGHT_SAMPLES: %0d", minimum_weight_samples);
        $display("MAX_WEIGHT_SAMPLES: %0d", maximum_weight_samples);
        $display("UPPER_CLAMP_CANDIDATES: %0d", upper_clamp_count);
        $display("LOWER_CLAMP_CANDIDATES: %0d", lower_clamp_count);
        $display("STATE MISMATCHES: %0d", errors);

        $display("======================================================");


        if (errors == 0) begin

            $display("");

            $display("BALANCED STDP REFERENCE MATCH: PASS");

            $display("All weights match.");

            $display("All pre-traces match.");

            $display("All post-traces match.");

            $display("FORMAL_EQUIVALENCE: NOT RUN (pending).");

            $finish;

        end

        else begin

            $fatal(1, "BALANCED STDP REFERENCE MATCH FAILED");

        end

    end


    // Watchdog.
    initial begin

        #200000;

        $fatal(1, "Shared engine simulation timeout.");

    end


endmodule
