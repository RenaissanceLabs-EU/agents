# When should I restart a training run?

## Test

Preserve logs and suspect snapshots. Check job events, finite weights, gradients, learning rate and a fixed validation batch. In an isolated job, replay the last clean interval from a verified checkpoint. Compare the same batch on a different worker before changing data.

## Measure

Record the first failing step, whether the failure follows the worker or the batch, and whether the validation trajectory recovers. Resume only after the suspected cause is isolated and the restore test passes.

## Comparison

[Meta · Llama 3 · §3.3.4](https://arxiv.org/pdf/2407.21783#page=13)

Llama 3 405B · 466 job interruptions over 54 days of pre-training.

An interruption count says nothing about checkpoint integrity. Verify state and replay before deciding how far to roll back.

[Original source](https://learn.renaissancelabs.eu/research/#restart)
