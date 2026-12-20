# How quickly does a quality classifier go stale?

## Test

Freeze a classifier at one crawl date. Label samples from three later crawls and compare its rankings with a refreshed model on the same pages.

## Measure

Track precision among retained pages and recall of newly introduced formats at fixed volume.

## Related evidence

[Time Waits for No One! · Table 2](https://arxiv.org/pdf/2111.07408#page=6)

Temporal degradation scores for classifiers evaluated on text from other periods. Larger scores indicate faster deterioration.

Periods vary by dataset. These are publisher, framing and review labels. To estimate a quality filter’s lifetime, repeat the test on human-rated web samples by crawl date.

[Original source](https://learn.renaissancelabs.eu/research/#filter-age)
