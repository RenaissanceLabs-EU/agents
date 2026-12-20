# Does the lowest validation loss give the best model?

## Test

Repeat the adapter run and save both checkpoints. Ask each to edit the same Swedish messages, including messages that need no edits. Randomize the order and hide checkpoint names from two Swedish readers.

## Measure

Publish paired wins, ties and unnecessary edits on clean messages. Check whether the lower-loss checkpoint also wins the blind comparison.

## Comparison

[NAISS · Prelude 9B v0.1](https://learn.renaissancelabs.eu/runs/naiss/prelude-9b-sv-hemma-v0.1/)

Swedish supervised tuning. Inspect the recorded validation checks, lower is better.

The lowest recorded loss precedes the final step. Only the logged checks are available. Evaluate saved models on the same downstream examples before choosing one.

## Comparison

[NAISS · Inkling 2 Mini v0.1](https://learn.renaissancelabs.eu/runs/naiss/inkling-2-mini-sv-hemma-v0.1/)

Swedish supervised tuning. Inspect the recorded validation checks, lower is better.

The lowest recorded loss precedes the final step. Only the logged checks are available. Evaluate saved models on the same downstream examples before choosing one.

## Comparison

[NAISS · Prelude 9B v0.2](https://learn.renaissancelabs.eu/runs/naiss/prelude-9b-sv-hemma-v0.2/)

Swedish supervised tuning. Inspect the recorded validation checks, lower is better.

The lowest recorded loss precedes the final step. Only the logged checks are available. Evaluate saved models on the same downstream examples before choosing one.

## Comparison

[NAISS · Qwen4 35B-A3B](https://learn.renaissancelabs.eu/runs/naiss/qwen4-35b-a3b-sv-hemma-v0.4-s1-sft/)

Berzelius · Hemma v0.4, stage 1. Compare the base model with the tuned endpoint, then inspect the loss curve.

Both scores declined as validation loss fell. The run card flags a chat template mismatch. Re-evaluate with matched templates before attributing the drop to training. Intermediate task scores are unavailable.

[Original source](https://learn.renaissancelabs.eu/research/#checkpoints)
