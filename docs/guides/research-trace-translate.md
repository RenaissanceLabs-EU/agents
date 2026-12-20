# Is translating an explanation better than changing the reasoning language?

## Test

Compare direct native reasoning with an English solution followed by a translated explanation. Keep final answers fixed in a second pass to isolate explanation quality.

## Measure

Ask bilingual readers to identify missing assumptions and changed quantities. Also report total latency.

## Comparison

[Long Chain-of-Thought Across Languages · Table 2](https://arxiv.org/pdf/2508.14828#page=8)

Qwen3 8B Base · Train on translated or distilled s1k examples. Evaluate MATH-500 with reasoning in the target language.

Translation led on average across the nine non-English languages but not in every language. These are training choices, not translation of an already generated answer at inference.

[Original source](https://learn.renaissancelabs.eu/research/#trace-translate)
