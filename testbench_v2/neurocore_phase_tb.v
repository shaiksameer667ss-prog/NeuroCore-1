`timescale 1ns/1ps

module neurocore_phase_tb;

reg clk=0, rst_n=0, step_start=0;
reg [7:0] event_inputs=0;
wire busy, step_done;
wire [7:0] spikes;

integer cycles=0;
integer neuron_cycles=0;
integer learning_start_cycles=0;
integer stdp_cycles=0;
integer completion_cycles=0;
integer start_cycle=-1;

always #5 clk=~clk;

neurocore_8_shared_top dut(
    .clk(clk),
    .rst_n(rst_n),
    .step_start(step_start),
    .event_inputs(event_inputs),
    .busy(busy),
    .step_done(step_done),
    .spikes(spikes)
);

always @(posedge clk) begin
    if (!rst_n) begin
        cycles=0;
        neuron_cycles=0;
        learning_start_cycles=0;
        stdp_cycles=0;
        completion_cycles=0;
        start_cycle=-1;
    end else begin
        cycles=cycles+1;

        if (step_start && !busy && start_cycle<0)
            start_cycle=cycles;

        if (start_cycle>=0) begin
            if (dut.core.neuron_step_enable)
                neuron_cycles=neuron_cycles+1;

            if (dut.core.learning_start)
                learning_start_cycles=learning_start_cycles+1;

            if (dut.core.learning_engine.busy)
                stdp_cycles=stdp_cycles+1;

            if (dut.core.learning_done)
                completion_cycles=completion_cycles+1;
        end
    end
end

initial begin
    repeat(3) @(negedge clk);
    rst_n=1;

    @(negedge clk);
    event_inputs=8'h01;
    step_start=1;

    @(negedge clk);
    step_start=0;

    wait(step_done===1'b1);
    #1;

    $display("Neuron cycles: %0d",neuron_cycles);
    $display("Learning start cycles: %0d",learning_start_cycles);
    $display("STDP update cycles: %0d",stdp_cycles);
    $display("Completion cycles: %0d",completion_cycles);
    $display("Total cycles: %0d",
        neuron_cycles+learning_start_cycles+
        stdp_cycles+completion_cycles);

    $display("Output spikes: %02h",spikes);
    $finish;
end

initial begin
    #10000;
    $fatal(1,"Timeout");
end

endmodule
