# Which benchmark failures should change the next data collection round?

## Test

Collect examples for frequent mistakes or for distinct failure mechanisms. Reserve new task templates before collecting data and keep the original benchmark out of training.

## Measure

Measure gains on untouched templates per annotation hour and regressions on unrelated tasks.

## Comparison

[NAISS · Qwen4 stage comparison](https://learn.renaissancelabs.eu/runs/naiss/qwen4-35b-a3b-sv-hemma-v0.4-s3-rlvr/)

Hemma v0.4 · Selected zero-shot EuroEval scores on the same task and metric at two stages. Higher is better.

Inspect gains and regressions task by task. Preference training intervened between these runs. This comparison cannot isolate the effect of RL or identify the first successful checkpoint.

[Original source](https://learn.renaissancelabs.eu/research/#next-batch)
