# How much does verifier error distort learning?

## Test

Train with a clean math checker and versions that randomly reject answers or systematically miss equivalent fractions. Match total error rates.

## Measure

Use an independent exact checker to compare correctness and the diversity of valid answer forms.

## Comparison

[TinyV · Table 1](https://arxiv.org/pdf/2505.14625#page=9)

Qwen2.5 7B · Final math accuracy after training with three different answer checkers.

TinyV led on HardVerify-Math but trailed Prime on AMC. Benchmark-specific differences can be hidden by a mean.

[Original source](https://learn.renaissancelabs.eu/research/#checker-gap)
