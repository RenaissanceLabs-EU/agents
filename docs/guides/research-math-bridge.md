# Should worked examples enter before instruction tuning?

## Test

Place identical worked examples in continued pre-training or supervised tuning. Match target tokens and test novel variants with no solution overlap.

## Measure

Compare correct answers, format compliance and transfer to an unseen family of problems.

## Comparison

[Ai2 · Olmo 3 · Table 10](https://arxiv.org/pdf/2512.13961#page=29)

OlmoBaseEval · Round 3 mid-training mix with and without thinking traces and instruction examples.

The full mixture raised math scores. Removing both data types together prevents attributing the difference to worked solutions alone.

[Original source](https://learn.renaissancelabs.eu/research/#math-bridge)
