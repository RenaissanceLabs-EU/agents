# Can we recover missing labels in a large dataset?

## Test

Mask tags on a public sample of tagged cards. Remove label fields and badges. Split by model family to avoid near duplicates. Compare a keyword baseline with a classifier using descriptions and architecture. Then hand-check a small sample of genuinely untagged cards.

## Measure

Report macro F1 on hidden tags and precision at different coverage levels on untagged cards. Allow reviewers to mark cases as genuinely ambiguous.

## Related evidence

[Renaissance Labs · Router paper · Limitations](https://huggingface.co/RenaissanceLabsEU/one-model-router-v1/blob/main/paper/main.tex)

The authors counted 3,278,257 models in a Hugging Face Hub snapshot.

These are metadata counts at collection time. Validate inferred labels against manually checked examples before indexing them.

[Original source](https://learn.renaissancelabs.eu/research/#tags)
