# Should I label more examples or improve existing labels?

## Test

Spend equal annotation time on second captions for existing images or first captions for new ones. Train matched adapters with identical image exposure counts.

## Measure

Measure rare attribute recall and relation accuracy on unseen scenes per annotation hour.

## Related evidence

[EleutherAI · Mallen & Belrose · Table 1](https://arxiv.org/pdf/2410.13215#page=7)

Sequential supervised fine-tuning with weak labels priced at $0.10. At each budget, inspect the label mix with the best average accuracy across datasets and three seeds.

These are best observed mixes at the paper’s prices. The authors compare buying weak and strong labels, leaving targeted relabeling open.

[Original source](https://learn.renaissancelabs.eu/research/#paired-ratio)
