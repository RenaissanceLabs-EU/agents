# How should I trade model size against training time?

## Test

Compare two model sizes from the same family. Match approximate training compute by giving the smaller one proportionally more tokens. Keep the data distribution and tokenizer fixed. Benchmark both on identical prompts, hardware and batch sizes.

## Measure

Report quality, measured training cost and cost per thousand answers. Plot total cost against request volume at a fixed quality floor. Include failed requests and mark configurations that never meet the floor.

## Comparison

[DeepMind · Chinchilla · Table 6](https://arxiv.org/pdf/2203.15556#page=11)

Similar training compute, different allocations. Five-shot MMLU averaged over 57 tasks.

The smaller model trained on more tokens. This comparison does not fix every training choice or estimate inference costs.

[Original source](https://learn.renaissancelabs.eu/research/#compute)
