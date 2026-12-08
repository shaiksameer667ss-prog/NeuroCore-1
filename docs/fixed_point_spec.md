# NeuroCore-1 Fixed-Point Specification

## Numeric format

- Project format name: Q3.12
- Total width: 16 bits
- Representation: signed two's complement
- Fractional bits: 12
- Scale: 4096
- Real value = signed integer / 4096

## LIF neuron constants

| Parameter | Integer representation |
|---|---:|
| Leak coefficient | 3686 |
| Approximate real leak | 0.8999 |
| Firing threshold | 4096 |
| Threshold real value | 1.0 |
| Reset voltage | 0 |
| Refractory duration | 2 steps |

Neuron addition and subtraction use saturation in the RTL.

## STDP constants

| Parameter | Integer value |
|---|---:|
| A+ | 205 |
| A- | 102 |
| Trace decay | 3896 |
| Approximate trace decay | 0.9512 |
| Trace width | 24-bit signed |
| Minimum weight | 0 |
| Maximum weight | 4096 |

The default synapse weight is 2048 (0.5), unless overridden.
The shared-network comparison used an initial weight of 2867.

## Important implementation details

The exact multiplication rounding, truncation, intermediate
bit widths, overflow handling and signed shift behaviour must
be taken from the expressions in the RTL source files.

These details must be audited and added here before treating this
document as a fully independent numerical specification.

Do not assume that the Q3.12 label alone fully defines every
rounding and saturation rule.
