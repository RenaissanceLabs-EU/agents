# Can new training data replace an outdated fact without erasing its history?

## Test

Create a fictional directory with dated changes. Continue training using only current entries or a dated history. Keep frequencies equal per entity.

## Measure

Score present and past queries separately, including unchanged entries as controls.

## Comparison

[Learn · Dated memory test](https://learn.renaissancelabs.eu/data/research_directory.py)

Teach a byte GRU eight fictional 2024 station codes, then change every code in 2025. Train 120 more updates on the new entries alone or alternate dated versions at equal examples per station.

Five seeds, eight stations each. Both versions use explicit years. This tests recall of a tiny directory without generalization to natural questions.

## Related evidence

[TiC-LM · Table 3](https://arxiv.org/pdf/2504.02107#page=8)

3B models · 440B tokens. Log perplexity relative to the July 2024 oracle on changed versus unchanged Wikipedia content, in distribution.

Lower is better. This measures adaptation to changes in text. Verify individual updated facts and nearby unchanged facts in a separate recall test.

[Original source](https://learn.renaissancelabs.eu/research/#fact-update)
