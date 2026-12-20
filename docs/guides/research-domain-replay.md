# How much general text keeps a specialist multilingual?

## Test

Hold specialist exposure fixed and add several amounts of multilingual replay. Include a compute-matched run with extra specialist text.

## Measure

Find the smallest replay share that preserves held-out language scores within a predefined margin.

## Comparison

[Continual pre-training · Table 3](https://arxiv.org/pdf/2403.08763#page=16)

405M parameters · Start with 300B Pile tokens and continue on a German stream. Compare English retention with German adaptation.

Replay recovered much of the English performance, with a small difference on German HellaSwag. Two replay fractions cannot establish an optimum.

[Original source](https://learn.renaissancelabs.eu/research/#domain-replay)
