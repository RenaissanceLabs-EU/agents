# When should I refresh my reward model?

## Test

Freeze a preference scorer and sample answers after each policy update. Blind reviewers to checkpoint identity and refresh labels only in a comparison arm.

## Measure

Track rank correlation and the first checkpoint where scorer gains diverge from human ratings.

## Related evidence

[Meta · Llama 2 · Table 26](https://arxiv.org/pdf/2307.09288#page=52)

Selected batches of human preference data, combining safety and helpfulness. Inspect how response length and dialogue depth changed.

The data distribution shifted. To decide when to refresh the scorer, test a frozen reward model on fresh human judgments.

[Original source](https://learn.renaissancelabs.eu/research/#reward-drift)
