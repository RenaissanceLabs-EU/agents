# Does a translated benchmark still test unfamiliar examples?

## Test

Search a documented corpus for exact and translated matches. Validate a sample by hand and create fresh matched items with changed values.

## Measure

Compare score changes on matched and unmatched groups. Report retrieval precision without treating a match as proof of memorization.

## Comparison

[Multilingual contamination report · Table 1](https://arxiv.org/pdf/2410.16186#page=2)

Count of flagged models out of seven tested, derived by counting contamination marks for each benchmark.

A flag applies to the dataset and model under this detection method. It cannot establish whether a specific translated item was memorized.

[Original source](https://learn.renaissancelabs.eu/research/#language-leak)
