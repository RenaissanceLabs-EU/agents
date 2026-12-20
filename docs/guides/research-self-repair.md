# Should demonstrations include failed attempts and recovery?

## Test

Construct paired successful traces with and without a recoverable calendar lookup error. Train matched adapters and vary the error type at test time.

## Measure

Count recoveries, redundant calls and failures on clean tasks.

## Comparison

[LeMa · Table 2](https://arxiv.org/pdf/2310.20689#page=7)

Hold training volume at 5.8 million tokens. Compare correct worked solutions with training that includes mistakes and their corrections.

Best saved checkpoint on GSM8K with greedy decoding. Selecting the best checkpoint may overstate gains. This tests mathematics rather than tool execution.

## Related evidence

[Fission-GRPO · Table 2](https://arxiv.org/pdf/2601.15625#page=8)

Qwen3 8B · Multi-turn tool use on BFCL v4 after ordinary GRPO, generic error feedback or dynamically simulated failures.

This is recovery training with RL. It motivates testing failed tool calls as supervised demonstrations separately.

[Original source](https://learn.renaissancelabs.eu/research/#self-repair)
