"""Experiment: Measure the STDP learning window."""

from synapse import STDPSynapse


def simulate_pairing(delay_steps: int) -> float:
    """
    Simulate one pair of spikes.

    Positive delay: pre neuron fires first.
    Negative delay: post neuron fires first.
    Zero delay: both fire together.
    """

    synapse = STDPSynapse(
        pre=0,
        post=1,
        weight=0.50,
        a_plus=0.05,
        a_minus=0.025,
        tau_pre=20.0,
        tau_post=20.0
    )

    if delay_steps > 0:
        pre_time = 0
        post_time = delay_steps

    elif delay_steps < 0:
        post_time = 0
        pre_time = -delay_steps

    else:
        pre_time = 0
        post_time = 0

    for t in range(abs(delay_steps) + 1):

        synapse.apply_stdp(
            pre_spike=(t == pre_time),
            post_spike=(t == post_time)
        )

    return synapse.weight


def main():

    print("=" * 65)
    print("          NEUROCORE-1: STDP LEARNING WINDOW")
    print("=" * 65)

    print("\nInitial synaptic weight: 0.5000")
    print("Positive delay = pre neuron fires first.")
    print("Negative delay = post neuron fires first.\n")

    print("Delay | Final Weight | Weight Change | Result")
    print("-" * 65)

    delays = [-10, -5, -2, -1, 0, 1, 2, 5, 10]

    for delay in delays:

        weight = simulate_pairing(delay)
        change = weight - 0.50

        if change > 0:
            result = "Strengthened"

        elif change < 0:
            result = "Weakened"

        else:
            result = "Unchanged"

        print(
            f"{delay:5} | "
            f"{weight:12.4f} | "
            f"{change:+13.4f} | "
            f"{result}"
        )

    print("\nExperiment completed.")


if __name__ == "__main__":
    main()
