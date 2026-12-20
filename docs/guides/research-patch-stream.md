# Can a streaming tokenizer commit to a boundary early?

## Test

Stream the same text in chunks of varying length. Compare online boundary decisions with full-sequence patching and allow a small rollback window.

## Measure

Measure revised boundaries, first-output latency and extra work per kilobyte.

## Comparison

[Dalirrooyfard & Ye · Table 3](https://arxiv.org/pdf/2610.19139#page=46)

Median time to emit the first token over 30 runs with the same r50k encoding. Lower is faster.

This measures the tokenizer alone. The wait for a safe boundary depends on the input and encoding.

[Original source](https://learn.renaissancelabs.eu/research/#patch-stream)
