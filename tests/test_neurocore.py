"""Automated tests for NeuroCore-1."""

import unittest

from neuron import LIFNeuron
from synapse import STDPSynapse
from network import NeuromorphicNetwork


class TestNeuroCore(unittest.TestCase):

    def test_membrane_leak(self):
        neuron = LIFNeuron(
            threshold=10.0,
            leak=0.5,
            refractory_steps=0
        )

        neuron.step(2.0)
        neuron.step(0.0)

        self.assertAlmostEqual(neuron.voltage, 1.0)

    def test_threshold_and_reset(self):
        neuron = LIFNeuron(
            threshold=1.0,
            leak=1.0,
            refractory_steps=0
        )

        self.assertTrue(neuron.step(1.0))
        self.assertEqual(neuron.voltage, 0.0)

    def test_refractory_period(self):
        neuron = LIFNeuron(
            threshold=1.0,
            leak=1.0,
            refractory_steps=2
        )

        self.assertTrue(neuron.step(1.0))
        self.assertFalse(neuron.step(1.0))
        self.assertFalse(neuron.step(1.0))
        self.assertTrue(neuron.step(1.0))

    def test_stdp_potentiation(self):
        synapse = STDPSynapse(0, 1, weight=0.50)

        initial_weight = synapse.weight

        synapse.apply_stdp(True, False)
        synapse.apply_stdp(False, True)

        self.assertGreater(synapse.weight, initial_weight)

    def test_stdp_depression(self):
        synapse = STDPSynapse(0, 1, weight=0.50)

        initial_weight = synapse.weight

        synapse.apply_stdp(False, True)
        synapse.apply_stdp(True, False)

        self.assertLess(synapse.weight, initial_weight)

    def test_weight_limit(self):
        synapse = STDPSynapse(
            0,
            1,
            weight=0.99,
            a_plus=0.50,
            max_weight=1.0
        )

        synapse.apply_stdp(True, False)
        synapse.apply_stdp(False, True)

        self.assertEqual(synapse.weight, 1.0)

    def test_network_propagation(self):
        neurons = [
            LIFNeuron(threshold=1.0),
            LIFNeuron(threshold=0.60)
        ]

        synapse = STDPSynapse(
            0,
            1,
            weight=0.70
        )

        network = NeuromorphicNetwork(
            neurons,
            [synapse]
        )

        first = network.step([1.20, 0.0])
        second = network.step([0.0, 0.0])

        self.assertEqual(first, [True, False])
        self.assertEqual(second, [False, True])
        self.assertGreater(synapse.weight, 0.70)

    def test_input_validation(self):
        network = NeuromorphicNetwork(
            [LIFNeuron()],
            []
        )

        with self.assertRaises(ValueError):
            network.step([])


if __name__ == "__main__":
    unittest.main()
