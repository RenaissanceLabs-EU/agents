# Which layers still need dense attention?

## Test

On a small trained model, vary which layers retain dense access under a fixed attention budget. Include evenly spaced and late-only schedules.

## Measure

Measure two-hop retrieval, latency and peak memory as distractors grow. Repeat after short adaptation.

## Comparison

[NLL-guided layer selection · Table 1](https://arxiv.org/pdf/2606.27791#page=5)

Qwen3 4B Thinking · LongMemEval 24k, 500 samples. Keep full attention in nine of 36 layers and vary their placement.

The selected layers matter even at the same budget. The paper estimates roughly four percentage points of uncertainty either side of each score.

[Original source](https://learn.renaissancelabs.eu/research/#hybrid-layers)
