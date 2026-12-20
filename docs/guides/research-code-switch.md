# Does a shared vocabulary penalize code-switching?

## Test

Fit equal-size vocabularies with and without naturally mixed text. Score the same bilingual messages and matched monolingual translations.

## Measure

Measure tokens per character near each switch and how often the last sentence is truncated.

## Comparison

[Renaissance Labs · Paper 50 · Exp. 1](https://learn.renaissancelabs.eu/runs/renaissancelabs/paper_50_code-switching-robustness-swedish-llm/)

Inkling 2 Mini · 12 items at each level of language mixing.

Accuracy stayed flat while confidence moved. This probe measures answers, not token cost. Count tokens on matched translations separately.

[Original source](https://learn.renaissancelabs.eu/research/#code-switch)
