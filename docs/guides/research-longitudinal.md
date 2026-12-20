# How many checkpoints do we need to detect a temporary regression?

## Test

Start with a densely evaluated run. Replay fixed intervals, loss-triggered checks and a small rotating panel under the same evaluation budget.

## Measure

Measure missed regressions, false alarms and delay until detection against the full record.

## Comparison

[EleutherAI · Pythia 160M](https://github.com/EleutherAI/pythia/tree/a19eecb807ec2c79a39ebf18108816e6ffffc1d5/evals/pythia-v1/)

Five-shot accuracy · 15 checkpoints from step 3,000 through 143,000. Switch to a coarser sample of the same observations.

The sparse sample can hide a temporary dip. Even the denser series cannot resolve what happened between checks. Small movements can reflect evaluation noise.

[Original source](https://learn.renaissancelabs.eu/research/#longitudinal)
