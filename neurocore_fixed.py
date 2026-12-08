"""
NeuroCore-1 v0.6
16-bit signed fixed-point neural calculations.

12 fractional bits.
Scale = 4096.

Representable range:
-8.000000 to +7.999755859

The existing floating-point implementation remains
the reference model.
"""

import math

FRACTION_BITS = 12
SCALE = 1 << FRACTION_BITS

MIN_Q = -(1 << 15)
MAX_Q = (1 << 15) - 1


# --------------------------------------------------
# FIXED-POINT ARITHMETIC
# --------------------------------------------------

def saturate(value):
    """Clamp an integer to signed 16-bit range."""

    return max(
        MIN_Q,
        min(MAX_Q, int(value))
    )


def to_q(value):
    """Convert a decimal number into fixed-point integer."""

    value = float(value)

    if not math.isfinite(value):
        raise ValueError("Fixed-point input must be finite")

    return saturate(round(value * SCALE))


def from_q(value):
    """Convert fixed-point integer into a decimal number."""

    if not isinstance(value, int) or isinstance(value, bool):
        raise TypeError("Fixed-point value must be an integer")

    return value / SCALE


def qadd(a, b):
    """Saturating fixed-point addition."""

    return saturate(a + b)


def qsub(a, b):
    """Saturating fixed-point subtraction."""

    return saturate(a - b)


def qmul(a, b):
    """
    Fixed-point multiplication.

    Two Q values produce a product with twice
    the fractional bits. Divide by SCALE and
    round to the nearest integer.
    """

    product = a * b

    if product >= 0:
        rounded = (
            product + SCALE // 2
        ) // SCALE

    else:
        rounded = -(
            (-product + SCALE // 2) // SCALE
        )

    return saturate(rounded)


# --------------------------------------------------
# FIXED-POINT LIF NEURON
# --------------------------------------------------

class FixedPointLIFNeuron:

    def __init__(
        self,
        threshold=1.0,
        leak=0.90,
        rest=0.0,
        reset=0.0,
        refractory_steps=2
    ):

        if not 0.0 <= leak <= 1.0:
            raise ValueError("Leak must be between 0 and 1")

        if threshold <= reset:
            raise ValueError("Threshold must exceed reset")

        if refractory_steps < 0:
            raise ValueError("Invalid refractory period")

        self.threshold = to_q(threshold)
        self.leak = to_q(leak)
        self.rest = to_q(rest)
        self.reset = to_q(reset)

        self.voltage = self.rest

        self.refractory_steps = int(refractory_steps)
        self.refractory_remaining = 0

    def step(self, input_current_q=0):

        if (
            not isinstance(input_current_q, int)
            or isinstance(input_current_q, bool)
        ):
            raise TypeError(
                "Input must be a fixed-point integer"
            )

        input_current_q = saturate(input_current_q)

        # Refractory period.
        if self.refractory_remaining > 0:

            self.refractory_remaining -= 1
            self.voltage = self.reset

            return False

        # Calculate voltage difference from resting state.
        difference = qsub(
            self.voltage,
            self.rest
        )

        # Apply membrane leakage.
        leaked_voltage = qmul(
            self.leak,
            difference
        )

        # Add incoming current.
        self.voltage = qadd(
            self.rest,
            qadd(
                leaked_voltage,
                input_current_q
            )
        )

        # Generate spike.
        if self.voltage >= self.threshold:

            self.voltage = self.reset

            self.refractory_remaining = (
                self.refractory_steps
            )

            return True

        return False


# --------------------------------------------------
# FIXED-POINT STDP SYNAPSE
# --------------------------------------------------

class FixedPointSTDPSynapse:

    def __init__(
        self,
        pre,
        post,
        weight=0.5,
        a_plus=0.05,
        a_minus=0.025,
        tau_pre=20.0,
        tau_post=20.0,
        min_weight=0.0,
        max_weight=1.0
    ):

        if pre < 0 or post < 0:
            raise ValueError("Invalid neuron indexes")

        if tau_pre <= 0 or tau_post <= 0:
            raise ValueError("Time constants must be positive")

        if min_weight > max_weight:
            raise ValueError("Invalid weight limits")

        if a_plus < 0 or a_minus < 0:
            raise ValueError("Learning rates cannot be negative")

        self.pre = int(pre)
        self.post = int(post)

        self.a_plus = to_q(a_plus)
        self.a_minus = to_q(a_minus)

        # Convert exponential decay factors to fixed point.
        self.pre_decay = to_q(
            math.exp(-1.0 / tau_pre)
        )

        self.post_decay = to_q(
            math.exp(-1.0 / tau_post)
        )

        self.min_weight = to_q(min_weight)
        self.max_weight = to_q(max_weight)

        self.weight = self._clip(to_q(weight))

        # Synaptic timing traces.
        self.pre_trace = 0
        self.post_trace = 0

    def _clip(self, value):

        return max(
            self.min_weight,
            min(self.max_weight, value)
        )

    def apply_stdp(self, pre_spike, post_spike):

        # Decay previous spike traces.
        self.pre_trace = qmul(
            self.pre_trace,
            self.pre_decay
        )

        self.post_trace = qmul(
            self.post_trace,
            self.post_decay
        )

        # Post spike after recent pre spike:
        # strengthen connection.
        if post_spike:

            increase = qmul(
                self.a_plus,
                self.pre_trace
            )

            self.weight = self._clip(
                qadd(self.weight, increase)
            )

        # Pre spike after recent post spike:
        # weaken connection.
        if pre_spike:

            decrease = qmul(
                self.a_minus,
                self.post_trace
            )

            self.weight = self._clip(
                qsub(self.weight, decrease)
            )

        # Record the current spikes.
        if pre_spike:
            self.pre_trace = qadd(
                self.pre_trace,
                SCALE
            )

        if post_spike:
            self.post_trace = qadd(
                self.post_trace,
                SCALE
            )

    @property
    def weight_value(self):
        """Readable decimal representation of weight."""

        return from_q(self.weight)
