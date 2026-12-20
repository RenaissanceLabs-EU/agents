# Can we reward completeness without rewarding verbosity?

## Test

Construct pairs with independent changes to factual coverage and filler. Train with raw preferences or length-matched pairs.

## Measure

Measure required facts, redundant sentences and win rate when judges cannot see formatting.

## Comparison

[Renaissance Labs · Paper 51 · Exp. 2](https://learn.renaissancelabs.eu/runs/renaissancelabs/paper_51_swedish-llm-judge-bias-probes/)

Inkling 2 Mini · 12 paired judgments per writing variant against a reference.

The verbose variant won 11 of 12 comparisons, but changing style also changes content. Experiment 3 found no wins for the length attribute in ten comparisons. Test length in isolation.

[Original source](https://learn.renaissancelabs.eu/research/#length-bias)
