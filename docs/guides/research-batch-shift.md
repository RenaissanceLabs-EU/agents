# Does changing the batch size change the best data mix?

## Test

Cross two effective batch sizes with two rare-domain sampling rates. Tune the learning rate separately using an equal search budget.

## Measure

Report rare-domain loss and overall loss at equal tokens, including variability across seeds.

## Comparison

[Learn · Batch and mixture sweep](https://learn.renaissancelabs.eu/data/research_replay.py)

Train a byte-level GRU on 2,048 sequences from AI and psychology transcripts per run. Change the AI share and batch size. Each point averages five seeds. Lower loss is better.

Matching sequences gives the larger batch fewer updates. Learning rate stays at 0.008. Each evaluation uses one held-out transcript, so compare within a task.

## Related evidence

[EleutherAI · Pythia 160M](https://github.com/EleutherAI/pythia/tree/a19eecb807ec2c79a39ebf18108816e6ffffc1d5/evals/pythia-v1/)

Five-shot evaluation at matched nominal token budgets. The smaller batch takes four updates for each standard update.

Both series use the same number of prompt examples. These runs vary batch size and update count. A data mixture sweep would be needed to find an optimal mix.

[Original source](https://learn.renaissancelabs.eu/research/#batch-shift)
