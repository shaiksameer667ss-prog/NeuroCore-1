"""NeuroCore-1: Network of connected artificial neurons."""

from neuron import LIFNeuron
from synapse import STDPSynapse


class NeuromorphicNetwork:

    def __init__(self, neurons, synapses):

        if not neurons:
            raise ValueError("Network needs at least one neuron")

        self.neurons = list(neurons)
        self.synapses = list(synapses)

        self.pending_input = [0.0] * len(self.neurons)
        self.time_step = 0

        for synapse in self.synapses:
            if (
                synapse.pre >= len(self.neurons)
                or synapse.post >= len(self.neurons)
            ):
                raise ValueError(
                    "Synapse references an invalid neuron"
                )

    def step(self, external_inputs=None):
        """Run one network time step."""

        if external_inputs is None:
            external_inputs = [0.0] * len(self.neurons)

        if len(external_inputs) != len(self.neurons):
            raise ValueError(
                "One external input is required per neuron"
            )

        # Combine external and previously queued synaptic signals.
        current_inputs = [
            self.pending_input[i] + float(external_inputs[i])
            for i in range(len(self.neurons))
        ]

        # Clear the delivery queue for the next time step.
        self.pending_input = [0.0] * len(self.neurons)

        # Update all neurons.
        spikes = []

        for index, neuron in enumerate(self.neurons):
            fired = neuron.step(current_inputs[index])
            spikes.append(fired)

        # Route spikes and update learning.
        for synapse in self.synapses:

            pre_spike = spikes[synapse.pre]
            post_spike = spikes[synapse.post]

            if pre_spike:
                self.pending_input[synapse.post] += synapse.weight

            synapse.apply_stdp(
                pre_spike,
                post_spike
            )

        self.time_step += 1

        return spikes
