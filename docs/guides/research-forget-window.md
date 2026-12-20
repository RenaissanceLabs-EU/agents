# How often must training revisit a fact to retain it?

## Test

Insert fictional associations at controlled points in a fixed stream. Vary their spacing while matching exposure count and test at regular checkpoints.

## Measure

Plot recall against tokens since last exposure and compare paraphrases with verbatim prompts.

## Comparison

[Learn · Spaced recall experiment](https://learn.renaissancelabs.eu/data/research_controls.py)

Teach a byte-level GRU eight fictional station codes in eight supervised updates. Vary their spacing while keeping the final exposure and background text fixed. Check recall after more transcript training.

Five seeds with eight codes each. Exact next-byte accuracy is coarse. Inspect target loss for smaller changes. The station codes are synthetic and the training measurements are real.

## Related evidence

[Continual Memorization of Factoids · Table 1](https://arxiv.org/pdf/2411.07175#page=5)

Each first-stage dataset was learned to 100% accuracy. Measure retained accuracy after a second stage on another dataset.

The second dataset changed retention. This does not measure a safe interval between revisits.

[Original source](https://learn.renaissancelabs.eu/research/#forget-window)
