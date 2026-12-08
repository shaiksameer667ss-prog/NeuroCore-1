"""
NeuroCore-1 v0.4

Two-pattern learning with two competing outputs.

Input neurons:
0 = A
1 = B
2 = C
3 = D

Output neurons:
4 = AB detector
5 = CD detector
"""

from neuron import LIFNeuron
from synapse import STDPSynapse, InhibitorySynapse
from network import NeuromorphicNetwork


def build_network():

    neurons = [
        LIFNeuron(threshold=1.0),
        LIFNeuron(threshold=1.0),
        LIFNeuron(threshold=1.0),
        LIFNeuron(threshold=1.0),
        LIFNeuron(threshold=1.0),
        LIFNeuron(threshold=1.0)
    ]

    synapses = [

        # Pattern A+B connects to output neuron E.
        STDPSynapse(0, 4, weight=0.40),
        STDPSynapse(1, 4, weight=0.40),

        # Pattern C+D connects to output neuron F.
        STDPSynapse(2, 5, weight=0.40),
        STDPSynapse(3, 5, weight=0.40),

        # Lateral inhibition between outputs.
        InhibitorySynapse(4, 5, strength=0.25),
        InhibitorySynapse(5, 4, strength=0.25)
    ]

    return NeuromorphicNetwork(neurons, synapses)


def train_pattern(network, input_pair, output_neuron, duration=32):

    if len(input_pair) != 2:
        raise ValueError("Training pattern must contain two inputs")

    for step in range(duration):

        external_inputs = [0.0] * 6

        # First input arrives.
        if step == 0:
            external_inputs[input_pair[0]] = 1.20

        # Second input arrives.
        if step == 1:
            external_inputs[input_pair[1]] = 1.20

        # Teacher signal during training.
        if step == 2:
            external_inputs[output_neuron] = 0.35

        network.step(external_inputs)


def train_classifier(training_trials=5):

    if training_trials < 1:
        raise ValueError("Training trials must be positive")

    network = build_network()

    history = []

    for trial in range(training_trials):

        train_pattern(
            network,
            input_pair=(0, 1),
            output_neuron=4
        )

        train_pattern(
            network,
            input_pair=(2, 3),
            output_neuron=5
        )

        weights = [
            synapse.weight
            for synapse in network.synapses[:4]
        ]

        history.append(weights.copy())

    return network, history


def evaluate_pattern(network, active_inputs, duration=4):

    if len(active_inputs) > 2:
        raise ValueError("This experiment supports at most two inputs")

    if any(index not in range(4) for index in active_inputs):
        raise ValueError("Input indexes must be between 0 and 3")

    output_spikes = []

    for step in range(duration):

        external_inputs = [0.0] * 6

        if step == 0 and len(active_inputs) >= 1:
            external_inputs[active_inputs[0]] = 1.20

        if step == 1 and len(active_inputs) >= 2:
            external_inputs[active_inputs[1]] = 1.20

        spikes = network.step(external_inputs)

        for output_index in (4, 5):

            if spikes[output_index]:
                output_spikes.append((step, output_index))

    return output_spikes


def describe_result(spikes):

    names = {
        4: "AB detector",
        5: "CD detector"
    }

    if not spikes:
        return "No detector activated"

    return ", ".join(
        f"{names[index]} at step {step}"
        for step, index in spikes
    )


def main():

    print("=" * 70)
    print("         NEUROCORE-1 v0.4: COMPETITIVE LEARNING")
    print("=" * 70)

    network, history = train_classifier(5)

    print("\nTRAINING RESULTS")
    print("-" * 70)

    print(
        "Trial | A->E | B->E | C->F | D->F"
    )

    for trial, weights in enumerate(history, start=1):

        print(
            f"{trial:5} | "
            + " | ".join(f"{w:.4f}" for w in weights)
        )

    print("\nRECOGNITION TESTS")
    print("-" * 70)

    ab_network, _ = train_classifier(5)
    ab_result = evaluate_pattern(ab_network, (0, 1))

    cd_network, _ = train_classifier(5)
    cd_result = evaluate_pattern(cd_network, (2, 3))

    a_network, _ = train_classifier(5)
    a_result = evaluate_pattern(a_network, (0,))

    b_network, _ = train_classifier(5)
    b_result = evaluate_pattern(b_network, (1,))

    print("Pattern A+B:", describe_result(ab_result))
    print("Pattern C+D:", describe_result(cd_result))
    print("Input A only:", describe_result(a_result))
    print("Input B only:", describe_result(b_result))

    print("\nLATERAL INHIBITION TEST")
    print("-" * 70)

    inhibition_network, _ = train_classifier(5)

    evaluate_pattern(inhibition_network, (0, 1))

    competing_voltage = inhibition_network.neurons[5].voltage

    print(
        "CD detector membrane after AB wins:",
        f"{competing_voltage:.3f}"
    )

    print("\nExperiment completed.")


if __name__ == "__main__":
    main()
