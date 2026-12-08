"""Tests for the STDP timing window."""

import unittest
from experiments.stdp_timing import simulate_pairing


class TestSTDPWindow(unittest.TestCase):

    def test_pre_before_post_strengthens(self):
        self.assertGreater(simulate_pairing(1), 0.50)

    def test_post_before_pre_weakens(self):
        self.assertLess(simulate_pairing(-1), 0.50)

    def test_simultaneous_spikes_do_not_change_weight(self):
        self.assertAlmostEqual(simulate_pairing(0), 0.50)

    def test_potentiation_decays_with_time(self):
        short_interval = simulate_pairing(1) - 0.50
        long_interval = simulate_pairing(10) - 0.50

        self.assertGreater(short_interval, long_interval)

    def test_depression_decays_with_time(self):
        short_interval = 0.50 - simulate_pairing(-1)
        long_interval = 0.50 - simulate_pairing(-10)

        self.assertGreater(short_interval, long_interval)


if __name__ == "__main__":
    unittest.main()
