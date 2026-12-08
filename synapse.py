"""NeuroCore-1: Excitatory and inhibitory synapses."""

import math


class STDPSynapse:
    """Plastic excitatory synapse using pair-based STDP."""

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
            raise ValueError("Neuron indexes cannot be negative")

        if tau_pre <= 0 or tau_post <= 0:
            raise ValueError("Time constants must be positive")

        if min_weight > max_weight:
            raise ValueError("Invalid weight limits")

        if a_plus < 0 or a_minus < 0:
            raise ValueError("Learning rates cannot be negative")

        self.pre = int(pre)
        self.post = int(post)

        self.a_plus = float(a_plus)
        self.a_minus = float(a_minus)

        self.pre_decay = math.exp(-1.0 / tau_pre)
        self.post_decay = math.exp(-1.0 / tau_post)

        self.min_weight = float(min_weight)
        self.max_weight = float(max_weight)

        self.weight = self._clip(float(weight))

        self.pre_trace = 0.0
        self.post_trace = 0.0

    def _clip(self, value):
        return max(
            self.min_weight,
            min(self.max_weight, value)
        )

    def apply_stdp(self, pre_spike, post_spike):

        self.pre_trace *= self.pre_decay
        self.post_trace *= self.post_decay

        if post_spike:
            self.weight += self.a_plus * self.pre_trace

        if pre_spike:
            self.weight -= self.a_minus * self.post_trace

        self.weight = self._clip(self.weight)

        if pre_spike:
            self.pre_trace += 1.0

        if post_spike:
            self.post_trace += 1.0


class InhibitorySynapse:
    """
    Fixed inhibitory connection.

    Its weight is negative, so it reduces the
    receiving neuron's membrane input.
    """

    def __init__(self, pre, post, strength=0.25):

        if pre < 0 or post < 0:
            raise ValueError("Neuron indexes cannot be negative")

        if strength <= 0:
            raise ValueError("Inhibitory strength must be positive")

        self.pre = int(pre)
        self.post = int(post)

        # Negative weight produces inhibition.
        self.weight = -float(strength)

    def apply_stdp(self, pre_spike, post_spike):
        """Inhibition is fixed in this first implementation."""
        pass
