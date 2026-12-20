# Should the next thousand examples cover new tasks or harder cases?

## Test

Fine-tune three adapters with equal training tokens. Spend the new data budget on hard in-domain examples, a range of related domains, or an even mix. Match label review effort. Hold out entire task families before selecting any data.

## Measure

Compare performance on current failures, a random sample of ordinary requests and unseen families. Repeat with different example draws so one unusually helpful batch cannot decide the outcome.

## Comparison

[Only-IF · Table 3](https://arxiv.org/pdf/2410.04717#page=11)

Start with 20k UltraInteract examples. Add 20k examples from one source or split the addition equally across two.

Source, difficulty and style vary together. Compare these mixtures at fixed example count before treating diversity as the explanation.

[Original source](https://learn.renaissancelabs.eu/research/#diversity)
