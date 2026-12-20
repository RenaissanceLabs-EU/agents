# When should I stop fine-tuning?

## Test

Save regular snapshots. Choose a minimum meaningful change and patience on development data. Replay alternative stop rules without looking ahead. Compare the selected snapshots on unseen tasks.

## Measure

Report compute saved, validation regret relative to the best observed snapshot and downstream performance. Repeat with another seed before adopting a rule.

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

[Original source](https://learn.renaissancelabs.eu/research/#early-stop)
