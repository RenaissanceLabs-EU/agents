# Which signals warn that training is about to become unstable?

## Test

Replay short runs near the stability boundary. Log attention logits, gradient norms and residual magnitudes. Fit warning thresholds on half the runs.

## Measure

Report warning lead time and false alarms per thousand steps on held-out seeds.

## Comparison

[Learn · Update size warning test](https://learn.renaissancelabs.eu/data/research_directory.py)

After 64 GRU updates, try six learning rates. Flag an update when its L2 size reaches 22.55% of the previous weight norm. Test whether loss exceeds twice its initial value within seven more steps.

Fit on five seeds, evaluate on five new seeds at the same six rates. Branches share starting states within a seed. This threshold is specific to induced learning-rate shocks.

## Related evidence

[AWS · HLAT 70B · Figure 2](https://arxiv.org/pdf/2404.10630#page=5)

Gradient spike events by duration. The team compared the norm against a running average over 20 steps.

797 of 922 events resolved in one step. These counts describe persistence, without establishing how well a threshold predicts divergence.

[Original source](https://learn.renaissancelabs.eu/research/#clip-trigger)
