# Which user corrections belong in the next training set?

## Test

Group consented corrections by failure type. Compare frequency sampling with balanced sampling at the same example count. Reserve a later time window for testing.

## Measure

Report recurrence on fresh requests and regressions on previously reliable tasks.

## Related evidence

[Aligning Language Models from User Interactions · Table 3](https://arxiv.org/pdf/2603.12273#page=7)

Qwen3-8B before and after SDPO on two sources of user feedback. The WildChat run used 14,000 randomly sampled conversations.

The training sets differ in content and selection. These averages cannot identify which individual corrections to keep.

[Original source](https://learn.renaissancelabs.eu/research/#replay-errors)
