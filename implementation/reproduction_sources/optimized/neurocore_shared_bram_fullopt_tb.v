`timescale 1ns/1ps

module neurocore_shared_bram_fullopt_tb #(parameter integer N = 8);


    reg clk;

    reg ref_clk;

    reg rst_n;

    reg step_start;

    reg [N*16-1:0] external_inputs_flat;


    // Reference network outputs.
    wire [N-1:0] ref_spikes;

    wire [N*16-1:0] ref_voltage;

    wire [N*16-1:0] ref_weights;


    // Shared network outputs.
    wire shared_busy;

    wire shared_done;

    wire [N-1:0] shared_spikes;

    wire [N*16-1:0] shared_voltage;

    wire [N*16-1:0] shared_weights;


    integer errors;

    integer step;

    integer n;


    // ==============================================
    // SYSTEM CLOCK FOR SHARED ARCHITECTURE
    // ==============================================

    initial begin

        clk = 1'b0;

        forever #5 clk = ~clk;

    end


    // Reference clock is advanced manually:
    // one reference clock edge per logical network step.


    // ==============================================
    // PARALLEL REFERENCE NETWORK
    // ==============================================

    neurocore_shared_parallel_ref_opt #(.N(N)) parallel_reference (

        .clk(ref_clk),

        .rst_n(rst_n),

        .external_inputs_flat(external_inputs_flat),

        .spikes(ref_spikes),

        .voltage_flat(ref_voltage),

        .weights_flat(ref_weights)

    );


    // ==============================================
    // SHARED NETWORK
    // ==============================================

    neurocore_shared_bram_fullopt #(.N(N)) shared_network (

        .clk(clk),

        .rst_n(rst_n),

        .step_start(step_start),

        .external_inputs_flat(external_inputs_flat),

        .busy(shared_busy),

        .step_done(shared_done),

        .spikes(shared_spikes),

        .voltage_flat(shared_voltage),

        .weights_flat(shared_weights)

    );


    // ==============================================
    // COMPARE LOGICAL NETWORK STATES
    // ==============================================

    task compare_states;

        input integer logical_step;

        integer wi;

        begin

            if (ref_spikes !== shared_spikes) begin

                $display(
                    "SPIKE MISMATCH at step %0d: ref=%h shared=%h",
                    logical_step,
                    ref_spikes,
                    shared_spikes
                );

                errors = errors + 1;

            end


            if (ref_voltage !== shared_voltage) begin

                $display(
                    "VOLTAGE MISMATCH at step %0d",
                    logical_step
                );

                errors = errors + 1;

            end


                        if (ref_weights !== shared_weights) begin

                $display("WEIGHT MISMATCH at logical step %0d", logical_step);

                if (logical_step == 2) begin

                    for (wi = 0; wi < N; wi = wi + 1) begin

                        if (ref_weights[wi*16 +: 16] !==
                            shared_weights[wi*16 +: 16]) begin

                            $display(
                                "SYNAPSE %0d REF=%0d (0x%04h) SHARED=%0d (0x%04h)",
                                wi,
                                $signed(ref_weights[wi*16 +: 16]),
                                ref_weights[wi*16 +: 16],
                                $signed(shared_weights[wi*16 +: 16]),
                                shared_weights[wi*16 +: 16]
                            );

                            $display(
                                "SHARED TRACE[%0d] PRE=%h POST=%h",
                                wi,
                                {shared_network.learning_engine.trace_hi_mem[wi][7:0],
                                 shared_network.learning_engine.trace_pre_lo_mem[wi]},
                                {shared_network.learning_engine.trace_hi_mem[wi][15:8],
                                 shared_network.learning_engine.trace_post_lo_mem[wi]}
                            );

                        end
                    end

                    $display(
                        "STDP CTRL: busy=%b done=%b init_done=%b index=%0d read_en=%b read_addr=%0d",
                        shared_network.learning_engine.busy,
                        shared_network.learning_engine.done,
                        shared_network.learning_engine.init_done,
                        shared_network.learning_engine.index,
                        shared_network.learning_engine.trace_rd_en,
                        shared_network.learning_engine.trace_rd_addr
                    );

                    $display(
                        "BRAM READ DATA: pre_lo=%h post_lo=%h hi=%h",
                        shared_network.learning_engine.trace_pre_lo_read,
                        shared_network.learning_engine.trace_post_lo_read,
                        shared_network.learning_engine.trace_hi_read
                    );

                    $display(
                        "NETWORK CTRL: state=%0d learning_busy=%b learning_done=%b time=%0t",
                        shared_network.state,
                        shared_network.learning_busy,
                        shared_network.learning_done,
                        $time
                    );

                end

                errors = errors + 1;

            end


            if (
                ref_spikes === shared_spikes &&
                ref_voltage === shared_voltage &&
                ref_weights === shared_weights
            ) begin

                $display(
                    "PASS: Logical network step %0d",
                    logical_step
                );

            end

        end

    endtask


    // ==============================================
    // MAIN TEST
    // ==============================================

    initial begin

        rst_n = 1'b0;

        ref_clk = 1'b0;

        step_start = 1'b0;

        external_inputs_flat = 128'd0;

        errors = 0;


        $dumpfile("build/neurocore_shared_bram_fullopt.vcd");

        $dumpvars(0, neurocore_shared_bram_fullopt_tb);


        // Reset shared network.
        repeat (3) @(posedge clk);


        // Give the parallel reference one reset edge.
        #1;

        ref_clk = 1'b1;

        #1;

        ref_clk = 1'b0;


        @(negedge clk);

        rst_n = 1'b1;


        $display("");

        $display("======================================================");

        $display(" NEUROCORE-1 v1.3 FULL NETWORK EQUIVALENCE");

        $display("======================================================");

        $display("");

        $display("Reference: parameterized parallel learning engines");

        $display("Shared:    1 time-multiplexed learning engine");

        $display("Neuron steps: 32");

        $display("Comparison: spikes, voltage and synaptic weights");

        $display("");


        // ==========================================
        // 32 DIFFERENT LOGICAL INPUT PATTERNS
        // ==========================================

        for (step = 0; step < 32; step = step + 1) begin

            @(negedge clk);


            // Generate deterministic input activity.
            external_inputs_flat = 128'd0;

            for (n = 0; n < N; n = n + 1) begin

                if (((step * 5 + n * 3) % 11) == 0) begin

                    external_inputs_flat[n*16 +: 16] =
                        16'sd4915;

                end

                else if (((step * 7 + n * 2) % 17) == 0) begin

                    external_inputs_flat[n*16 +: 16] =
                        16'sd3277;

                end

            end


            // Request one logical update from shared network.
            step_start = 1'b1;


            // Update the parallel reference exactly once.
            #1;

            ref_clk = 1'b1;

            #1;

            ref_clk = 1'b0;


            // Shared network accepts the request.
            @(posedge clk);

            #1;

            step_start = 1'b0;


            // Wait for the shared engine and scheduler.
            wait(shared_done === 1'b1);

            #1;


            if (shared_busy !== 1'b0) begin

                $display("BUSY ERROR at step %0d", step);

                errors = errors + 1;

            end


            // Compare the complete externally visible
            // logical state after the shared update.
            compare_states(step);


        end


        // ==========================================
        // FINAL RESULT
        // ==========================================

        $display("");

        $display("======================================================");

        $display("LOGICAL STEPS: 32");

        $display("TOTAL ERRORS: %0d", errors);

        $display("======================================================");


        if (errors == 0) begin

            $display("");

            $display("FULL NETWORK EQUIVALENCE: PASS");

            $display("Shared and parallel networks match.");

            $display("All logical neuron states match.");

            $display("All synaptic weights match.");

            $finish;

        end

        else begin

            $fatal(1, "FULL NETWORK EQUIVALENCE FAILED");

        end

    end


    // Watchdog.
    initial begin

        #1000000;

        $fatal(1, "Full network simulation timeout.");

    end


endmodule
