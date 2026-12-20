# How often should I save a checkpoint?

## Test

Measure the time training actually stalls and the time until a save becomes durable. Replay the interruption timestamps against candidate save schedules. Test an interrupted write using a disposable run.

## Measure

Add blocked time, lost training progress and restore time. Track the worst rollback as well as the average. Use the last completed, verified save for recovery.

## Comparison

[Learn · Blocking checkpoint test](https://learn.renaissancelabs.eu/data/research_controls.py)

Run 64 more GRU updates after warmup. Change the interval between synchronous saves of weights, AdamW state and step. Each file is flushed and synced. Medians across five seeds.

This tiny local CPU run measures blocking time. It excludes network storage and failure rates. More frequent saves reduce potential replay work.

## Related evidence

[DataStates-LLM · Figures 11–12 and discussion](https://arxiv.org/pdf/2406.10707#page=12)

The authors varied checkpoint frequency over 50 training iterations. Compare the reported lower bounds on checkpoint throughput speedup for DataStates-LLM over the alternatives.

These are bounds across comparisons. To choose a save interval, measure blocking time on your own storage and estimate lost work between failures.

[Original source](https://learn.renaissancelabs.eu/research/#save-frequency)
