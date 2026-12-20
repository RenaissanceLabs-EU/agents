# Can reranking recover a fact buried in a long document?

## Test

Place a unique answer near the beginning, middle or end of each passage. First verify that the scorer accepts the answer in a short passage. Compare original order, random chunks and embedding-ranked chunks under the same token budget.

## Measure

Log whether the answer reached the prompt and whether the model returned it. Break both rates down by position so retrieval failures stay separate from reading errors.

## Comparison

[Renaissance Labs · Paper 05 · Exp. 3](https://learn.renaissancelabs.eu/runs/renaissancelabs/paper_05_swedish-long-context-positional-bias/)

36 synthetic retrieval calls · 12 per position, pooled over two lengths and three language conditions.

Just three calls succeeded. Position estimates are unstable and reranking was never tested.

[Original source](https://learn.renaissancelabs.eu/research/#retrieval)
