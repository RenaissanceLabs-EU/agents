# When should an agent receive partial credit?

## Test

Compare terminal rewards with rewards for verified milestones on a scheduling simulator. Include tasks where a correct plan requires undoing a step.

## Measure

Track completed bookings and wasted actions, especially when intermediate scores rise without success.

## Comparison

[Lightman et al. · Figure 3](https://arxiv.org/pdf/2305.20050#page=7)

MATH subset · 1,860 solutions per problem. Reward models ranked candidates using final outcomes or step-level supervision.

This measures math solution selection. Whether milestone rewards improve a scheduling agent still needs a policy training experiment.

[Original source](https://learn.renaissancelabs.eu/research/#rl-density)
