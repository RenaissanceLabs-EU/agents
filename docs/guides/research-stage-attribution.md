# At which checkpoint did a model first learn a skill reliably?

## Test

Run the same unseen task families at evenly spaced checkpoints. Cross plain completion and chat prompts to control for format changes.

## Measure

Record the first sustained improvement across three checkpoints and flag later reversals with paired intervals.

## Comparison

[NAISS · Qwen4 stage comparison](https://learn.renaissancelabs.eu/runs/naiss/qwen4-35b-a3b-sv-hemma-v0.4-s3-rlvr/)

Hemma v0.4 · Selected zero-shot EuroEval scores on the same task and metric at two stages. Higher is better.

Inspect gains and regressions task by task. Preference training intervened between these runs. This comparison cannot isolate the effect of RL or identify the first successful checkpoint.

[Original source](https://learn.renaissancelabs.eu/research/#stage-attribution)
