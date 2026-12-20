# How many residual streams justify their memory cost?

## Test

Train equal-depth models with one, two or four streams. Use gradient accumulation to hold the effective batch constant and record actual throughput.

## Measure

Compare validation loss at equal elapsed time and the largest stable learning rate across seeds.

## Comparison

[DeepSeek · mHC · Table 4](https://arxiv.org/pdf/2512.24880#page=13)

27B models · Compare a standard residual path with hyper-connections and their manifold-constrained variant. Both wider designs use expansion factor four.

The two widened variants differ in their mixing constraints. These runs cannot establish the optimal width or memory budget.

[Original source](https://learn.renaissancelabs.eu/research/#residual-width)
