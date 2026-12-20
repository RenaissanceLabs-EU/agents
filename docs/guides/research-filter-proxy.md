# Can a small model pick the best corpus for a larger one?

## Test

Train two model sizes on the same four filtered subsets. Keep the token budget fixed within each size and repeat each ordering with a second seed.

## Measure

Measure rank agreement and the loss penalty for choosing the smaller model’s winner.

## Comparison

[DataComp-LM · Figure 3](https://arxiv.org/pdf/2406.11794#page=5)

Ten curation methods. Compare performance at each smaller scale with a 7B run, using the paper’s 1× compute settings.

Pearson correlation measures association across methods. A high correlation can still hide a swap between the top two corpora.

[Original source](https://learn.renaissancelabs.eu/research/#filter-proxy)
