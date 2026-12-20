# Which answers should a limited human review team inspect first?

## Test

Fully label a small evaluation set. Simulate random audits, judge-disagreement audits and a mixed strategy with known sampling probabilities.

## Measure

Report errors discovered per hour and bias in estimated prevalence after probability weighting.

## Related evidence

[Selective Annotation · Table 3](https://arxiv.org/pdf/2405.12081#page=15)

Tagging task. Compare random selection, maximum entropy and SANT, which combines active learning with targeted expert review. Change the expert budget to see how overall annotation quality responds.

These are benchmark labels with expert decisions represented by the reference labels. Testing free-form answers also requires measuring reviewer time and disagreement.

[Original source](https://learn.renaissancelabs.eu/research/#audit-budget)
