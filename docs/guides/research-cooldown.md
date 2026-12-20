# Can a cooled-down checkpoint resume efficient learning?

## Test

Resume before and after cooldown with a fixed new corpus. Compare a warm restart with continuing at the final learning rate.

## Measure

Count tokens needed to reach the same new-domain loss and record old-domain regressions.

## Comparison

[Continual pre-training · Table 3](https://arxiv.org/pdf/2403.08763#page=16)

405M models · Resume from 300B Pile tokens for 300B more on SlimPajama using a learning-rate rewarm, or train jointly on both corpora.

With 5% replay, mean loss approached joint training. This comparison combines replay and schedule choices. It does not isolate the effect of the rewarm.

[Original source](https://learn.renaissancelabs.eu/research/#cooldown)
