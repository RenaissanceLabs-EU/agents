# Why is the job stuck or slow?

Read scheduler state and logs together. Compare the first failing rank with its peers before changing configuration.

- PENDING — inspect the reason with squeue. Priority and resources indicate queue pressure. Invalid account, dependency or time limits require a configuration review.
- GPU out of memory (CUDA OOM) — record the failure phase and measure per-rank peaks. If backward fails, test a smaller microbatch with equivalent accumulation. If optimizer initialization fails, inspect state placement. Slurm host RAM exhaustion is a different failure.
- NCCL timeout or hang — locate the earliest exception on any rank. Compare step counts, dataloader lengths, visible GPUs, rank mapping and rendezvous address. Test one node before increasing transport timeouts.
- Low throughput — compare data wait, useful tokens per second, communication time, padding fraction and checkpoint stalls. Hold token counts constant and change one variable at a time.
- NaN or loss spike — save the batch identifier, gradient norm, update norm, scaler and learning rate. Compare a healthy replay with a replacement batch before committing to a restart.

[Slurm accounting](https://slurm.schedmd.com/sacct.html) · [Loss spike experiment](https://learn.renaissancelabs.eu/research/#loss-spike)
