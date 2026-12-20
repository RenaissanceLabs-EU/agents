# Is this loss spike a bad batch or an unstable model?

## Test

Fork a verified earlier snapshot. Replay the same examples in one branch. In the other, replace the suspect batch with a matched one. Test the suspect batch again from a different healthy state. Record ordering changes.

## Measure

Compare loss, gradients, nonfinite counts and a fixed validation probe. A spike tied to one state and batch suggests an interaction. Investigate before discarding examples.

## Comparison

[Learn · Controlled replay](https://learn.renaissancelabs.eu/data/research_controls.py)

Restart a GRU after 96 updates. Reverse the bytes in just the second batch or raise the learning rate from 0.008 to 0.8 throughout. Inspect the next 16 training losses averaged over five seeds.

Deliberate stress tests on Learn transcripts. A transient jump and persistent divergence are clues for replay, not universal restart thresholds.

## Related evidence

[ZClip · Table 2](https://arxiv.org/pdf/2504.02507#page=8)

1B LLaMA pre-training · Inspect training loss at three learning rates under fixed or adaptive gradient clipping.

Both methods diverged at the highest rate. The table shows final losses, not a batch replay. It cannot identify the cause of an individual spike.

[Original source](https://learn.renaissancelabs.eu/research/#loss-spike)
