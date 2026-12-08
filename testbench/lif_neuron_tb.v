`timescale 1ns/1ps

module lif_neuron_tb;

    reg clk;
    reg rst_n;

    reg signed [15:0] input_current_q;

    wire signed [15:0] voltage_q;
    wire spike;

    integer error_count;
    integer spike_count;


    // ==============================================
    // DEVICE UNDER TEST
    // ==============================================

    lif_neuron uut (

        .clk(clk),

        .rst_n(rst_n),

        .input_current_q(input_current_q),

        .voltage_q(voltage_q),

        .spike(spike)

    );


    // ==============================================
    // CLOCK GENERATION
    // ==============================================

    initial begin

        clk = 1'b0;

        forever #5 clk = ~clk;

    end


    // ==============================================
    // TEST TASK
    // ==============================================

    task apply_and_check;

        input integer sample_number;
        input signed [15:0] stimulus;
        input expected_spike;

        begin

            // Change input away from the active clock edge.
            @(negedge clk);

            input_current_q = stimulus;

            // Wait for neuron to process it.
            @(posedge clk);

            #1;

            $display(
                "%4d | %8d | %8d | %b",
                sample_number,
                $signed(input_current_q),
                $signed(voltage_q),
                spike
            );

            if (spike !== expected_spike) begin

                $display(
                    "ERROR: Incorrect spike at sample %0d",
                    sample_number
                );

                error_count = error_count + 1;

            end

            if (spike === 1'b1)
                spike_count = spike_count + 1;

        end

    endtask


    // ==============================================
    // MAIN TEST
    // ==============================================

    initial begin

        rst_n = 1'b0;

        input_current_q = 16'sd0;

        error_count = 0;

        spike_count = 0;

        // Record waveform for inspection.
        $dumpfile("build/lif_neuron.vcd");

        $dumpvars(0, lif_neuron_tb);

        // Apply reset for two clock cycles.
        repeat (2) @(posedge clk);

        @(negedge clk);

        rst_n = 1'b1;


        $display("");
        $display("==============================================");

        $display(" NEUROCORE-1 HARDWARE NEURON TEST");

        $display(" Q3.12 FIXED-POINT");

        $display("==============================================");

        $display("");

        $display(
            "Step | Input Q12 | Voltage Q12 | Spike"
        );

        $display("----------------------------------------------");


        // 0.4 approximately equals 1638 / 4096.
        // Expected spikes: samples 3 and 9.

        apply_and_check(1, 16'sd1638, 1'b0);

        apply_and_check(2, 16'sd1638, 1'b0);

        apply_and_check(3, 16'sd1638, 1'b1);

        // Two refractory cycles.

        apply_and_check(4, 16'sd0, 1'b0);

        apply_and_check(5, 16'sd0, 1'b0);

        // Normal operation resumes.

        apply_and_check(6, 16'sd0, 1'b0);

        apply_and_check(7, 16'sd1638, 1'b0);

        apply_and_check(8, 16'sd1638, 1'b0);

        apply_and_check(9, 16'sd1638, 1'b1);


        $display("");

        $display("==============================================");

        $display(" SPIKE COUNT: %0d", spike_count);

        $display(" ERRORS: %0d", error_count);

        $display("==============================================");


        if (error_count == 0 && spike_count == 2) begin

            $display("");

            $display("HARDWARE SIMULATION: PASS");

            $display("NeuroCore-1 first neuron verified.");

            $finish;

        end

        else begin

            $fatal(
                1,
                "HARDWARE SIMULATION FAILED"
            );

        end

    end


    // Prevent a simulation from running forever.
    initial begin

        #2000;

        $fatal(1, "Simulation timeout.");

    end

endmodule
