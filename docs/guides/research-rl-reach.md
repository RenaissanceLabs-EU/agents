# Does reinforcement learning teach new skills or make old ones easier to sample?

## Test

Start with a matched base and reward-trained checkpoint. Generate 32 solutions per fresh, automatically checkable math problem. Plot performance at 1, 4, 16 and 32 tries. If the curves cross, repeat with more samples. To isolate curriculum effects, train a second pair with identical token budgets and different example schedules.

## Measure

Report the fraction solved at least once at each budget and by total generated tokens. Inspect newly solved examples for lucky guesses. A finite sample cannot prove that the base model could never solve an item.

## Comparison

[Yue et al. · Table 4](https://arxiv.org/pdf/2504.13837#page=23)

Qwen2.5 7B · GRPO checkpoints. Pass@k measures whether at least one of k attempts solves a problem.

On Omni-MATH test, first attempts improve while coverage at 256 attempts declines. The sampling budgets differ and do not imply equal token cost.

[Original source](https://learn.renaissancelabs.eu/research/#rl-reach)
