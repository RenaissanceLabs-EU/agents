# When should vision enter a text training run?

## Test

Train with interleaved text and images from the start or delay the same image batches until later. Match total exposure and optimizer steps.

## Measure

Compare text loss, spatial reasoning and time to recover after the first image batch.

## Comparison

[Moonshot AI · Kimi K2.5 · Table 1](https://arxiv.org/pdf/2602.02276#page=3)

Vision begins at 0%, 50% or 80% of training. Vision shares during joint training rise from 10% to 20% to 50% to match total token budgets.

The schedule and mix change together. Early fusion led on OCR, while text reasoning barely moved.

[Original source](https://learn.renaissancelabs.eu/research/#multimodal-order)
