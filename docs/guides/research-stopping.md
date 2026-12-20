# Can a learned stopping rule keep hard questions from being cut short?

## Test

Compare a fixed response cap, a token penalty and a policy allowed to request another block of tokens. Match total tokens over the test set.

## Measure

Plot accuracy by independently assigned difficulty and count correct partial solutions that were cut short.

## Comparison

[LearnStop · Table 4](https://arxiv.org/pdf/2606.30852#page=13)

Qwen3-8B with a learned early exit, averaged across 50 splits using a KV-cache fork. Compare accuracy with the fraction of total tokens saved.

Both benchmarks lost accuracy. A mean can hide mistakes concentrated on the hardest items. Inspect those separately before deploying.

## Related evidence

[Decide Early and Explain Later · Table 1](https://arxiv.org/pdf/2604.22266#page=6)

Multiple-choice tasks · Fraction of reasoning tokens after the last detected answer change under two detection rules.

This is a retrospective measure. A deployed stopping rule would have to predict the final change without looking ahead.

[Original source](https://learn.renaissancelabs.eu/research/#stopping)
