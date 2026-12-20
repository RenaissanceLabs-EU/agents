# Would the same model win if the judge read its answer second?

## Test

Blind the model names on 100 answer pairs. Collect an independent human preference or tie. Judge each pair twice in one order and once reversed. Compare a single vote, agreement across orders, and sending disputed cases to a person.

## Measure

Separate random disagreement from changes under reversal. Report agreement with human labels, the fraction escalated and whether the model ranking changes. Keep ties visible.

## Comparison

[Renaissance Labs · Paper 51 · Exp. 1](https://learn.renaissancelabs.eu/runs/renaissancelabs/paper_51_swedish-llm-judge-bias-probes/)

Inkling 2 Mini · 12 tasks, 48 valid judge calls with order swaps.

No flips were observed on this small set. Try closer pairs before assuming order invariance.

## Comparison

[Zheng et al. · MT-Bench · Table 2](https://arxiv.org/pdf/2306.05685#page=5)

Swap response order and check whether the judge stays consistent. Compare default and renamed assistant labels.

Consistency can coexist with incorrect preferences. The paper measured judges, not downstream policy changes.

[Original source](https://learn.renaissancelabs.eu/research/#judge)
