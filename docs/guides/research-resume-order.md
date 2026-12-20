# How reproducible is a restart when the data order changes?

## Test

Interrupt a run at a known step. Restore the exact loader state, reshuffle unread data or replay the last shard. Keep optimizer state identical.

## Measure

Compare sample coverage, loss trajectories and downstream variation with uninterrupted controls.

## Comparison

[Learn · CPU restart test](https://learn.renaissancelabs.eu/data/research_replay.py)

At step 64, save a byte-level GRU and AdamW. Restore and finish the same 64 batches in their original order or shuffled. Means across five seeds on Learn transcripts.

All 17,344 final parameters matched on exact resume. A plausible loss can hide a divergent trajectory. This checks missing state on one CPU, leaving shard corruption and distributed replay untested.

[Original source](https://learn.renaissancelabs.eu/research/#resume-order)
