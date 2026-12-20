# How can I tell whether a checkpoint is broken?

## Test

Restore in a clean process with the original code and configuration. Verify every expected shard against the save manifest. Check tensor shapes, finite values and a fixed forward pass. Restore the optimizer, scheduler, random state, step and data cursor as applicable. Run one isolated update beside a reference continuation.

## Measure

Compare sample IDs, optimizer counters, loss and update norms. Set tolerances from repeated healthy runs on comparable hardware. Quarantine failures, keep the original and test an older snapshot independently.

## Comparison

[Learn · CPU restart test](https://learn.renaissancelabs.eu/data/research_replay.py)

Deliberately omit the optimizer state on resume. Compare against a full restore and an uninterrupted reference after another 64 updates. Means across five seeds on Learn transcripts.

All 17,344 final parameters matched on exact resume. A plausible loss can hide a divergent trajectory. This checks missing state on one CPU, leaving shard corruption and distributed replay untested.

## Related evidence

[Silent Data Corruption · Table I](https://arxiv.org/pdf/2604.00726#page=9)

Controlled training faults in matrix multiplication. Compare mean evaluation loss across baseline, injected faults and recomputation. Lower is better.

A degraded training state can still yield finite loss. This study injected compute faults, so it cannot diagnose a damaged checkpoint file.

[Original source](https://learn.renaissancelabs.eu/research/#checkpoint-health)
