# Should synthetic tool tasks vary the goal or the interface?

## Test

Cross a small set of scheduling goals with several equivalent calendar APIs. Train on new goals or new schemas while holding trajectory counts fixed.

## Measure

Measure success on unseen goals, unseen interfaces and their intersection. Log invalid calls.

## Related evidence

[GenTool · Table 2](https://arxiv.org/pdf/2502.18990#page=7)

Compare fine-tuning with and without the extra task of ranking tools. The evaluation asks the model to select a tool and supply arguments.

The ablation changes the training task. It does not isolate goal diversity from interface diversity.

[Original source](https://learn.renaissancelabs.eu/research/#tool-variety)
