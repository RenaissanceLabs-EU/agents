# Which checkpoint should I promote to the next training stage?

## Test

Shortlist checkpoints near the loss minimum and on either side. Give each the same small supervised pilot, seed set and evaluation prompts. Set a minimum score for essential capabilities before comparing candidates.

## Measure

Compare paired task scores and uncertainty across seeds. Retain the incumbent when the improvement is inconclusive. Use a reserved confirmation set once after choosing.

## Comparison

[NAISS · Qwen4 35B-A3B](https://learn.renaissancelabs.eu/runs/naiss/qwen4-35b-a3b-sv-hemma-v0.4-s1-sft/)

Berzelius · Hemma v0.4, stage 1. Compare the base model with the tuned endpoint, then inspect the loss curve.

Both scores declined as validation loss fell. The run card flags a chat template mismatch. Re-evaluate with matched templates before attributing the drop to training. Intermediate task scores are unavailable.

[Original source](https://learn.renaissancelabs.eu/research/#promote)
