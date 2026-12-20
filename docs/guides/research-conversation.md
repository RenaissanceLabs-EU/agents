# Why do assistants cling to their first wrong guess?

## Test

Split 25 scheduling tasks into three messages. Make the last constraint invalidate the obvious first solution. Compare a normal conversation, a fresh chat with all user messages, and a fresh chat with a model-written summary. Include a control where the final detail changes nothing.

## Measure

Check every constraint with code. Count invalidated assumptions that survive, constraints lost in summaries and extra tokens. Compare recovery on the changed tasks with ordinary accuracy on controls.

## Comparison

[Renaissance Labs · Paper 64 · Exp. 2](https://learn.renaissancelabs.eu/runs/renaissancelabs/paper_64_correction-conditioned-adaptation-swedish-llm/)

Inkling 2 Mini · 12 tasks per correction condition.

Only one item separates the highest and lowest scores. This probes corrections, without isolating the cause of an early mistake.

[Original source](https://learn.renaissancelabs.eu/research/#conversation)
