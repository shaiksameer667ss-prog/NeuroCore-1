# NeuroCore Physical Implementation Freeze

**Snapshot date:** 2026-12-09
**Repository:** NeuroCore-1
**Branch:** develop/neurocore-x
**Parent commit at snapshot preparation:** e1b4f61
**Target:** Lattice iCE40 HX8K, CT256
**Clock constraint:** 12 MHz

## 1. Purpose and scope

This directory freezes two successful physical implementation results for the fully optimized BRAM-backed NeuroCore architecture: N=8 and N=16. It preserves the RTL sources, synthesis JSON, routed ASC files, Yosys logs, nextpnr logs, synthesis scripts and a reproduction runner.

The frozen artifacts are the results observed in the original build. The scripts reproduce the flow into `implementation/reproduced/` so that the original frozen files are not overwritten.

## 2. Architecture

The implementation is a parameterized ring network with N LIF neurons and N synaptic connections. The shared STDP engine time-multiplexes synaptic learning updates. Synaptic trace state is stored in three 16-bit-wide iCE40 block RAM banks: pre-trace low bits, post-trace low bits, and combined high-bit portions. Synaptic weights remain in registers so the complete weight vector remains available in parallel.

The optimized datapaths use `lif_neuron_ce_satopt.v` for LIF arithmetic and `stdp_shared_engine_bram_arithopt.v` for the BRAM-backed STDP engine. The optimized parallel reference and differential testbench are included in the source snapshot.

## 3. Physical implementation results

| Metric | N=8 | N=16 |
|---|---:|---:|
| Nextpnr logic cells | 4,182 / 7,680 | 7,472 / 7,680 |
| Logic utilization | 54.5% | 97.3% |
| Remaining logic cells | 3,498 | 208 |
| Yosys SB_LUT4 | 3,602 | 6,420 |
| Yosys SB_CARRY | 1,171 | 1,997 |
| Flip-flop cells (sum of reported types) | 448 | 883 |
| SB_RAM40_4K | 3 | 3 |
| Placement-stage Fmax | 28.14 MHz | 26.77 MHz |
| Final routed Fmax | **26.37 MHz** | **26.34 MHz** |
| Required clock | 12 MHz | 12 MHz |
| nextpnr exit code | 0 | 0 |
| nextpnr errors | 0 | 0 |
| Warnings | 1: no PCF | 1: no PCF |

The flip-flop totals are obtained by summing `SB_DFFESR`, `SB_DFFESS`, and `SB_DFFSR` from the Yosys reports. The Yosys LUT/primitive counts and nextpnr packed logic-cell counts are different metrics and must not be treated as interchangeable.

Both implementations completed placement and routing and passed the 12 MHz timing constraint. N=16 has only 208 logic cells of nominal headroom (about 2.7%), so it is a successful fit but a fragile one with little capacity for further logic growth.

## 4. Functional verification

The fully optimized BRAM-backed network was differentially simulated against the parameterized optimized parallel reference at N=8, N=16 and N=32. Each test executed 32 logical network steps and reported `TOTAL ERRORS: 0` and `FULL NETWORK EQUIVALENCE: PASS`.

N=8 and N=16 additionally have the frozen synthesis and physical implementation artifacts in this directory. N=32 is a functional simulation result only in this implementation freeze; it is not claimed to have completed synthesis, placement or routing as the fully optimized combined design.

## 5. Formal verification relationship

The individual LIF and BRAM-STDP arithmetic transformations have separate formal-equivalence evidence preserved in the `formal/` package, committed earlier in Git commit `e1b4f61`. The full network itself was checked through differential simulation, not a complete network-level formal equivalence proof.

The formal package contains five successful proof runs: two configurations for the original STDP synapse comparison (162 cells each), LIF rounding (83 cells), LIF saturation (83 cells), and BRAM STDP rounding (704 cells). Each run finished with zero unproven equivalence cells.

## 6. Timing and pin constraints

The physical flow used `nextpnr-ice40 --hx8k --package ct256 --pcf-allow-unconstrained --freq 12`. No board-specific PCF file was supplied. Each nextpnr run therefore emitted a warning that I/O pins were placed automatically.

Consequently, these results prove successful device-level placement and routing under automatic I/O placement and the 12 MHz timing constraint. They do not establish that the pins match a particular development board. A board-specific PCF and a new physical implementation run are required before making a board-ready claim.

## 7. Failed experiments and lessons

