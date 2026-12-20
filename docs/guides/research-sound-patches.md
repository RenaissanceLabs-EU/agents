# Should quiet audio occupy fewer patches?

## Test

Compress pauses at several thresholds while preserving timestamps in one condition. Evaluate short dialogues where pauses change who answers next.

## Measure

Measure speaker attribution, timing error and audio token savings against uncompressed input.

## Related evidence

[ReFrame · Table 2](https://arxiv.org/pdf/2611.01835#page=7)

Moshiko on 1,225 recordings. Compare speculation during mutual silence, skipping work while listening, and enabling both. All changes are relative to dense inference.

This changes decoding work in a speech model. It leaves the optimal number of input audio patches open.

[Original source](https://learn.renaissancelabs.eu/research/#sound-patches)
