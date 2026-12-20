# When do near duplicates teach useful regional differences?

## Test

Compare document deduplication with paragraph deduplication on regional manuals. Match the retained token budget and train two small models.

## Measure

Score held-out regional exceptions separately from shared rules and measure copied passages.

## Related evidence

[DataComp-LM · Table 17](https://arxiv.org/pdf/2406.11794#page=61)

1B scale · Four separate deduplication choices on a 76B-token crawl. Inspect removal and benchmark scores together.

The aggregate CORE score cannot show which regional exceptions were lost. Audit a regional holdout before adopting a filter.

[Original source](https://learn.renaissancelabs.eu/research/#dup-local)
