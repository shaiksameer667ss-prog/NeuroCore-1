# NeuroCore-1

Brain-inspired neuromorphic computing research prototype.

## Current features

- Leaky Integrate-and-Fire (LIF) neurons
- Membrane voltage and leakage
- Spike generation and refractory periods
- Weighted synaptic connections
- Spike-Timing-Dependent Plasticity (STDP)
- Multi-neuron event-driven network
- Automated unit tests

## Requirements

Python 3.10 or later is recommended.
No external Python packages are required.

## Run the simulation

```powershell
python main.py
```

## Run tests

```powershell
python -m unittest discover -s tests -v
```

## Development roadmap

1. Neuron simulation
2. Synaptic learning
3. Larger neural networks
4. Fixed-point arithmetic
5. Verilog implementation
6. FPGA testing
7. ASIC exploration
