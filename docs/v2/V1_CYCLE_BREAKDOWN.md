# NeuroCore-1 Cycle Breakdown

## Measured simulation results

| Operation | Cycles |
|---|---:|
| Neuron update | 1 |
| Learning start | 1 |
| Eight STDP updates | 8 |
| Completion handshake | 1 |
| Total | 11 |

Clock target: 12 MHz
Network-step latency: 0.917 microseconds
Input: 0x01
Output spikes: 0x01

## Observation

Neuron processing updates eight neurons in parallel.
The shared STDP engine updates one synapse per clock.
The network controller waits for learning completion.

Therefore, inference and learning are currently serialized.

## Research objective

NeuroCore-X will investigate independent inference and
background learning while preserving correct STDP ordering.

## Measurement source

testbench_v2/neurocore_phase_tb.v
Simulation tool: Icarus Verilog

This is a directed RTL simulation result, not a physical
FPGA measurement or exhaustive verification.
