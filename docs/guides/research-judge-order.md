# How much judge position bias reaches the trained model?

## Test

Create labels from one presentation order or from agreement after reversal. Subsample to equal pair counts and keep a human-labeled holdout.

## Measure

Compare student preferences on order-balanced examples and human win rates on new answers.

## Comparison

[Zheng et al. · MT-Bench · Table 2](https://arxiv.org/pdf/2306.05685#page=5)

Swap response order and check whether the judge stays consistent. Compare default and renamed assistant labels.

Consistency can coexist with incorrect preferences. The paper measured judges, not downstream policy changes.

[Original source](https://learn.renaissancelabs.eu/research/#judge-order)
