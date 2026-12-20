# Can byte patches preserve unfamiliar names across scripts?

## Test

Evaluate matched byte and subword models on copy tasks with paired transliterations. Control for name length in bytes and include familiar names.

## Measure

Report exact spelling, latency and errors by script at equal input content.

## Related evidence

[Meta · Byte Latent Transformer · Table 3](https://arxiv.org/pdf/2412.09871#page=13)

Two 8B models trained on 1T tokens. CUTE tests operations on characters and words.

Spelling and character substitution test component skills. Neither measures exact copying of unfamiliar names across scripts.

[Original source](https://learn.renaissancelabs.eu/research/#byte-names)
