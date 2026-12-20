# How brittle is conditional memory to a spelling change?

## Test

Compare original passages with punctuation edits, alternate spellings and paraphrases. Log lookup overlap and repeat on a matched model without lookup memory.

## Measure

Measure recall loss by edit type and whether lookup changes predict errors after controlling for token length.

## Related evidence

[Learn · Character lookup test](https://learn.renaissancelabs.eu/data/research_lookup.py)

Delete one letter at every possible position in 2,986 distinct English-alphabet words from Learn transcripts. Count the original distinct lookup keys still present, averaging first by word.

Exact character sequences of length 2–5 stand in for memory keys. This measures key survival only. A model could recover the answer through other paths.

[Original source](https://learn.renaissancelabs.eu/research/#lookup-edits)
