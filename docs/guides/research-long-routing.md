# Do sparse attention and lookup memory recover the same facts?

## Test

Cross sparse and dense attention with lookup memory enabled or disabled in small matched runs. Test repeated phrases and newly introduced relations separately.

## Measure

Estimate the interaction between the two changes at matched training compute and report retrieval by distance.

## Comparison

[DeepSeek · Engram · Table 2](https://arxiv.org/pdf/2601.07372#page=12)

27B models · Each starting checkpoint received the same 30B-token context extension to 32K. The MoE 50k and Engram 46k models started at matched loss.

Compare domains within a metric. Lower perplexity is better. The experiment varies starting checkpoints and architecture. It does not isolate a training schedule or sparse attention.

[Original source](https://learn.renaissancelabs.eu/research/#long-routing)
