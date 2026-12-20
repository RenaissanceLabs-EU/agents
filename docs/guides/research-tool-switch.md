# When should a model delegate a task to a tool?

## Test

Compare always calling, never calling and calling when two short estimates disagree. Vary operand length and unit conversions.

## Measure

Separate tool selection, argument transcription and final answer errors. Include end-to-end delay.

## Comparison

[Ai2 · Olmo 3 · Table 31](https://arxiv.org/pdf/2512.13961#page=62)

Olmo 3 Instruct 7B · LitQA2 uses scientific corpus tools. SimpleQA uses search and browsing.

Tool access helped both tasks by different amounts. Compare latency and failure rates before routing every request.

[Original source](https://learn.renaissancelabs.eu/research/#tool-switch)
