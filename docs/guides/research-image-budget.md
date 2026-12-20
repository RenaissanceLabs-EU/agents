# Which image regions deserve the next thousand tokens?

## Test

Compare a uniform resize, a question-guided crop and a thumbnail plus crop. Match visual tokens and test questions needing one region or several.

## Measure

Report extraction accuracy and cross-region errors at equal cost.

## Comparison

[Semantic prominence-aware budgeting · Table 4](https://arxiv.org/pdf/2603.14892#page=12)

LLaVA-1.5 7B keeps 64 visual tokens. Split them between salient regions and broader coverage using the benchmark average or an image-specific allocation.

Adaptive allocation improves GQA here but slightly lowers TextVQA. The budget stays at 64 tokens throughout.

## Related evidence

[Google DeepMind · Gemma 4 · Tables 6 and 12](https://arxiv.org/pdf/2607.02770#page=6)

Gemma 4 12B in thinking mode. Compare the same benchmark at two visual token budgets. The lower-budget table is on page 17.

InfographicVQA benefited more than MMMU Pro. Resolution changes cannot isolate encoder design or identify which regions should get more tokens.

[Original source](https://learn.renaissancelabs.eu/research/#image-budget)
