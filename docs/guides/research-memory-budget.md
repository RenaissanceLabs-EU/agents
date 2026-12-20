# How much capacity belongs in memory rather than experts?

## Test

Sweep the share of parameters assigned to lookup tables at matched active compute. Use separate tests for exact facts and novel combinations of those facts.

## Measure

Plot recall and composition accuracy against memory bandwidth and total parameters.

## Comparison

[DeepSeek · Engram · Table 1](https://arxiv.org/pdf/2601.07372#page=9)

262B tokens and 3.8B activated parameters. Compare the two 27B models to hold total parameters fixed.

Engram 27B shifts capacity from routed experts to lookup memory. The 40B variant also increases total capacity.

[Original source](https://learn.renaissancelabs.eu/research/#memory-budget)
