# Can text rewards improve visual reasoning without teaching shortcuts?

## Test

Compare joint and text-only rewards on generated charts. At test time swap the data while keeping titles and formatting fixed.

## Measure

Measure how often answers track changed values and whether text-only arithmetic improves.

## Comparison

[KAWHI · Table 2](https://arxiv.org/pdf/2603.27375#page=7)

Qwen2.5-VL 7B Instruct · Compare the starting model, GRPO and GRPO with an additional visual signal.

Chart scores rose, but the benchmark alone cannot rule out shortcut learning. Repeat with swapped labels and values.

[Original source](https://learn.renaissancelabs.eu/research/#visual-reward)
