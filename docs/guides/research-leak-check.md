# Is my validation score inflated by training data overlap?

## Test

Group source documents before splitting. Search training text for exact and near matches to validation passages. Review candidate matches without scores, then evaluate the same checkpoint on overlapping and clean slices.

## Measure

Compare matched examples of similar length and difficulty. A gap motivates an independent holdout. It cannot prove memorization.

## Comparison

[Meta · Llama 3 · Table 15](https://arxiv.org/pdf/2407.21783#page=34)

Llama 3 405B · Selected benchmarks. Compare estimated score inflation with the fraction flagged by 8-gram overlap.

Meta chose thresholds per dataset to maximize significant estimated gains. Overlap is a warning signal. This comparison cannot establish memorization.

[Original source](https://learn.renaissancelabs.eu/research/#leak-check)
