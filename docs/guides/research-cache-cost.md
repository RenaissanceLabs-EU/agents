# Which old context can a model afford to forget?

## Test

Compare recency, attention-based retention and periodic summaries at the same memory budget. Reveal which detail matters only in the final turn.

## Measure

Measure answer accuracy by evidence age, peak cache size and latency.

## Comparison

[Renaissance Labs · Paper 37 · Exp. 1](https://learn.renaissancelabs.eu/runs/renaissancelabs/paper_37_state-drift-swedish-multiturn-dialogue/)

Inkling 2 Mini · 12 synthetic Swedish dialogues with updated facts, negations and distractors.

The shorter history lost four correct answers. The paired difference is uncertain (p = 0.134). This tests truncation, without measuring cache memory or speed.

[Original source](https://learn.renaissancelabs.eu/research/#cache-cost)
