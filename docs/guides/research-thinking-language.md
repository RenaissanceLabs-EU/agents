# Which language should a model reason in?

## Test

Keep the question and final answer in Swedish. Randomize four instructions across the same items: no language rule, English working, Swedish working, and a neutral instruction of similar length. Start with 30 arithmetic problems and 30 questions about Swedish culture checked by native speakers. Repeat with a larger token limit.

## Measure

Score the final answer blind. Report accuracy, truncation, tokens and actual trace language by task. Keep noncompliant cases in the main comparison. A written trace is observable text, not a window into the model’s internal language.

## Comparison

[Tam et al. · Table 1 · R1 Distill Llama 8B](https://arxiv.org/pdf/2505.17407#page=6)

MATH-500 · Select the prompt language. The authors started the written reasoning in English or the prompt language.

The comparison concerns written reasoning on math tasks. Swedish was not tested in this table. A prefill cannot establish a model’s internal language.

## Comparison

[Tam et al. · Table 1 · R1 Distill Qwen 14B](https://arxiv.org/pdf/2505.17407#page=6)

MATH-500 · Select the prompt language. The authors started the written reasoning in English or the prompt language.

The comparison concerns written reasoning on math tasks. Swedish was not tested in this table. A prefill cannot establish a model’s internal language.

## Comparison

[Tam et al. · Table 1 · QwQ 32B](https://arxiv.org/pdf/2505.17407#page=6)

MATH-500 · Select the prompt language. The authors started the written reasoning in English or the prompt language.

The comparison concerns written reasoning on math tasks. Swedish was not tested in this table. A prefill cannot establish a model’s internal language.

[Original source](https://learn.renaissancelabs.eu/research/#thinking-language)
