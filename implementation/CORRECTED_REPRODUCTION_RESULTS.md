# NeuroCore Corrected Reproduction Results

Date: 2026-12-09
Repository: NeuroCore-1
Branch: develop/neurocore-x
Historical baseline commit: b17fb1e
Target device: Lattice iCE40 HX8K CT256
Timing constraint: 12 MHz

## 1. Purpose

This record documents the corrected, parameterized NeuroCore reproduction.
It is separate from the original implementation freeze at b17fb1e.

The original frozen source directory remains unchanged.

## 2. RTL corrections

Two parameterization defects were identified and corrected in the separate reproduction source.

1. The neuron voltage output array was changed from a fixed eight-element declaration to an N-dependent declaration:

   neuron_voltage [0:N-1]

2. The postsynaptic spike rotation was changed from a fixed eight-neuron slice to an N-dependent rotation:

   {previous_spikes[0], previous_spikes[N-1:1]}

The corrections preserve the N=8 behavior and support the tested N=16 and N=32 configurations.

The reproduction testbench also contains additional mismatch diagnostics. These are verification instrumentation, not changes to the STDP architecture.

## 3. Functional verification

Differential simulation against the parameterized parallel reference:

| Configuration | Logical steps | Errors | Result |
|---|---:|---:|---|
| N=8 | 32 | 0 | PASS |
| N=16 | 32 | 0 | PASS |
| N=32 | 32 | 0 | PASS |

The comparison includes neuron spikes, membrane voltages and synaptic weights.

These results are simulation equivalence evidence, not a complete network-level formal proof.

## 4. Physical implementation

Target: iCE40 HX8K CT256, 12 MHz.

| Metric | N=8 | N=16 |
|---|---:|---:|
| nextpnr packed logic cells | 4,182 | 7,478 |
| Logic utilization | 54.5% | 97.4% |
| Remaining logic cells | 3,498 | 202 |
| Yosys SB_LUT4 | 3,602 | 6,423 |
| Yosys SB_CARRY | 1,171 | 1,997 |
| Yosys flip-flop primitives | 448 | 883 |
| Yosys SB_RAM40_4K | 3 | 3 |
| Final routed Fmax | 26.37 MHz | 25.82 MHz |
| Required frequency | 12 MHz | 12 MHz |
| Synthesis | PASS | PASS |
| Placement and routing | PASS | PASS |

Flip-flop primitive totals are the sums of SB_DFFESR, SB_DFFESS and SB_DFFSR in the respective synthesis reports.

Yosys LUT4 counts and nextpnr packed logic-cell counts are different metrics.

Both routed implementations satisfy the 12 MHz timing constraint.

## 5. Physical implementation limitations

No board-specific PCF was supplied. Both nextpnr runs therefore used automatic I/O placement and emitted one warning.

These results establish device-level placement and routing under automatic I/O placement. They do not establish board-specific pin compatibility or successful hardware operation.

N=32 was functionally simulated but was not physically synthesized and routed in this reproduction run.

## 6. Historical result comparison

The earlier frozen N=16 result was 7,472 packed logic cells and 26.34 MHz.

The corrected N=16 reproduction result is 7,478 packed logic cells and 25.82 MHz.

The corrected figures must be used when reporting the corrected RTL implementation.

The earlier result remains preserved as historical evidence in commit b17fb1e.

## 7. Reproduction

From the repository root, with OSS CAD Suite tools available in PATH:

    .\implementation\scripts\reproduce.ps1

The runner performs differential simulation at N=8, N=16 and N=32, followed by synthesis and placement/routing at N=8 and N=16.

New results are written under implementation/reproduced/.

## 8. Scope of claims

Supported:
- Parameterized functional equivalence in differential simulation at N=8, N=16 and N=32 for 32 logical steps.
- Successful corrected N=8 and N=16 synthesis.
- Successful corrected N=8 and N=16 placement and routing.
- Three inferred SB_RAM40_4K blocks in each physical configuration.
- Both physical configurations meet the 12 MHz constraint.

Not established:
- N=32 physical implementation.
- Board-specific pin placement.
- Hardware programming or board-level validation.
- Complete formal equivalence of the full network.

## 9. Provenance

The original implementation snapshot remains at b17fb1e.

Corrected reproduction sources, scripts, logs and generated physical artifacts are maintained separately.

SHA-256 hashes are recorded in CORRECTED_REPRODUCTION_SHA256SUMS.txt.