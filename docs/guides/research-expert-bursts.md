# Can average expert balance hide short traffic spikes?

## Test

Replay mixed-domain and single-domain batches in different orders at fixed load. Record per-expert queues at each decoding step.

## Measure

Compare peak imbalance, idle time and tail latency with batch averages.

## Related evidence

[Data and learning-rate schedules · Table 13](https://arxiv.org/pdf/2610.29348#page=52)

MoE continuation · Average imbalance across 12 layers on two validation domains, before and after the switch to FineMath. One indicates balance.

Domain-specific imbalance changes with the checkpoint. Short-lived queue spikes require per-step telemetry that these validation averages cannot supply.

[Original source](https://learn.renaissancelabs.eu/research/#expert-bursts)
