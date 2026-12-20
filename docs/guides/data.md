# Which data should go into the run?

Choose a source by the capability you need to change. These are starting points for a pilot. Check the source card, redistribution terms and revision before use.

- English web pretraining — [FineWeb-Edu](https://huggingface.co/datasets/HuggingFaceFW/fineweb-edu) for an education-focused arm. Keep a general-web control and check coverage outside educational writing.
- Multilingual web — [FineWeb2](https://huggingface.co/datasets/HuggingFaceFW/fineweb-2). Measure tokens after filtering by language and script. Audit the rejected tail with native speakers.
- Instruction following — [Tulu 3 SFT](https://huggingface.co/datasets/allenai/tulu-3-sft-mixture). Trace each component and inspect assistant masks, empty answers and template boundaries.
- Preference tuning — [UltraFeedback Binarized](https://huggingface.co/datasets/HuggingFaceH4/ultrafeedback_binarized). Audit ties, length bias, judge provenance and prompt identity across splits.

Search the [Data Atlas](https://data.renaissancelabs.eu/) for alternatives. Run the dataset-quality skill against a local sample and a frozen validation file. Sample accepted and rejected documents separately. Record row counts, exact and fuzzy overlap, language mix, tokenizer revision and duplicate clusters. Split by source family before packing. Keep sensitive records out of logs.

Pilot two mixes with matched token counts, seeds and schedules. Inspect held-out loss by language and task at the same token budget. Reject gains driven by evaluation overlap. [Quality audit experiment](https://learn.renaissancelabs.eu/research/#quality-audit)
