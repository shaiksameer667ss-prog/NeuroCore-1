`timescale 1ns/1ps

module neurocore_8_tb;


    reg clk;

    reg rst_n;

    reg [127:0] external_inputs_flat;


    wire [7:0] spikes;

    wire [127:0] voltage_flat;

    wire [127:0] weights_flat;


    integer errors;

    integer step;

    integer edge_index;

    reg [7:0] expected_spikes;


    // ==============================================
    // EIGHT-NEURON DEVICE
    // ==============================================

    neurocore_8_opt dut (

        .clk(clk),

        .rst_n(rst_n),

        .external_inputs_flat(external_inputs_flat),

        .spikes(spikes),

        .voltage_flat(voltage_flat),

        .weights_flat(weights_flat)

    );


    // ==============================================
    // CLOCK
    // ==============================================

    initial begin

        clk = 1'b0;

        forever #5 clk = ~clk;

    end


    // ==============================================
    // CHECK SPIKE OUTPUT
    // ==============================================

    task check_spikes;

        input integer sample_number;

        input [7:0] expected;

        begin

            @(posedge clk);

            #1;

            $display(

                "%4d | %02h | %0d",

                sample_number,

                spikes,

                $signed(weights_flat[15:0])

            );


            if (spikes !== expected) begin

                $display(

                    "FAIL: Step %0d expected %02h got %02h",

                    sample_number,

                    expected,

                    spikes

                );

                errors = errors + 1;

            end

            else begin

                $display(

                    "PASS: Spike pattern at step %0d",

                    sample_number

                );

            end

        end

    endtask


    // ==============================================
    // MAIN TEST
    // ==============================================

    initial begin

        rst_n = 1'b0;

        external_inputs_flat = 128'd0;

        errors = 0;


        $dumpfile("build/neurocore_8_opt.vcd");

        $dumpvars(0, neurocore_8_tb);


        // Reset all eight neurons and synapses.
        repeat (2) @(posedge clk);


        @(negedge clk);

        rst_n = 1'b1;


        $display("");

        $display("======================================================");

        $display("        NEUROCORE-1 EIGHT-NEURON HARDWARE");

        $display("======================================================");

        $display("");

        $display("Step | Spike vector | Weight 0");

        $display("--------------------------------");


        // ==========================================
        // INITIAL STIMULUS TO NEURON 0
        // ==========================================

        @(negedge clk);

        // Only neuron 0 receives external stimulation.
        external_inputs_flat[15:0] = 16'sd4915;


        // Neuron 0 fires.
        check_spikes(0, 8'b00000001);


        // Remove external input.
        @(negedge clk);

        external_inputs_flat = 128'd0;


        // ==========================================
        // PROPAGATE THROUGH NEURONS 1 TO 7
        // ==========================================

        for (step = 1; step <= 7; step = step + 1) begin

            expected_spikes = (8'b00000001 << step);

            check_spikes(
                step,
                expected_spikes
            );

        end


        // ==========================================
        // CHECK CIRCULAR RETURN TO NEURON 0
        // ==========================================

        check_spikes(
            8,
            8'b00000001
        );


        // ==========================================
        // CHECK PROPAGATION TO NEURON 1 AGAIN
        // ==========================================

        check_spikes(
            9,
            8'b00000010
        );


        // ==========================================
        // VERIFY LEARNING IN ALL EIGHT SYNAPSES
        // ==========================================

        $display("");

        $display("SYNAPTIC LEARNING RESULTS");

        $display("--------------------------------");


        for (
            edge_index = 0;
            edge_index < 8;
            edge_index = edge_index + 1
        ) begin

            $display(

                "Synapse %0d: weight = %0d",

                edge_index,

                $signed(
                    weights_flat[edge_index*16 +: 16]
                )

            );


            // Each synapse should have strengthened
            // following its first pre/post spike pair.

            if (
                $signed(
                    weights_flat[edge_index*16 +: 16]
                ) <= 16'sd2867
            ) begin

                $display(

                    "FAIL: Synapse %0d did not learn",

                    edge_index

                );

                errors = errors + 1;

            end

        end


        // The final synapse completes its first
        // potentiation during the last test cycle.
        if (
            weights_flat[7*16 +: 16] !== 16'sd2990
        ) begin

            $display("FAIL: Final ring connection weight.");

            errors = errors + 1;

        end

        else begin

            $display("PASS: Final ring connection learned.");

        end

        if (
            weights_flat[0*16 +: 16] !== 16'sd2990
        ) begin

            $display("FAIL: First ring connection weight.");

            errors = errors + 1;

        end

        else begin

            $display("PASS: First ring connection learning.");

        end


        // ==========================================
        // FINAL REPORT
        // ==========================================

        $display("");

        $display("======================================================");

        $display("TOTAL ERRORS: %0d", errors);

        $display("======================================================");


        if (errors == 0) begin

            $display("");

            $display("EIGHT-NEURON HARDWARE: PASS");

            $display("All eight neurons generated the expected spikes.");

            $display("Circular event routing verified.");

            $display("All eight synapses demonstrated learning.");

            $finish;

        end

        else begin

            $fatal(

                1,

                "EIGHT-NEURON HARDWARE TEST FAILED"

            );

        end

    end


    // Watchdog.
    initial begin

        #3000;

        $fatal(1, "Simulation timeout.");

    end


endmodule
