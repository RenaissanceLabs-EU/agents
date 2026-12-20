# Which checkpoint should anchor preference learning?

## Test

Keep the trainable model fixed at initialization. Use its immediate predecessor or an earlier checkpoint as reference and retune regularization equally.

## Measure

Measure preference gains and drift on previously mastered instructions at matched divergence.

## Comparison

[Liu et al. · Reference Policies · Table 5](https://arxiv.org/pdf/2407.13709#page=8)

Best length-controlled AlpacaEval 2 scores over β for two starting policies. Self uses the supervised checkpoint as reference.

The best reference differed by starting model. This compares reference identity rather than checkpoint age alone.

[Original source](https://learn.renaissancelabs.eu/research/#reference-age)
