"""Tests for NeuroCore-1 competitive learning."""

import unittest

from experiments.competitive_learning import (
    build_network,
    train_classifier,
    evaluate_pattern
)

from synapse import InhibitorySynapse


class TestCompetitiveLearning(unittest.TestCase):

    def test_ab_pattern_activates_ab_detector(self):

        network, _ = train_classifier(5)

        result = evaluate_pattern(network, (0, 1))

        self.assertEqual(result, [(2, 4)])

    def test_cd_pattern_activates_cd_detector(self):

        network, _ = train_classifier(5)

        result = evaluate_pattern(network, (2, 3))

        self.assertEqual(result, [(2, 5)])

    def test_a_alone_does_not_activate_detector(self):

        network, _ = train_classifier(5)

        result = evaluate_pattern(network, (0,))

        self.assertEqual(result, [])

    def test_b_alone_does_not_activate_detector(self):

        network, _ = train_classifier(5)

        result = evaluate_pattern(network, (1,))

        self.assertEqual(result, [])

    def test_untrained_network_does_not_classify(self):

        network = build_network()

        result = evaluate_pattern(network, (0, 1))

        self.assertEqual(result, [])

    def test_all_four_learning_weights_increase(self):

        network, history = train_classifier(5)

        for synapse in network.synapses[:4]:
            self.assertGreater(synapse.weight, 0.40)

    def test_lateral_inhibition_suppresses_competitor(self):

        network, _ = train_classifier(5)

        result = evaluate_pattern(network, (0, 1))

        self.assertEqual(result, [(2, 4)])

        # The winning AB detector inhibits the CD detector.
        self.assertLess(network.neurons[5].voltage, 0.0)

    def test_inhibitory_weight_is_negative(self):

        synapse = InhibitorySynapse(4, 5, strength=0.25)

        self.assertEqual(synapse.weight, -0.25)

    def test_invalid_pattern_is_rejected(self):

        network, _ = train_classifier(5)

        with self.assertRaises(ValueError):
            evaluate_pattern(network, (0, 1, 2))


if __name__ == "__main__":
    unittest.main()
