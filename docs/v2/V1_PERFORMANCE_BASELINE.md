# NeuroCore-1 Cycle Baseline

Date: 2026-12-08
Branch: develop/neurocore-x

## Measured result

Network-step latency: 11 clock cycles
Target clock: 12 MHz
Calculated latency: 0.917 microseconds

Test input: 0x01
Observed spike output: 0x01

Simulation: Icarus Verilog
Testbench: testbench_v2/neurocore_latency_tb.v

The measurement includes neuron processing, spike capture,
shared STDP updates and controller completion.

This is a directed simulation measurement, not a physical
hardware measurement or exhaustive performance benchmark.
