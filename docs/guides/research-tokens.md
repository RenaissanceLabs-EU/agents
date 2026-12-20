# Who gets less context for the same price?

## Test

Start with a CPU audit. Tokenize parallel documents with two public tokenizers. Mark where the answer appears in each translation. Then compare a model under a fixed token cap and a cap that preserves the same complete paragraphs across languages.

## Measure

Report cost per complete document, how often the evidence survives and accuracy when it survives. Have native speakers check the pairs with the largest differences.

## Comparison

[Renaissance Labs · Paper 46 · Exp. 1](https://learn.renaissancelabs.eu/runs/renaissancelabs/paper_46_tokenization-burden-swedish/)

Hemma Gemma 4 12B Flow · 16 Swedish and English text pairs.

The Swedish samples used more tokens per word. Words differ in information content across languages. Measure truncation on your own documents.

[Original source](https://learn.renaissancelabs.eu/research/#tokens)
