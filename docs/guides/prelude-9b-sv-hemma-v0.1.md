# Hemma v0.1: Training a 9B Swedish model at home on an Apple M5 laptop

Fine-tune OpenEuroLLM's 9.1B Prelude-SFT-Propella-Excellent-v0.2 on 10,023 curated, open-licensed Swedish examples in 50 minutes on a single 32 GB Apple M5 MacBook using 4-bit MLX QLoRA. Validation loss drops from 2.242 to 1.434 (−0.81 nats), garbled Swedish spelling and word-fusion bugs disappear on qualitative probes, and both Swedish JSON keys and non-editing controls stay intact. This is Part 1 — we publish both ready-to-run 4-bit MLX weights and unfused LoRA adapters so we can continue training in Part 2.

[Original source](https://learn.renaissancelabs.eu/recipes/prelude-9b-sv-hemma-v0.1/)
