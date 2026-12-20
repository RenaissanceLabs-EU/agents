# language-probe

Zero-GPU language-readiness probe for Hugging Face base models. Measures tokenizer efficiency (fertility, bytes/token, parity vs. English on parallel text, word fragmentation, sub-character byte tokens) and optionally fetches only the needed input-embedding rows via HTTP range requests to inspect norm ratios, low-norm occurrence rates, and embedding isotropy without downloading full checkpoints. Includes Spearman correlation with permutation p-values against benchmark scores.

[Original source](https://skills.renaissancelabs.eu/skill/language-probe/)
