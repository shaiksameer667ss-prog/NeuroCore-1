# NeuroCore-1 v1.0.0 — FPGA RTL Baseline

## Frozen source
- Tag: v1.0.0
- Tag type: Annotated, not cryptographically signed
- Tag target commit: 69397107b3cecb9e810727fb459aef7cac0fcd79

## FPGA implementation
- Device target: iCE40 HX8K CT256
- Synthesis: Yosys with ABC9
- Place and route: nextpnr-ice40
- Reported Fmax: 20.12 MHz
- Logic utilization: 5,623 / 7,680 (73%)
- BRAM: 0 / 32
- Flip-flops: 827

## Reproducibility
The FPGA artifacts were reproduced in a separate clean clone.
The generated ASC file matched the original baseline by SHA-256.

The RTL source and synthesis scripts were compared against v1.0.0.
Two additional testbench files were subsequently added on the development branch.

## Verification evidence
The clean-clone verification recorded:
- 44 passing Python tests
- 10 passing RTL simulations
- 11-cycle logical-step latency

## Limitations
- No physical FPGA programming has been performed.
- No physical hardware validation has been performed.
- No board-specific PCF pin constraints were supplied.
- No physical power measurements are available.
- This release is a reproducible RTL implementation artifact, not a validated physical FPGA prototype.

## Backup
The accompanying ZIP contains the recorded 135-file baseline backup.
Its archive checksum was verified; this does not mean every file received an independent functional test.

See CHECKSUMS.txt for artifact SHA-256 values.
