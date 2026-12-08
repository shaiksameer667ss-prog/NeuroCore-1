"""Tests for three-neuron pattern learning."""

import unittest

from experiments.pattern_learning import (
    build_network,
    run_trial,
    train_network
)


class TestPatternLearning(unittest.TestCase):

    def test_training_strengthens_both_connections(self):

        network, history = train_network(5)

        for synapse in network.synapses:
            self.assertGreater(synapse.weight, 0.40)

    def test_learning_progresses_over_trials(self):

        _, history = train_network(5)

        first_trial = history[0]
        last_trial = history[-1]

        self.assertGreater(last_trial[0], first_trial[0])
        self.assertGreater(last_trial[1], first_trial[1])

    def test_untrained_network_needs_teacher(self):

        network = build_network()

        spikes = run_trial(
            network,
            active_channels=("A", "B"),
            teacher=False
        )

        self.assertEqual(spikes, [])

    def test_trained_network_recognizes_full_pattern(self):

        network, _ = train_network(5)

        spikes = run_trial(
            network,
            active_channels=("A", "B"),
            teacher=False
        )

        self.assertEqual(spikes, [2])

    def test_a_alone_does_not_activate_detector(self):

        network, _ = train_network(5)

        spikes = run_trial(
            network,
            active_channels=("A",),
            teacher=False
        )

        self.assertEqual(spikes, [])

    def test_b_alone_does_not_activate_detector(self):

        network, _ = train_network(5)

        spikes = run_trial(
            network,
            active_channels=("B",),
            teacher=False
        )

        self.assertEqual(spikes, [])


if __name__ == "__main__":
    unittest.main()
