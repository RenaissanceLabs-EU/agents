# When should a model say “I don’t know”?

## Test

Make pairs of real and invented names from the same profession. Keep the question fixed. Compare the default prompt with one that asks the model to abstain only when it cannot identify the person. Have a reviewer check answers against a reference without seeing the prompt.

## Measure

Report fabrication on invented names, refusals on real names and correct answers on real names. Look for fewer refusals without more fabrications.

## Comparison

[Learn recipe · Prelude 9B](https://learn.renaissancelabs.eu/recipes/prelude-9b-hallucination-r2/#check)

Fabricated answers on invented subjects, using the default mode for the final model.

After DPO the model also declined 31 of 80 questions about well-known people. Measure unnecessary refusals separately.

[Original source](https://learn.renaissancelabs.eu/research/#abstention)
