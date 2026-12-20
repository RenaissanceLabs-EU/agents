# How early should long sequences enter training?

## Test

Compare a gradual length increase with a single late switch. Match total long-sequence tokens and report attention compute separately.

## Measure

Evaluate distant dependency accuracy and short-text loss at equal compute milestones.

## Comparison

[DeepSeek · Engram · Table 2](https://arxiv.org/pdf/2601.07372#page=12)

27B models · Each starting checkpoint received the same 30B-token context extension to 32K. The MoE 50k and Engram 46k models started at matched loss.

Compare domains within a metric. Lower perplexity is better. The experiment varies starting checkpoints and architecture. It does not isolate a training schedule or sparse attention.

[Original source](https://learn.renaissancelabs.eu/research/#context-ramp)
