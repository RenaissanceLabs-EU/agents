# Does training on one tool at a time improve transfer?

## Test

Compare blocked and interleaved practice on search, sorting and scheduling. Rotate the block order across seeds and match calls per tool.

## Measure

Evaluate all tools after each block and include a final task requiring two tools together.

## Related evidence

[Continually Learning LLMs · Table 8](https://arxiv.org/pdf/2404.09339#page=18)

Advanced arithmetic benchmark with oracle tools. OPT-125M learns sequentially, either moving on entirely or replaying older examples. Means across ten seeds.

Replay changes exposure to earlier tools. Final accuracy and forgetting measure retention here. Transfer to unseen tools needs a separate test.

[Original source](https://learn.renaissancelabs.eu/research/#task-order)
