# Which architecture fits the cluster?

Start with a dense decoder as the baseline. Compare at the same useful tokens and elapsed budget. Look for actual training stacks in the [Labs Atlas](https://labs.renaissancelabs.eu/stack/).

- Dense decoder with grouped-query attention — try for general generation and predictable placement. Profile KV cache at target inference context. [Llama 3](https://arxiv.org/abs/2407.21783)
- Sparse mixture of experts — consider when active compute limits scaling and you have memory for all weights. Log routing imbalance, dropped tokens and all-to-all time at the intended node count. [DeepSeek-V3](https://arxiv.org/abs/2412.19437)
- Hybrid attention and state space layers — test long sequences and recall at multiple positions. Verify kernel availability before comparing throughput. [Jamba](https://arxiv.org/abs/2403.19887)
- Existing base plus LoRA — use as a low-cost adaptation control. Save the exact base revision and adapter configuration. [Swedish recipe](https://learn.renaissancelabs.eu/recipes/prelude-9b-sv-hemma-v0.1/)

Estimate memory for parameters, gradients, optimizer states, activations and temporary buffers separately per rank. With replicated FP32 Adam states alone, two moments cost eight bytes per trainable parameter. Measure the first optimizer step and a checkpoint write. If activations dominate, reduce microbatch or checkpoint activations. If optimizer states dominate, evaluate sharding or adapters.
