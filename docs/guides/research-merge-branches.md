# Can two specialist checkpoints share one instruction-tuning run?

## Test

Compare weight interpolation of sibling checkpoints with a joint continuation using the same documents. Apply the same instruction set afterward.

## Measure

Track each specialty before and after tuning and report total training cost, including failed merges.

## Related evidence

[MergeBench · Table 8](https://arxiv.org/pdf/2505.10833#page=20)

Average normalized performance across five categories including code and math. Compare selected merging methods on two Llama 3.1 8B starting points.

Scores are normalized against specialist performance. This comparison varies the starting checkpoint and does not test a shared final tuning phase.

[Original source](https://learn.renaissancelabs.eu/research/#merge-branches)
