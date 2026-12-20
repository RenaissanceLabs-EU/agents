# Does clipping attention too often slow learning?

## Test

Sweep the clipping threshold and include an unclipped baseline. Replay identical batches and record which examples trigger clipping.

## Measure

Compare failure frequency, validation loss and progress per token on rare examples.

## Related evidence

[Moonshot AI · Kimi K2 · Appendix D](https://arxiv.org/pdf/2507.20534#page=30)

QK-Clip at an attention logit threshold of 100. Count heads that triggered clipping at least once in the first 70,000 steps.

The authors describe clipping becoming inactive later. The second share is the complement. This measures how many heads were affected, not the fraction of steps clipped or the time cost.

[Original source](https://learn.renaissancelabs.eu/research/#clipping-cost)
