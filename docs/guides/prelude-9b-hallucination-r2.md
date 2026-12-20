# SFT warm start, then on-policy DPO, against hallucination

Take a 9B model that invents an answer for 98% of made-up names. Fine-tune it on honest answers for 12 minutes, then run a short DPO round on its own mistakes. Fabrication falls to 2%.

[Original source](https://learn.renaissancelabs.eu/recipes/prelude-9b-hallucination-r2/)
