# How do we teach a model to ask for missing details?

## Test

Compare supervised clarification examples with preference pairs favoring a useful follow-up. Mix complete and incomplete requests that differ by one field.

## Measure

Measure unnecessary questions, invented details and completion after one reply.

## Comparison

[Renaissance Labs · Paper 62 · Exp. 2](https://learn.renaissancelabs.eu/runs/renaissancelabs/paper_62_clarification-vs-fabrication-swedish-public-sect/)

Inkling 2 Mini · 12 tasks per condition, with or without an instruction to ask for missing details.

The explicit instruction also triggered questions on complete requests. Check both cases before rewarding more clarifications.

[Original source](https://learn.renaissancelabs.eu/research/#refusal-repair)
