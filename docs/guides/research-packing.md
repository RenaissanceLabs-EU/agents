# When does packing documents create false associations?

## Test

Train on identical packed batches with or without cross-document attention. Place unrelated fictional names and attributes on either side of boundaries.

## Measure

Measure false links across boundaries alongside throughput and ordinary validation loss.

## Comparison

[Document Packing · Table 4](https://arxiv.org/pdf/2512.14427#page=8)

Multi-hop questions · Compare refreshing document groups each epoch with reusing the same groups or only reshuffling their order.

Fixed packing raised the reported hallucination rate in these tasks. The design did not separately change the attention mask.

[Original source](https://learn.renaissancelabs.eu/research/#packing)
