# Single-token MLX LoRA and temperature scaling for calibrated Swedish agency decisions

Fine-tune a 4-bit Qwen3-1.7B model on 2,731 Swedish agency decision tasks in six minutes on an Apple M5 laptop, then fit a single scalar temperature on a separate calibration split. Frozen holdout accuracy rises from 34.0% to 53.8% (+19.7pp), uncertainty handling jumps +65.7pp to 78.1%, and calibration error (ECE-10) is cut more than in half from 0.184 to 0.080.

[Original source](https://learn.renaissancelabs.eu/recipes/swedish-decision-qwen3-1.7b-mlx/)
