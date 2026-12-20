# Where should a tokenizer split long numbers?

## Test

Train small matched models with left-aligned, right-aligned or single-digit splits. Generate unseen addition tasks grouped by carry length.

## Measure

Measure accuracy and tokens per answer for different digit lengths. Hold out longer inputs.

## Comparison

[Tokenization Counts · Figure 4 discussion](https://arxiv.org/pdf/2402.14903#page=3)

GPT-3.5 Turbo 0301 · Addition with standard left-to-right chunks or comma-separated groups aligned from the right.

Commas change the input format too. Test the same operands with a controlled tokenizer before choosing a vocabulary.

[Original source](https://learn.renaissancelabs.eu/research/#numeric-chunks)
