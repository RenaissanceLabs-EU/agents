# Did the model fail, or did the scorer miss the answer?

## Test

Start without a model. Test the scorer on known labels, then on the same labels with quotes, whitespace and explanations. Require ambiguous answers to stay unclassified. Next, rerun the six orders and compare parsed answers with blind human labels.

## Measure

Separate malformed outputs, parsing errors and wrong predictions. Report the range of human-checked accuracy across orders on the same items.

## Comparison

[Renaissance Labs · Paper 08 · Exp. 3](https://learn.renaissancelabs.eu/runs/renaissancelabs/paper_08_in-context-order-and-label-bias-swedish-llm/)

Inkling 2 Mini · 12 tasks per format in a follow-up scoring check.

All six orders scored zero in experiment 1. This follow-up scored perfectly across formats. Audit the scoring pipeline before interpreting order effects.

[Original source](https://learn.renaissancelabs.eu/research/#order)
