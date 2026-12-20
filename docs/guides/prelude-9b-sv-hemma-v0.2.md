# Hemma v0.2 (Part 2): Prelude 9B on expanded Swedish data + on-device GGUF

Part 2 scales our home-forged Prelude 9B Swedish fine-tune to the 27,119-row hemma-sv-sft-v0.2 dataset (2,000 steps, 664.0k supervised tokens, ~1h 35m on Apple M5) with 100% matched hyperparameters against Gemma 4 12B Hemma v0.1. Held-out validation loss drops from 1.815 to 0.869 at step 1,200 (−0.946 nats), Swedish Facts improves from 10.0% to 13.3%, everyday Swedish emails become completely natural, and we document the exact SentencePiece SFT special-token patch required to export clean Prelude GGUF files for Ollama and llama.cpp.

[Original source](https://learn.renaissancelabs.eu/recipes/prelude-9b-sv-hemma-v0.2/)
