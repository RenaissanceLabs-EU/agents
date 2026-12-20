# When does text-only instruction tuning weaken visual reasoning?

## Test

Tune one multimodal base on text alone or with a small visual replay set. Test chart reading and spatial questions before each epoch.

## Measure

Plot visual retention against text instruction gains at matched training steps.

## Related evidence

[ViFT · Table 3](https://arxiv.org/pdf/2502.11427#page=6)

Remove the text instruction component of ViFT while retaining caption training. Compare against the complete system on two visual tasks.

Text instructions helped in this setup. Caption training and ability fusion are still present. The study does not track forgetting over a long text-only run.

[Original source](https://learn.renaissancelabs.eu/research/#vision-retain)
