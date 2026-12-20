# Does long-context training transfer between domains?

## Test

Continue one checkpoint on long prose and another on dialogue. Match length distributions and test both on unseen books and chats.

## Measure

Measure cross-domain evidence retrieval and speaker attribution by distance.

## Comparison

[DeepSeek · Engram · Table 2](https://arxiv.org/pdf/2601.07372#page=12)

27B models · Each starting checkpoint received the same 30B-token context extension to 32K. The MoE 50k and Engram 46k models started at matched loss.

Compare domains within a metric. Lower perplexity is better. The experiment varies starting checkpoints and architecture. It does not isolate a training schedule or sparse attention.

[Original source](https://learn.renaissancelabs.eu/research/#length-transfer)
