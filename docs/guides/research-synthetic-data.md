# How much human data should survive each round of synthetic training?

## Test

Train a small model on text from a synthetic grammar with known rare constructions. Across five generations, replace the data entirely, keep a random quarter of the original examples, or reserve the same space for rare constructions. Match training tokens and repeat across seeds.

## Measure

Track likelihood on a frozen sample of the original distribution, recall of rare constructions and duplication per generation. Compare against repeated training on original data alone.

## Comparison

[Gerstgrasser et al. · Table 2](https://arxiv.org/pdf/2404.01413#page=21)

Fourth training generation. Compare retaining the growing pool with replacing it by synthetic data. Lower cross-entropy is better.

Growing the replacement set controls for size in the 9M experiment. Neither setup identifies an optimal percentage of human text.

[Original source](https://learn.renaissancelabs.eu/research/#synthetic-data)
