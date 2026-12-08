"""NeuroCore-1: Main simulation."""

from neuron import LIFNeuron
from synapse import STDPSynapse
from network import NeuromorphicNetwork


def main():

    print("=" * 55)
    print("           NEUROCORE-1")
    print("       BRAIN-INSPIRED COMPUTING")
    print("=" * 55)

    # Create two artificial neurons.
    neurons = [
        LIFNeuron(threshold=1.0),
        LIFNeuron(threshold=0.60)
    ]

    # Connect neuron 0 to neuron 1.
    synapse = STDPSynapse(
        pre=0,
        post=1,
        weight=0.70
    )

    # Build the network.
    network = NeuromorphicNetwork(
        neurons,
        [synapse]
    )

    print("\nStarting network simulation...\n")

    print(
        "Step | Neuron 0 | Neuron 1 | Synapse Weight"
    )
    print("-" * 55)

    for step in range(4):

        # Stimulate neuron 0 at the beginning.
        external_inputs = [
            1.20 if step == 0 else 0.0,
            0.0
        ]

        spikes = network.step(external_inputs)

        status_0 = "SPIKE" if spikes[0] else "-----"
        status_1 = "SPIKE" if spikes[1] else "-----"

        print(
            f"{step:4} | "
            f"{status_0:^8} | "
            f"{status_1:^8} | "
            f"{synapse.weight:.4f}"
        )

    print("\nSimulation completed.")
    print("Final synaptic weight:", round(synapse.weight, 4))


if __name__ == "__main__":
    main()
