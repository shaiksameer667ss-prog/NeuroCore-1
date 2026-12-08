`timescale 1ns/1ps

module neurocore_8_shared_latency_tb;

reg clk = 0;
reg rst_n = 0;
reg step_start = 0;
reg [7:0] event_inputs = 0;

wire busy;
wire step_done;
wire [7:0] spikes;

integer cycles = 0;
integer start_cycle = -1;

always #5 clk = ~clk;

neurocore_8_shared_top dut (
    .clk(clk),
    .rst_n(rst_n),
    .step_start(step_start),
    .event_inputs(event_inputs),
    .busy(busy),
    .step_done(step_done),
    .spikes(spikes)
);

always @(posedge clk) begin
    cycles = cycles + 1;

    if (rst_n && step_start && !busy)
        start_cycle = cycles;

    #1;

    if (rst_n && step_done && start_cycle >= 0) begin
        $display("NETWORK STEP LATENCY: %0d cycles",
                 cycles - start_cycle);
        $display("SPIKE OUTPUT: %02h", spikes);
        start_cycle = -1;
    end
end

initial begin
    repeat (3) @(negedge clk);
    rst_n = 1;

    @(negedge clk);
    event_inputs = 8'h01;
    step_start = 1;

    @(negedge clk);
    step_start = 0;

    wait(step_done === 1'b1);

    @(negedge clk);
    $finish;
end

initial begin
    #10000;
    $fatal(1, "Simulation timeout");
end

endmodule
