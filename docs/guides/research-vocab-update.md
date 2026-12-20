# When is it worth adding vocabulary halfway through training?

## Test

Continue a small checkpoint unchanged or add frequent pieces initialized from their component embeddings. Match source bytes and record extra compute.

## Measure

Compare bits per byte, downstream accuracy and recovery time on original languages.

## Related evidence

[Teaching Old Tokenizers New Words · Table 1](https://arxiv.org/pdf/2512.03989#page=6)

Llama 2 · Average relative gain in bytes per token over a separately trained extension across 70 languages.

This compares extension methods at each size. Compression alone cannot determine when retraining the embeddings pays for itself.

[Original source](https://learn.renaissancelabs.eu/research/#vocab-update)