- Earlier BRAM-memory prototypes with multiple read ports did not infer BRAM and mapped back into flip-flops. Consolidating trace reads through a shared address mux enabled three `SB_RAM40_4K` blocks to be inferred.
- The first full network placement attempt exposed wide diagnostic buses as physical I/O pins. nextpnr could not place a weight output pin. The reduced-pin wrapper was used for the physical top while voltage and weight buses remained internal.
- The initial 16-neuron BRAM design required 8,780 nextpnr logic cells and failed against the 7,680-cell HX8K capacity.
- LIF rounding optimization reduced the N=16 physical requirement to 8,080 cells, still too large.
- Adding LIF saturating arithmetic optimization reduced it to 7,826 cells, still too large.
- The BRAM STDP rounding optimization then reduced the combined N=16 design to 7,472 cells, allowing placement and routing to complete.
- Routed SDF annotation was attempted with Icarus, but the generated SDF interconnect syntax was not accepted. That attempt is not counted as a valid SDF-annotated simulation pass.

These failures are retained in the broader `reports/` workspace; this package preserves the successful N=8 and N=16 final implementation artifacts and the key outcome history.

## 8. Toolchain and reproduction

The project session used OSS CAD Suite with Yosys 0.71+211, nextpnr-ice40 0.11.1, Icarus Verilog 14.0 development build, and `vvp`. Exact versions should be reconfirmed on any new machine.

From the repository root, with OSS CAD Suite tools available in PATH, run:

```powershell
.\implementation\scripts\reproduce.ps1
```

The script runs differential simulation at N=8, N=16 and N=32. It then performs Yosys synthesis and nextpnr placement/routing at N=8 and N=16. Fresh outputs are written under `implementation/reproduced/`; the frozen `implementation/build/n8/` and `implementation/build/n16/` artifacts are not overwritten.

The two standalone Yosys scripts are `implementation/scripts/n8.ys` and `implementation/scripts/n16.ys`. They use the preserved RTL under `implementation/sources/optimized/` and write fresh JSON netlists under `implementation/reproduced/`.

## 9. Directory map

| Path | Contents |
|---|---|
| `sources/rtl/` | RTL dependencies copied from the project `rtl/` directory |
| `sources/optimized/` | Exact optimized LIF, STDP, network, top, reference and testbench sources |
| `build/n8/` | Frozen N=8 Yosys JSON, routed ASC, Yosys script/log and nextpnr logs |
| `build/n16/` | Frozen N=16 Yosys JSON, routed ASC, Yosys script/log and nextpnr logs |
| `scripts/` | Reproduction scripts |
| `reproduced/` | Fresh outputs generated by the reproduction runner |
| `SHA256SUMS.txt` | SHA-256 manifest for frozen package files (excluding volatile reproduction outputs) |

## 10. Git provenance and status snapshot

At the time these implementation artifacts were prepared, the active branch was `develop/neurocore-x`, synchronized with `origin/develop/neurocore-x` at commit `e1b4f61` (`test: add reproducible formal equivalence evidence`). The previous formal evidence package is committed in that revision.

The `build/`, `reports/`, and `research/` working directories contained numerous untracked research artifacts. They were deliberately not staged as part of this implementation freeze. Only the curated `implementation/` directory should be added for the physical implementation commit.

## 11. Limitations and next steps

1. Identify the exact target development board and obtain its pinout.
2. Create a board-specific PCF and repeat placement/routing for N=8 and N=16.
3. Consider reducing N=16 utilization below 90% to provide practical headroom.
4. Preserve the exact source hashes and build logs for each future implementation.
5. Do not claim N=32 physical support until the fully optimized N=32 build has completed synthesis and physical implementation.
6. Do not claim full-network formal proof; the current evidence is module-level formal equivalence plus network-level differential simulation.

## 12. Frozen result statement

The fully optimized BRAM-backed NeuroCore N=8 and N=16 configurations successfully completed Yosys synthesis and nextpnr placement/routing for the Lattice iCE40 HX8K CT256 target with a 12 MHz constraint. Final routed frequencies were 26.37 MHz (N=8) and 26.34 MHz (N=16). N=8 used 4,182 logic cells (54.5%); N=16 used 7,472 logic cells (97.3%). Both runs had zero nextpnr errors. Both used automatic I/O placement because no board-specific PCF was supplied. Differential simulation passed at N=8, N=16 and N=32 with 32 logical steps and zero comparison errors.
