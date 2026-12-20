# When does an image encoder earn its cost?

## Test

Compare patch-based and encoded input at several resolutions on the same scanned forms. Match visual token budgets and use a transcription-only control.

## Measure

Report exact field extraction by character size and runtime. Treat unmatched backbones as a confound.

## Related evidence

[Google DeepMind · Gemma 4 · Tables 6 and 12](https://arxiv.org/pdf/2607.02770#page=6)

Gemma 4 12B in thinking mode. Compare the same benchmark at two visual token budgets. The lower-budget table is on page 17.

InfographicVQA benefited more than MMMU Pro. Resolution changes cannot isolate encoder design or identify which regions should get more tokens.

[Original source](https://learn.renaissancelabs.eu/research/#raw-resolution)
