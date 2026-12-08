"""
NeuroCore-1 v0.3
Three-neuron pattern learning experiment.

Neuron A and neuron B are input neurons.
Neuron C learns their combined activity.

A teacher signal helps C fire during training.
STDP strengthens the connections.
After training, the teacher is removed.
"""

from neuron import LIFNeuron
from synapse import STDPSynapse
from network import NeuromorphicNetwork


def build_network():

    neurons = [
        LIFNeuron(threshold=1.0, leak=0.90),
        LIFNeuron(threshold=1.0, leak=0.90),
        LIFNeuron(threshold=1.0, leak=0.90)
    ]

    synapses = [
        STDPSynapse(
            pre=0,
            post=2,
            weight=0.40
        ),
        STDPSynapse(
            pre=1,
            post=2,
            weight=0.40
        )
    ]

    return NeuromorphicNetwork(neurons, synapses)


def run_trial(
    network,
    active_channels=("A", "B"),
    teacher=False,
    period=24
):
    """
    Run one pattern presentation.

    A arrives at step 0.
    B arrives at step 1.
    The optional teacher signal arrives at step 2.
    """

    output_spikes = []

    for step in range(period):

        input_a = (
            1.20
            if "A" in active_channels and step == 0
            else 0.0
        )

        input_b = (
            1.20
            if "B" in active_channels and step == 1
            else 0.0
        )

        teacher_signal = (
            0.35
            if teacher and step == 2
            else 0.0
        )

        spikes = network.step([
            input_a,
            input_b,
            teacher_signal
        ])

        if spikes[2]:
            output_spikes.append(step)

    return output_spikes


def train_network(training_trials=5):

    if training_trials < 1:
        raise ValueError("At least one training trial is required")

    network = build_network()

    history = []

    for trial in range(training_trials):

        # Present the repeating pattern with teacher assistance.
        run_trial(
            network,
            active_channels=("A", "B"),
            teacher=True
        )

        weights = [
            synapse.weight
            for synapse in network.synapses
        ]

        history.append(weights.copy())

    return network, history


def main():

    print("=" * 65)
    print("       NEUROCORE-1 v0.3: PATTERN LEARNING")
    print("=" * 65)

    print("\nCreating three-neuron network...")
    print("Neuron A: first input")
    print("Neuron B: second input")
    print("Neuron C: pattern detector")

    print("\nInitial synaptic weights: 0.4000, 0.4000")

    network, history = train_network(training_trials=5)

    print("\nTRAINING RESULTS")
    print("-" * 65)

    print("Trial | A-to-C weight | B-to-C weight")

    for index, weights in enumerate(history, start=1):

        print(
            f"{index:5} | "
            f"{weights[0]:13.4f} | "
            f"{weights[1]:13.4f}"
        )

    final_weights = history[-1]

    print("\nLEARNED WEIGHTS")
    print(f"A to C: {final_weights[0]:.4f}")
    print(f"B to C: {final_weights[1]:.4f}")

    # Train a fresh network for the inference demonstration.
    trained_network, _ = train_network(training_trials=5)

    print("\nPATTERN RECOGNITION TEST")
    print("-" * 65)

    # Test the complete pattern without teacher assistance.
    full_pattern = run_trial(
        trained_network,
        active_channels=("A", "B"),
        teacher=False
    )

    print(
        "A + B without teacher:",
        full_pattern if full_pattern else "No output spike"
    )

    # Test A alone on another trained network.
    a_network, _ = train_network(training_trials=5)

    only_a = run_trial(
        a_network,
        active_channels=("A",),
        teacher=False
    )

    print(
        "A alone:",
        only_a if only_a else "No output spike"
    )

    # Test B alone on another trained network.
    b_network, _ = train_network(training_trials=5)

    only_b = run_trial(
        b_network,
        active_channels=("B",),
        teacher=False
    )

    print(
        "B alone:",
        only_b if only_b else "No output spike"
    )

    print("\nExperiment completed.")


if __name__ == "__main__":
    main()
