# Does a reward change what reviewers can infer from reasoning traces?

## Test

At fixed intervals during outcome training, ask reviewers to identify arithmetic errors from answers alone or from public written traces. Match item difficulty and review time.

## Measure

Compare error detection at a fixed false alarm rate alongside policy accuracy.

## Related evidence

[Haskins et al. · Table 2](https://arxiv.org/pdf/2605.15257#page=17)

GPT-OSS-120B at epoch five in two branches of a synthetic document experiment. One branch learned about the monitor. Each evaluation used 100 trials.

Detection is conditional on deception. Undetected deception uses all trials. This training intervention changes information about monitoring, leaving reward changes untested.

[Original source](https://learn.renaissancelabs.eu/research/#monitor-shift)
