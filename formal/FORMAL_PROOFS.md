# NeuroCore Formal Verification

## Purpose

This package preserves the RTL snapshots, Yosys proof scripts and original logs for five formal equivalence runs.

## Proof results

| Comparison | Proven cells | Unproven cells | Result |
|---|---:|---:|---|
| stdp_synapse vs stdp_synapse_opt (default parameters) | 162 | 0 | PASS |
| stdp_synapse vs stdp_synapse_opt (INITIAL_WEIGHT_Q=2867) | 162 | 0 | PASS |
| lif_neuron_ce vs lif_neuron_ce_roundopt | 83 | 0 | PASS |
| lif_neuron_ce_roundopt vs lif_neuron_ce_satopt | 83 | 0 | PASS |
| stdp_shared_engine_bram vs stdp_shared_engine_bram_arithopt | 704 | 0 | PASS |

All five runs ended with `equiv_status -assert` and `Equivalence successfully proven!`.

## Method

The scripts use Yosys `equiv_make`, `equiv_simple -seq 1`, `equiv_induct -seq 8`, and `equiv_status -assert`.

## Scope and limitations

- The two LIF proofs establish the arithmetic optimization chain: original LIF -> rounding optimized LIF -> rounding and saturation optimized LIF.
- The BRAM STDP proof compares the BRAM engine with its arithmetic-rounding optimized version at the engine default parameters (SYNAPSE_COUNT defaults to 8).
- The original STDP synapse was checked with its default initialization and with INITIAL_WEIGHT_Q=2867.
- These are module-level RTL equivalence proofs. They are not a formal proof of the complete 8-, 16- or 32-neuron network.
- The complete networks were separately checked using differential simulation against the optimized parallel reference.
- Simulation, FPGA synthesis, placement and timing are separate evidence and are not implied by these formal proofs.

## Reproduction

From the repository root, run:

```powershell
.\formal\run_proofs.ps1
```

The runner writes fresh logs to `formal/results/reproduced/` and fails if the expected proof count, zero-unproven condition, or Yosys exit status is not met.

## Source snapshots

All compared RTL files are included under `formal/sources/`. Their SHA-256 hashes are recorded in `formal/SHA256SUMS.txt`.
