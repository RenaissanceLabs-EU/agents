# How realistic must a tool simulator be?

## Test

Vary simulated latency, empty results and response order independently. Reserve a separate implementation of the same harmless task for transfer testing.

## Measure

Compare task completion and unnecessary retries across implementations.

## Related evidence

[ToolBench-X · Table 2](https://arxiv.org/pdf/2606.25819#page=5)

Controlled tool failures · Compare final task success by exception type. Original fractions are converted to percentages.

These tests expose uneven robustness across simulated failure modes. Production transfer needs a separate live evaluation.

[Original source](https://learn.renaissancelabs.eu/research/#sim-transfer)
