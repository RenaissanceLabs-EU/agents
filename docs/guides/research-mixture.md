# Can two labs rebuild the same preference data?

## Test

Independently rebuild a small sample twice using the same pinned upstream revisions. Log filters, seeds and tie handling. Compare canonical hashes of prompt, chosen and rejected text before comparing file hashes. Then change one upstream revision.

## Measure

Publish the revision manifest, counts after each filter and pair overlap. Distinguish changed rows from changed ordering. Agreement between rebuilds cannot prove identity with the original files.

## Comparison

[Learn recipe · OpenEuroLLM 9B](https://learn.renaissancelabs.eu/recipes/oellm-9b-threeway-dpo/#check)

Three-way DPO · Training averages over ten logged batches per point.

Use these as reference traces when rebuilding the mixture. Similar loss cannot prove identical data. The recipe documents missing revisions.

[Original source](https://learn.renaissancelabs.eu/research/#mixture)
