"""Automated tests for NeuroCore scaling."""

import unittest

from experiments.scaling_benchmark import (
    build_sparse_network,
    run_simulation
)


class TestNetworkScaling(unittest.TestCase):

    def test_100_neuron_network(self):

        network = build_sparse_network(100, 5)

        self.assertEqual(len(network.neurons), 100)
        self.assertEqual(len(network.synapses), 500)

    def test_five_connection_fanout(self):

        network = build_sparse_network(100, 5)

        for neuron_index in range(100):

            connections = [
                synapse
                for synapse in network.synapses
                if synapse.pre == neuron_index
            ]

            self.assertEqual(len(connections), 5)

    def test_first_spike_propagates(self):

        network = build_sparse_network(100, 5)

        first = network.step([1.20] + [0.0] * 99)

        self.assertTrue(first[0])

        second = network.step([0.0] * 100)

        expected = [1, 2, 3, 4, 5]

        for index in expected:
            self.assertTrue(second[index])

        self.assertEqual(
            sum(second),
            5
        )

    def test_weights_remain_in_valid_range(self):

        network = build_sparse_network(100, 5)

        run_simulation(
            network,
            neuron_count=100,
            steps=150
        )

        for synapse in network.synapses:

            self.assertGreaterEqual(synapse.weight, 0.0)
            self.assertLessEqual(synapse.weight, 1.0)

    def test_multiple_network_sizes(self):

        for size in [10, 25, 50, 100]:

            network = build_sparse_network(size, 5)

            self.assertEqual(len(network.neurons), size)
            self.assertEqual(len(network.synapses), size * 5)

    def test_invalid_network_size(self):

        with self.assertRaises(ValueError):
            build_sparse_network(1, 1)

    def test_invalid_fanout(self):

        with self.assertRaises(ValueError):
            build_sparse_network(10, 10)


if __name__ == "__main__":
    unittest.main()
