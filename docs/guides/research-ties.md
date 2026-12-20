# What information is lost when annotators call a tie?

## Test

Compare dropping ties, obtaining another vote and assigning an equal target probability. Match the annotation budget across versions.

## Measure

Report preference calibration and accuracy on held-out ties and decisive comparisons separately.

## Comparison

[DPO with ties · Table 2](https://arxiv.org/pdf/2409.17431#page=8)

Qwen2.5 3B Instruct · One epoch of preference tuning. Compare standard DPO on clear pairs with two tie-aware losses trained on clear and tied pairs.

The ordering changes with the regularization parameter β. Both the loss and the training pairs differ.

[Original source](https://learn.renaissancelabs.eu/research/#ties)
