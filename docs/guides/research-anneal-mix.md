# Is the late improvement coming from better data or a lower learning rate?

## Test

Fork a common checkpoint into four runs crossing constant versus decaying rates with unchanged versus curated text. Match tokens and evaluate throughout.

## Measure

Estimate each effect and its interaction on held-out loss and factual accuracy.

## Comparison

[Data and learning-rate schedules · Table 4](https://arxiv.org/pdf/2610.29348#page=25)

630M dense model · Two-stage switch to FineMath. Compare constant learning rate with decay during mid-training. Both finish at 100% math data.

Each view fixes the math token budget and final mix. Lower math loss is better. Check general-domain loss separately.

[Original source](https://learn.renaissancelabs.eu/research/#anneal-mix)
