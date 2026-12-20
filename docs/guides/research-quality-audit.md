# How do I know if my training data is good enough?

## Test

Draw a blinded sample from both kept and rejected documents, stratified by source and language. Label usable text, near duplicates and errors. Compare two cutoffs on the same review set, then train equal-token pilots on each mix.

## Measure

Report precision among kept documents and recall of usable documents by group. Weight by sampling probability if you oversampled rejects. Confirm the choice on fresh downstream tasks.

## Comparison

[Hugging Face · FineWeb · Fig. 6 discussion](https://arxiv.org/pdf/2406.17557#page=6)

2019-18 Common Crawl snapshot after base filtering and deduplication. Each bar is a separate filtering choice.

The combined rules without terminal punctuation outperformed that rule alone on HellaSwag while discarding fewer tokens. Removal rates are approximate and do not measure precision or recall.

[Original source](https://learn.renaissancelabs.eu/research/#quality-audit)
