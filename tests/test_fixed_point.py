"""Fixed-point arithmetic and model tests."""

import unittest

from neurocore_fixed import (
    SCALE,
    MIN_Q,
    MAX_Q,
    to_q,
    from_q,
    qmul,
    saturate,
    FixedPointLIFNeuron,
    FixedPointSTDPSynapse
)

from neuron import LIFNeuron
from synapse import STDPSynapse


class TestFixedPoint(unittest.TestCase):

    def test_conversion_precision(self):

        values = [
            -7.5,
            -1.2345,
            -0.25,
            0.0,
            0.1,
            1.0,
            7.5
        ]

        for value in values:

            restored = from_q(to_q(value))

            self.assertAlmostEqual(
                value,
                restored,
                delta=0.5 / SCALE
            )

    def test_fixed_point_multiplication(self):

        result = from_q(
            qmul(
                to_q(0.90),
                to_q(0.75)
            )
        )

        self.assertAlmostEqual(
            result,
            0.675,
            delta=1.0 / SCALE
        )

    def test_signed_16bit_saturation(self):

        self.assertEqual(
            saturate(100000),
            MAX_Q
        )

        self.assertEqual(
            saturate(-100000),
            MIN_Q
        )

    def test_neuron_matches_float_reference(self):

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

        for signal in pattern:

            signal_q = to_q(signal)
            quantized_signal = from_q(signal_q)

            float_spike = floating.step(
                quantized_signal
            )

            fixed_spike = fixed.step(
                signal_q
            )

            self.assertEqual(
                float_spike,
                fixed_spike
            )

            error = abs(
                floating.voltage
                - from_q(fixed.voltage)
            )

            self.assertLessEqual(
                error,
                0.002
            )

    def test_fixed_point_refractory_period(self):

        neuron = FixedPointLIFNeuron(
            threshold=1.0,
            leak=1.0,
            refractory_steps=2
        )

        input_signal = to_q(1.0)

        self.assertTrue(neuron.step(input_signal))
        self.assertFalse(neuron.step(input_signal))
        self.assertFalse(neuron.step(input_signal))
        self.assertTrue(neuron.step(input_signal))

    def test_fixed_point_stdp_potentiation(self):

        synapse = FixedPointSTDPSynapse(
            0,
            1,
            weight=0.50
        )

        initial_weight = synapse.weight

        synapse.apply_stdp(True, False)
        synapse.apply_stdp(False, True)

        self.assertGreater(
            synapse.weight,
            initial_weight
        )

    def test_fixed_point_stdp_depression(self):

        synapse = FixedPointSTDPSynapse(
            0,
            1,
            weight=0.50
        )

        initial_weight = synapse.weight

        synapse.apply_stdp(False, True)
        synapse.apply_stdp(True, False)

        self.assertLess(
            synapse.weight,
            initial_weight
        )

    def test_fixed_point_weight_clipping(self):

        synapse = FixedPointSTDPSynapse(
            0,
            1,
            weight=0.99,
            a_plus=0.50,
            max_weight=1.0
        )

        synapse.apply_stdp(True, False)
        synapse.apply_stdp(False, True)

        self.assertEqual(
            synapse.weight,
            to_q(1.0)
        )

    def test_fixed_stdp_matches_float_reference(self):

        floating = STDPSynapse(
            0,
            1,
            weight=0.50
        )

        fixed = FixedPointSTDPSynapse(
            0,
            1,
            weight=0.50
        )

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

        self.assertAlmostEqual(
            floating.weight,
            fixed.weight_value,
            delta=0.003
        )


if __name__ == "__main__":
    unittest.main()
