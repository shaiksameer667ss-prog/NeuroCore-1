"""NeuroCore-1: Leaky Integrate-and-Fire neuron."""

class LIFNeuron:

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
            raise ValueError("Refractory steps cannot be negative")

        self.threshold = float(threshold)
        self.leak = float(leak)
        self.rest = float(rest)
        self.reset = float(reset)

        self.voltage = self.rest
        self.refractory_steps = int(refractory_steps)
        self.refractory_remaining = 0

    def step(self, input_current=0.0):
        """Advance one time step. Return True if a spike occurs."""

        if self.refractory_remaining > 0:
            self.refractory_remaining -= 1
            self.voltage = self.reset
            return False

        self.voltage = (
            self.rest
            + self.leak * (self.voltage - self.rest)
        )

        self.voltage += float(input_current)

        if self.voltage >= self.threshold:
            self.voltage = self.reset
            self.refractory_remaining = self.refractory_steps
            return True

        return False
