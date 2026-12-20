# lora-subspace

Analyze weight-delta (LoRA) subspace convergence across independent adapters of the same base model. Discovers cohorts via the local hf-model-search index, downloads only lightweight adapter safetensors, and computes exact low-rank SVD, layer/projection energy localization, effective rank, Frobenius cosine similarity, and Grassmann subspace overlap enriched over random baselines (with within-domain vs. between-domain contrast).

[Original source](https://skills.renaissancelabs.eu/skill/lora-subspace/)
