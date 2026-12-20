# Should the next rollout revisit a hard prompt or try a fresh one?

## Test

Compare uniform sampling with extra attempts on prompts of intermediate success. Count pilot attempts against the same generated-token budget.

## Measure

Evaluate fresh first-attempt accuracy, solution diversity and tokens per verified success.

## Comparison

[HeaPA · Table 4](https://arxiv.org/pdf/2601.22448#page=18)

Qwen2.5-7B-Instruct with GRPO. Compare uniform prompt sampling, adaptive sampling and a difficulty curriculum against HeaPA, which adds new prompts.

HeaPA changes both the sampler and the training pool. The fixed-pool arms isolate alternative ways of choosing prompts. A single next rollout can still go either way.

## Related evidence

[Depth-Breadth Synergy in RLVR · Table 11](https://arxiv.org/pdf/2508.13755#page=27)

Qwen2.5-Math-1.5B with DARS-HW. Both runs cap samples per prompt at 64 for 200 steps. One then lowers the cap linearly to 16.

Check both metrics. A higher average single-attempt score came with fewer problems solved at least once in 128 tries. This preliminary comparison tests a schedule across prompts.

[Original source](https://learn.renaissancelabs.eu/research/#rollout-mix)
