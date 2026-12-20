# Which checkpoint should I promote?

Freeze a baseline, decision metric, critical regression slices and maximum serving cost before comparing candidates. Use the [Evals Atlas](https://evals.renaissancelabs.eu/) and benchmark-search to check language, task fit and runner support.

- Language modeling — held-out loss by source. If tokenizers differ, compare loss per byte on identical text.
- Instructions — IFEval for verifiable constraints, plus blinded task-specific comparisons. Inspect failure examples and judge order bias.
- Multilingual — EuroEval for supported languages and native-speaker review for register. For Swedish, add AstridEval where its categories fit.
- Reasoning — GSM8K as a quick math regression check. Include private fresh problems and report accuracy alongside generated tokens and sampling budget.
- Tool use — BFCL for structured calls plus sandboxed end-to-end task completion. Separate invalid arguments from tool failures.

Use metabench to generate native runner commands. Record versions, templates, shots, decoding, stop rules and sample IDs. Compare paired outcomes and bootstrap over independent tasks. If a key slice regresses or the win is within uncertainty, retain the baseline and collect more evidence. Reserve the untouched final test for the selected checkpoint.

[Evaluation cadence](https://learn.renaissancelabs.eu/research/#longitudinal)
