"""
NeuroCore-1 v0.5
100-neuron scaling and performance benchmark.

Builds sparse circular networks and measures
Python simulation performance.
"""

from time import perf_counter

from neuron import LIFNeuron
from synapse import STDPSynapse
from network import NeuromorphicNetwork


def build_sparse_network(neuron_count, fanout=5):

    if neuron_count < 2:
        raise ValueError("At least two neurons are required")

    if fanout < 1 or fanout >= neuron_count:
        raise ValueError("Fanout must be between 1 and neuron_count - 1")

    # Create neurons.
    neurons = [
        LIFNeuron(
            threshold=0.75,
            leak=0.90,
            refractory_steps=2
        )
        for _ in range(neuron_count)
    ]

    # Create five outgoing connections per neuron.
    # Circular topology allows signals to travel through the network.
    synapses = []

    for pre in range(neuron_count):

        for offset in range(1, fanout + 1):

            post = (pre + offset) % neuron_count

            synapses.append(
                STDPSynapse(
                    pre=pre,
                    post=post,
                    weight=0.80
                )
            )

    return NeuromorphicNetwork(
        neurons,
        synapses
    )


def run_simulation(network, neuron_count, steps=250):

    if steps < 1:
        raise ValueError("Steps must be positive")

    total_spikes = 0

    for step in range(steps):

        external_inputs = [0.0] * neuron_count

        # Initial stimulus enters neuron zero.
        if step == 0:
            external_inputs[0] = 1.20

        spikes = network.step(external_inputs)

        total_spikes += sum(spikes)

    return total_spikes


def benchmark_network(neuron_count, fanout=5, steps=250):

    network = build_sparse_network(
        neuron_count,
        fanout
    )

    start_time = perf_counter()

    spike_count = run_simulation(
        network,
        neuron_count,
        steps
    )

    elapsed = perf_counter() - start_time

    synapse_count = len(network.synapses)

    steps_per_second = steps / elapsed if elapsed > 0 else 0

    milliseconds_per_step = (
        elapsed * 1000 / steps
        if steps > 0
        else 0
    )

    return {
        "neurons": neuron_count,
        "synapses": synapse_count,
        "steps": steps,
        "spikes": spike_count,
        "seconds": elapsed,
        "steps_per_second": steps_per_second,
        "milliseconds_per_step": milliseconds_per_step
    }


def main():

    print("=" * 78)
    print("              NEUROCORE-1 v0.5")
    print("          NETWORK SCALING BENCHMARK")
    print("=" * 78)

    print("\nTesting different network sizes...\n")

    sizes = [10, 25, 50, 100]

    print(
        f"{'Neurons':>8} | "
        f"{'Synapses':>8} | "
        f"{'Spikes':>8} | "
        f"{'Time (ms)':>10} | "
        f"{'Steps/sec':>12}"
    )

    print("-" * 78)

    results = []

    for size in sizes:

        result = benchmark_network(
            neuron_count=size,
            fanout=5,
            steps=250
        )

        results.append(result)

        print(
            f"{result['neurons']:8} | "
            f"{result['synapses']:8} | "
            f"{result['spikes']:8} | "
            f"{result['milliseconds_per_step']:10.4f} | "
            f"{result['steps_per_second']:12.2f}"
        )

    print("\n100-NEURON NETWORK DETAILS")
    print("-" * 78)

    largest = results[-1]

    print("Neurons:", largest["neurons"])
    print("Synapses:", largest["synapses"])
    print("Simulation steps:", largest["steps"])
    print("Total spikes:", largest["spikes"])
    print("Elapsed time:", round(largest["seconds"], 6), "seconds")

    print("\nBenchmark completed.")
    print(
        "Note: These are Python simulation measurements, "
        "not physical chip performance."
    )


if __name__ == "__main__":
    main()
