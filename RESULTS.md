# NeuroCore-1 — Baseline Results

Snapshot date: 2026-12-08_203116
Baseline version: NeuroCore-1 v1
Target architecture: Lattice iCE40 HX8K
Target package used by nextpnr: CT256
Requested clock: 12 MHz

## 1. Verified implementation claim

The eight-neuron LIF/STDP RTL design completed:
- RTL simulation tests
- Yosys iCE40 synthesis
- nextpnr placement and routing
- Timing analysis at a 12 MHz requested clock

Physical FPGA programming and board testing have NOT been completed.

## 2. FPGA implementation results

| Metric | Result |
|---|---:|
| Logic cells | 5,623 / 7,680 |
| Logic-cell utilisation | 73% |
| Embedded RAM | 0 / 32 |
| I/O cells | 21 / 206 |
| Global buffers | 8 / 8 |
| Requested frequency | 12 MHz |
| Reported maximum frequency | 20.12 MHz |
| nextpnr exit code | 0 |
| Placement and routing | Passed |

The final captured timing output reported 20.12 MHz passing at
the requested 12 MHz. An earlier timing stage also reported
20.16 MHz. Use the final reported 20.12 MHz result.

## 3. Generated implementation artifacts

Top-level synthesis JSON:
build/neurocore_8_shared_top_abc9.json

Placed-and-routed ASCII configuration:
build/neurocore_8_shared_top_abc9.asc

The ASC file was previously reported as 16,812,957 bytes.

No board-specific PCF was supplied. I/O pins were assigned
automatically using --pcf-allow-unconstrained.

No physical FPGA board has yet been selected or tested.
No programming bitstream or physical programming result
is claimed in this baseline.

## 4. Software model

Previously recorded milestones:
- LIF neuron model
- Pair-based STDP
- Two-input pattern detector
- Two-pattern classification with competition
- 100-neuron, 500-synapse software experiment
- Q3.12 fixed-point implementation

The fixed-point comparison previously reported:
- 44 tests passed
- Exact spike sequence agreement for the tested sequence
- Maximum voltage error: 0.00004883
- Example STDP weight comparison error: 0.00089523

These are software-model results, not FPGA hardware measurements.

## 5. RTL simulation evidence

Previously recorded results:

- LIF neuron testbench: passed
- STDP synapse testbench: six checks passed
- Two-neuron integration: passed
- Eight-neuron ring: passed
- Optimized STDP vs original: equivalent in the tested sequence
- Parallel STDP bank vs shared engine: 256 logical updates,
  exact tested weight and trace equality
- Integrated eight-neuron shared network: 32 logical steps,
  identical spikes, voltages and weights against the parallel
  reference, zero reported errors

Eight-neuron ring spike sequence:
01, 02, 04, 08, 10, 20, 40, 80, 01, 02

A successful test summary does not establish exhaustive correctness.
Randomized long-run verification and formal equivalence remain future work.

Raw simulation logs are preserved only where they currently exist
as files in the project. Historical console-only output cannot be
reconstructed as an original raw log.

## 6. Resource optimization history

Previously recorded comparisons:
- Optimized STDP synapse reduced LUT4 usage by approximately 21%
  against the original multiplier-based synapse in the earlier
  no-ABC mapping comparison.
- Shared STDP engine reduced LUT usage by approximately 82.6%
  against the parallel optimized synapse bank in the earlier
  no-ABC mapping comparison.

These comparisons used the earlier no-ABC synthesis flow.
They must not be presented as ABC9 integrated-network comparisons.

## 7. Failed implementation attempt

The earlier no-ABC nextpnr attempt reported:
- 10,076 / 7,680 logic cells (131%)
- Unsupported internal cell type $_ORNOT_

The later ABC9 synthesis flow removed that unsupported-cell error
and successfully completed placement and routing.

Retain the original failed-run logs as engineering evidence.

## 8. Known limitations and unverified claims

Not yet demonstrated:
- Physical FPGA programming
- Physical input/output behaviour
- Power consumption
- Physical clock measurement
- Real-hardware online learning
- Board-specific pin assignments
- ASIC implementation
- 100-neuron hardware scalability
- Long-duration randomized equivalence
- Formal verification

The current implementation uses all eight reported global buffers
and does not use embedded block RAM.

## 9. Reproduction inputs

Top-level source files used for the successful ABC9 synthesis:

rtl/lif_neuron_ce.v
rtl/stdp_shared_engine.v
rtl/neurocore_8_shared.v
rtl/neurocore_8_shared_top.v

See scripts/reproduce_abc9.ps1 for a reproducible synthesis
and placement/routing flow.

Exact installed tool versions and system information are recorded
in the environment file in the dated results snapshot.

## 10. Research integrity

This baseline establishes successful simulation, synthesis,
placement and routing for the tested design and target architecture.

It does not establish a physically tested neuromorphic chip,
biological-level intelligence, product readiness or proven
scalability beyond the implemented design.
