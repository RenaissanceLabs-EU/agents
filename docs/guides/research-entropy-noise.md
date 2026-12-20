# Does noise consume the compute intended for difficult words?

## Test

Insert irrelevant random strings or meaningful rare terms into the same documents. Compare entropy-based patching with fixed-width patches at equal average patch count.

## Measure

Count patches assigned to noise and measure answer accuracy on clean facts elsewhere.

## Related evidence

[Meta · Byte Latent Transformer · Table 3](https://arxiv.org/pdf/2412.09871#page=13)

HellaSwag · 8B models trained on 1T tokens. Select an input perturbation to compare the reported scores.

Noise lowered scores for both models. The experiment does not measure how many compute cycles went to the noisy spans.

[Original source](https://learn.renaissancelabs.eu/research/#entropy-noise)
