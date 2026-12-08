# NeuroCore-1 / NeuroCore-X Reproducibility Record

**Verification date:** 2026-12-08

## 1. Source revision

- Branch: `develop/neurocore-x`
- Source commit: `4024a4d6f38eb3511360eeaee1d6449025574efc`
- Frozen baseline tag: `v1.0.0`
- Verification workspace: `C:\Users\Shahid\NeuroCore-1-repro`

## 2. Verification scope

The checks below were repeated in a separate clean working clone on the same Windows workstation, using the same installed OSS CAD Suite toolchain.

This is a clean-clone reproduction, not an independent-machine or third-party reproduction.

## 3. Toolchain

- Python: 3.11.9
- Icarus Verilog: 14.0 development build (`s20260301-1427-g70e06496c-dirty`)
- VVP: 14.0 development runtime
- Yosys: 0.71+211 (`bc7e35f27`)
- nextpnr-ice40: 0.11.1-146-gff473630
- Python test dependencies: standard library only

## 4. Python unit tests

Command:

`python -m unittest discover -s tests -v`

Result:

- 44 tests passed
- Runtime: 0.061 seconds
- No test failures

Evidence: `reports/python_tests.log`

## 5. RTL simulation verification

All 10 testbench simulations completed successfully using Icarus Verilog and VVP.

| Testbench | Result |
|---|---|
| `lif_neuron_tb` | PASS |
| `stdp_synapse_tb` | PASS |
| `stdp_synapse_compare_tb` | PASS — 256 cycles, exact state equivalence |
| `neurocore_pair_tb` | PASS |
| `neurocore_8_tb` | PASS |
| `neurocore_8_opt_tb` | PASS |
| `stdp_shared_compare_tb` | PASS — shared engine equivalence |
| `neurocore_8_shared_tb` | PASS — shared and parallel reference match |
| `neurocore_latency_tb` | PASS — 11-cycle latency |
| `neurocore_phase_tb` | PASS — completion in 11 cycles |

The shared-engine comparisons reported no state mismatches. The latency test produced output spike vector `01`.

Evidence: `reports/simulations/`

## 6. FPGA synthesis and place-and-route

Top module: `neurocore_8_shared_top`

Target: iCE40 HX8K, CT256

Synthesis flow: Yosys `synth_ice40` with ABC9 enabled.

Reproduction script:

`scripts/reproduce_abc9.ps1`

Command:

`& .\scripts\reproduce_abc9.ps1 -ProjectRoot "C:\Users\Shahid\NeuroCore-1-repro"`

### Yosys synthesis statistics

- SB_LUT4: 4,441
- SB_CARRY: 1,635
- SB_DFFESR: 765
- SB_DFFESS: 56
- SB_DFFSR: 6
- Total flip-flops: 827
- Total cells/submodules reported: 6,913
- Yosys CHECK: 0 problems

### nextpnr implementation results

- Logic cells: 5,623 / 7,680 (73%)
- BRAM: 0 / 32
- I/O: 21 / 206
- Global buffers: 8 / 8
- Maximum reported frequency: 20.12 MHz
- Requested timing target: 12 MHz
- Timing result: PASS at the requested 12 MHz target
- Maximum asynchronous-to-clock delay: 9.92 ns
- Maximum clock-to-asynchronous delay: 4.19 ns
- Place-and-route errors: 0
- Warnings: 1

The Yosys cell statistics and nextpnr logic-cell utilization are measurements from different implementation stages and should not be treated as the same count.

### FPGA configuration artifact

Generated files:

- `build/repro_abc9/neurocore_8_shared_top.asc`
- `build/repro_abc9/neurocore_8_shared_top.json`

ASC file size: 16,812,957 bytes

SHA-256:

`DDD05E964187F20C7A5F4ED83B01E0DF0D50FBE69354A861D37F247F3304350B`

The ASC hash was compared against the original project's baseline configuration file and matched exactly.

## 7. Exploratory non-ABC9 result

An earlier non-ABC9 implementation attempt did not complete successfully. It encountered logic-resource overflow and an unsupported `$_ORNOT_` cell during mapping. This failed exploratory path is not counted as a passing implementation result. Its original log is not included in this clean-clone evidence set.

## 8. Hardware and implementation limitations

- No physical FPGA board programming or hardware test has been performed.
- No physical power measurement has been performed.
- No board-specific PCF pin assignment was supplied.
- I/O placement was unconstrained during this implementation run.
- The reported timing is a tool-estimated implementation result, not a physical-board measurement.
- The successful result applies to the recorded source revision and toolchain.

## 9. Evidence locations

- Python test output: `reports/python_tests.log`
- RTL simulation logs: `reports/simulations/`
- Yosys and nextpnr logs: `reports/repro_abc9/`

Generated build products and waveform files are retained locally but are not included in this evidence commit.
