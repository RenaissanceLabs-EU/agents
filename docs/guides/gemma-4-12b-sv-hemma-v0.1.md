# Hemma on Gemma 4 12B: Pushing Swedish grammar to 95.3% Sv-BLiMP at home

Apply the Hemma Swedish SFT brand to Google's Gemma 4 12B Instruct on 27,119 curated, open-licensed Swedish and replay examples (RenaissanceLabsEU/hemma-sv-sft-v0.2) in ~1h 40m on a single 32 GB Apple M5 MacBook. Held-out validation loss drops from 4.319 to 1.059 (−3.26 nats), Swedish grammaticality on all 16 Tarnyd/sv-blimp phenomena jumps from 87.5% (56/64) to 95.3% (61/64), and we export both 4-bit MLX weights and on-device Q4_K_M / Q6_K GGUF files using llama.cpp 1.0.0.

[Original source](https://learn.renaissancelabs.eu/recipes/gemma-4-12b-sv-hemma-v0.1/)
