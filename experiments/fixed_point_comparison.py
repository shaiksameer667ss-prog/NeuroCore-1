"""Compare floating-point and fixed-point NeuroCore models."""

from neuron import LIFNeuron
from synapse import STDPSynapse

from neurocore_fixed import (
    FixedPointLIFNeuron,
    FixedPointSTDPSynapse,
    FRACTION_BITS,
    SCALE,
    to_q,
    from_q
)


def compare_neurons():

    floating = LIFNeuron(
        threshold=1.0,
        leak=0.90,
        refractory_steps=2
    )

    fixed = FixedPointLIFNeuron(
        threshold=1.0,
        leak=0.90,
        refractory_steps=2
    )

    pattern = [
        0.4,
        0.4,
        0.4,
        0.0,
        0.0,
        0.0
    ] * 5

    max_error = 0.0
    matching_spikes = True

    for signal in pattern:

        fixed_signal = to_q(signal)

        # Both models receive the same quantized input.
        reference_signal = from_q(fixed_signal)

        float_spike = floating.step(reference_signal)
        fixed_spike = fixed.step(fixed_signal)

        if float_spike != fixed_spike:
            matching_spikes = False

        fixed_voltage = from_q(fixed.voltage)

        error = abs(
            floating.voltage - fixed_voltage
        )

        max_error = max(max_error, error)

    return matching_spikes, max_error


def compare_synapses():

    floating = STDPSynapse(
        pre=0,
        post=1,
        weight=0.50
    )

    fixed = FixedPointSTDPSynapse(
        pre=0,
        post=1,
        weight=0.50
    )

    # Repeat a pre-before-post pairing.
    for _ in range(5):

        events = [
            (True, False),
            (False, False),
            (False, False),
            (False, True),
            (False, False),
            (False, False),
            (False, False),
            (False, False)
        ]

        for pre_spike, post_spike in events:

            floating.apply_stdp(
                pre_spike,
                post_spike
            )

            fixed.apply_stdp(
                pre_spike,
                post_spike
            )

    float_weight = floating.weight
    fixed_weight = fixed.weight_value

    error = abs(float_weight - fixed_weight)

    return float_weight, fixed_weight, error


def main():

    print("=" * 70)
    print("       NEUROCORE-1 v0.6: FIXED-POINT VALIDATION")
    print("=" * 70)

    print("\nFIXED-POINT CONFIGURATION")
    print("-" * 70)

    print("Total bits:       16")
    print("Fractional bits: ", FRACTION_BITS)
    print("Scale:           ", SCALE)

    print(
        "Resolution:      ",
        f"{1 / SCALE:.8f}"
    )

    print("Minimum:         -8.00000000")
    print("Maximum:          7.99975586")

    print("\nNEURON COMPARISON")
    print("-" * 70)

    same_spikes, max_error = compare_neurons()

    print("Spike sequences match:", same_spikes)

    print(
        "Maximum voltage error:",
        f"{max_error:.8f}"
    )

    print("\nSYNAPTIC LEARNING COMPARISON")
    print("-" * 70)

    float_weight, fixed_weight, weight_error = (
        compare_synapses()
    )

    print("Floating-point weight:", f"{float_weight:.6f}")
    print("Fixed-point weight:   ", f"{fixed_weight:.6f}")
    print("Absolute error:       ", f"{weight_error:.8f}")

    if not same_spikes:
        raise RuntimeError(
            "Neuron spike sequences do not match."
        )

    if max_error > 0.002:
        raise RuntimeError(
            "Neuron numerical error exceeded tolerance."
        )

    if weight_error > 0.003:
        raise RuntimeError(
            "Synaptic weight error exceeded tolerance."
        )

    print("\nValidation completed successfully.")


if __name__ == "__main__":
    main()
