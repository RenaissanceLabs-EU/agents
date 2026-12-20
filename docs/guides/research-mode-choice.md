# Can a model learn when to skip a long explanation?

## Test

Label tasks by whether extra reasoning improved a held-out teacher’s answer. Teach an explicit mode choice and compare with always-fast and always-slow policies.

## Measure

Report latency, accuracy and needless long responses by difficulty on fresh tasks.

## Comparison

[Qwen · Qwen3 · Table 26](https://arxiv.org/pdf/2505.09388#page=25)

Qwen3 8B · Compare thinking and direct response modes on Portuguese benchmarks.

Reasoning gains vary by task. The study does not measure a learned routing rule or compare latency at equal cost.

[Original source](https://learn.renaissancelabs.eu/research/#mode-choice)
