# When is it worth training on the same text twice?

## Test

Branch from a common small checkpoint after one pass. Repeat the original sample, add fresh material from a broader domain or mix the two equally. Keep token count and learning rate fixed. Remove overlaps with evaluation sets before training.

## Measure

Compare loss on unseen in-domain and general text, and exact continuation rates on training passages. Plot each against tokens processed to identify when another pass stops helping.

## Comparison

[Muennighoff et al. · Table 4](https://arxiv.org/pdf/2305.16264#page=33)

C4 · 2.8B parameters, 55B tokens seen per run. Each score averages five seeds with fewer unique tokens at higher epoch counts.

These are normalized scores averaged over zero to five shots. The paper reports standard errors. Small differences between early epochs may be noise.

[Original source](https://learn.renaissancelabs.eu/research/#repetition)
