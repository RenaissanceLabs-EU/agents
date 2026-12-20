# How much audio drift corrupts visual grounding?

## Test

Offset audio in both directions on licensed clips of simple actions. Keep a clean test set and compare adapters trained at several offsets.

## Measure

Plot accuracy on action order and speaker identification against offset. Include silent clips as controls.

## Related evidence

[AV-SyncBench · Table 2](https://arxiv.org/pdf/2607.00726#page=3)

Global audio offsets · 15,000 samples across 1,500 videos. Values are percentages converted from the reported fractions.

Larger offsets were easier for Synchformer to detect. This measures synchronization detection, not downstream visual grounding.

[Original source](https://learn.renaissancelabs.eu/research/#audio-sync)
