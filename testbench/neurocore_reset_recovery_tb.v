`timescale 1ns/1ps
module neurocore_reset_recovery_tb;

    reg clk = 0;
    reg rst_n = 0;
    reg step_start = 0;
    reg [127:0] external_inputs_flat = 0;

    wire busy, step_done;
    wire [7:0] spikes;
    wire [127:0] voltage_flat, weights_flat;

    integer i, cycles;

    neurocore_8_shared dut (
        .clk(clk),
        .rst_n(rst_n),
        .step_start(step_start),
        .external_inputs_flat(external_inputs_flat),
        .busy(busy),
        .step_done(step_done),
        .spikes(spikes),
        .voltage_flat(voltage_flat),
        .weights_flat(weights_flat)
    );

    always #5 clk = ~clk;

    task run_step;
        input [127:0] pattern;
        integer count;
        begin
            @(negedge clk);
            external_inputs_flat = pattern;
            step_start = 1;

            @(negedge clk);
            step_start = 0;

            count = 0;
            while (step_done !== 1'b1 && count < 64) begin
                @(posedge clk);
                #1;
                count = count + 1;
            end

            if (step_done !== 1'b1)
                $fatal(1, "Network step timeout");

            @(negedge clk);
        end
    endtask

    initial begin
        $display("RESET INTERRUPTION TEST START");

        // Initial reset.
        repeat (3) @(posedge clk);
        #1;

        if (busy !== 0 || step_done !== 0 ||
            dut.learning_engine.busy !== 0)
            $fatal(1, "Initial reset failed");

        for (i = 0; i < 8; i = i + 1)
            if (weights_flat[i*16 +: 16] !== 16'sd2867)
                $fatal(1, "Initial weight %0d incorrect", i);

        @(negedge clk);
        rst_n = 1;

        // First step: make all eight neurons spike.
        run_step({8{16'sd4915}});

        if (spikes !== 8'hFF)
            $fatal(1, "Expected 8 spikes, got %b", spikes);

        if (dut.previous_spikes !== 8'hFF)
            $fatal(1, "Previous spike latch incorrect");

        $display("FIRST_STEP_PASS: eight neurons spiked");

        // Second step: launch STDP using previous spike events.
        @(negedge clk);
        external_inputs_flat = 0;
        step_start = 1;

        @(negedge clk);
        step_start = 0;

        // Wait until the STDP engine becomes busy.
        cycles = 0;
        while (dut.learning_engine.busy !== 1 && cycles < 32) begin
            @(posedge clk);
            #1;
            cycles = cycles + 1;
        end

        if (dut.learning_engine.busy !== 1)
            $fatal(1, "Learning engine never became busy");

        // Wait until at least three synapses have been processed.
        cycles = 0;
        while (dut.learning_engine.index < 3 && cycles < 16) begin
            @(posedge clk);
            #1;
            cycles = cycles + 1;
        end

        if (dut.learning_engine.index < 3 ||
            dut.learning_engine.index > 6 ||
            dut.learning_engine.busy !== 1)
            $fatal(1, "Invalid interruption point");

        if (dut.learning_engine.pre_latched !== 8'hFF ||
            dut.learning_engine.post_latched !== 8'hFF)
            $fatal(1, "STDP event latches incorrect");

        $display("INTERRUPTION_POINT_PASS: index=%0d",
                 dut.learning_engine.index);

        // Assert synchronous reset during active learning.
        @(negedge clk);
        rst_n = 0;
        step_start = 0;
        external_inputs_flat = 0;

        @(posedge clk);
        #1;

        if (busy !== 0 || step_done !== 0 ||
            dut.state !== 3'd0)
            $fatal(1, "Network controller reset failed");

        if (dut.learning_engine.busy !== 0 ||
            dut.learning_engine.done !== 0 ||
            dut.learning_engine.index !== 0)
            $fatal(1, "STDP control reset failed");

        if (dut.previous_spikes !== 0 ||
            dut.current_spikes_latched !== 0 ||
            dut.external_latched !== 0 ||
            dut.pending_synaptic_inputs !== 0)
            $fatal(1, "Network registers did not reset");

        if (dut.learning_engine.pre_latched !== 0 ||
            dut.learning_engine.post_latched !== 0)
            $fatal(1, "STDP event latches did not reset");

        if (spikes !== 0)
            $fatal(1, "Neuron spikes did not reset");

        for (i = 0; i < 8; i = i + 1) begin
            if (weights_flat[i*16 +: 16] !== 16'sd2867)
                $fatal(1, "Weight %0d reset failed", i);

            if (voltage_flat[i*16 +: 16] !== 16'sd0)
                $fatal(1, "Voltage %0d reset failed", i);

            if (dut.learning_engine.pre_trace_mem[i] !== 24'sd0)
                $fatal(1, "Pre-trace %0d reset failed", i);

            if (dut.learning_engine.post_trace_mem[i] !== 24'sd0)
                $fatal(1, "Post-trace %0d reset failed", i);
        end

        $display("MID_OPERATION_RESET_PASS: weights, traces, voltages and control state");

        // Release reset and verify recovery.
        repeat (2) @(posedge clk);
        #1;
        @(negedge clk);
        rst_n = 1;

        run_step({8{16'sd4915}});

        if (spikes !== 8'hFF)
            $fatal(1, "Neuron recovery failed");

        if (busy !== 0 || dut.learning_engine.busy !== 0)
            $fatal(1, "Design remained busy after recovery");

        $display("POST_RESET_RECOVERY_PASS");
        $display("RESET_INTERRUPTION_TEST: PASS");
        $finish;
    end

    initial begin
        #100000;
        $fatal(1, "Global simulation timeout");
    end

endmodule
