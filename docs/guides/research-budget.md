# Should a model think longer or start over?

## Test

Use a development set to learn a simple rule based on disagreement between two short attempts. On new math questions compare one long attempt, a majority vote, and a policy that spends remaining tokens on revision only after disagreement. Charge the initial attempts to the policy.

## Measure

Plot correctness against total tokens and elapsed time. Compare the adaptive policy with the best fixed strategy chosen on development data. Report how often the first two answers agree and are both wrong.

## Comparison

[Yue et al. · Table 4](https://arxiv.org/pdf/2504.13837#page=23)

Qwen2.5 7B · GRPO checkpoints. Pass@k measures whether at least one of k attempts solves a problem.

On Omni-MATH test, first attempts improve while coverage at 256 attempts declines. The sampling budgets differ and do not imply equal token cost.

[Original source](https://learn.renaissancelabs.eu/research/#budget)
