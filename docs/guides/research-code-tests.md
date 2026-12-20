# How can I tell if a passing test actually proves a fix?

## Test

Choose 20 public, resolved Python issues. Have a reviewer write boundary tests from each issue description before seeing candidate patches. Keep tests that fail before the human fix and pass afterward. Compare two agents’ archived passing patches in isolated test environments.

## Measure

Report how many accepted patches fail the new tests. Manually check whether each failure contradicts the issue or merely reflects a different valid implementation. Show any ranking change with uncertainty.

## Comparison

[Yu et al. · UTBoost · Table 1](https://arxiv.org/pdf/2506.09289#page=13)

Selected SWE-bench Lite systems before and after extra tests. GPT-4o uses the May 2024 version and GPT-4 uses 1106.

The two SWE-agent variants reverse order. A stronger suite can still miss failures. Check added tests against known valid solutions.

[Original source](https://learn.renaissancelabs.eu/research/#code-tests)
