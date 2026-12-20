# From a smoke test to a Slurm allocation

On the target cluster, inspect sinfo, account limits, partition, GPU request syntax, allowed walltime, compute-node network policy and shared storage. On Berzelius consult [NSC](https://nsc.liu.se/support/systems/berzelius-software/berzelius-apptainer/) for current local guidance. Do not copy someone else’s allocation. Use the supercomputers skill for Berzelius, LUMI and Leonardo. Replace placeholders in scheduler directives with literal paths before submission. Run compute tests only inside allocations.

1. Pin code commit, environment, tokenizer and dataset hashes. Stage cached weights and a small data shard. Verify every node sees the same paths and has space for two checkpoints.
2. Run a tiny overfit test. Check masks, decoded batches and finite loss. Force a save, stop and restore. Run the same workload on two devices and check that ranks consume distinct examples.
3. In the generated script one Slurm task starts torchrun on each node. Each local worker must bind LOCAL_RANK and initialize distributed training. Adapt GPU flags, modules, network interface and rendezvous port to the site. Never multiply one launcher per GPU by one worker per GPU.
4. Calculate effective sequences per update as microbatch × accumulation × data replicas. Tensor and pipeline ranks are not data replicas. Compare non-padding tokens per second and peak memory after warmup. Reserve time for the final save.
5. Where supported, validate with `sbatch --test-only smoke.sbatch`. Review the GPU-hour ceiling, then submit only when authorized. Preserve the returned job ID and command.

[Slurm sbatch](https://slurm.schedmd.com/sbatch.html) · [PyTorch torchrun](https://docs.pytorch.org/docs/stable/elastic/run.html)
