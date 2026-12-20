# Can I resume this checkpoint?

For a timeout, preemption or crash, preserve the original directory. A successful load alone does not establish a correct resume.

1. Check the completion marker, expected shard count, file sizes and recorded digests. Reject partial writes. Load only trusted checkpoints using the project’s supported loader.
2. Compare model and tokenizer revision, parameter shapes, finite values and a fixed forward pass. Check optimizer moments, scheduler, mixed precision scaler, RNG states, sampler epoch, data cursor and global token count.
3. Restore to a new output directory. Compare one update against an uninterrupted reference with the same batch, topology and seed. If exact replay is unavailable, record the tolerance and compare several updates.
4. If state is missing, call the result a warm start. If files are broken, fall back to the last verified complete save. Investigate the original failure before restarting.
5. Measure blocked seconds per save and time to durable storage. Compare replay cost at candidate intervals against your own interruption history. Reserve enough walltime to flush the last checkpoint.

[Controlled restart](https://learn.renaissancelabs.eu/research/#resume-order) · [Checkpoint health](https://learn.renaissancelabs.eu/research/#checkpoint-health)
