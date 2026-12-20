# When should a regression block a model release?

## Test

Replay paired model releases on the same simulated user goals. Compare a mean-score gate with minimum per-family thresholds chosen before seeing later runs.

## Measure

Count missed regressions and unnecessary retraining decisions across resampled task mixes. Publish which examples would enter the next training round.

## Comparison

[NAISS · Qwen4 35B-A3B](https://learn.renaissancelabs.eu/runs/naiss/qwen4-35b-a3b-sv-hemma-v0.4-s1-sft/)

Berzelius · Hemma v0.4, stage 1. Compare the base model with the tuned endpoint, then inspect the loss curve.

Both scores declined as validation loss fell. The run card flags a chat template mismatch. Re-evaluate with matched templates before attributing the drop to training. Intermediate task scores are unavailable.

[Original source](https://learn.renaissancelabs.eu/research/#release-gate)
