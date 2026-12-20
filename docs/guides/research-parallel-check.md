# When do parallel reviewers make the same mistake?

## Test

Compare replicated reviews with disjoint evidence assignments and shuffled document order. Fix total tokens and keep the final aggregator unchanged.

## Measure

Measure correlated omissions and factual coverage per second on documents with known facts.

## Comparison

[Hossain et al. · Table 8](https://arxiv.org/pdf/2609.22512#page=27)

Compare pairs of judges on the same preference decisions. A higher mean error correlation means their mistakes coincide more often than independence would predict.

The same-provider frontier group contains Gemini pairs only. Differences between groups can reflect model ability as well as provider.

[Original source](https://learn.renaissancelabs.eu/research/#parallel-check)
