# Use the local harness

Run these commands from a disposable project directory after downloading agents.pyz. Use Python 3.10 or later. No account or API key is needed for local search.

## Search your project alongside the field guide

```bash
python3 agents.pyz search "NCCL hang"
python3 agents.pyz search "checkpoint" --notes ./notes --json
```

Search uses sparse TF-IDF vectors in SQLite. Place short Markdown files in the notes directory. The cache includes vocabulary and weights. Set RL_CACHE to a private writable directory on a shared machine.

## Ask a local model

```bash
python3 agents.pyz ask "What should I check before a restart?" --model MODEL
```

Replace MODEL with a model available in your local Ollama service on port 11434. Use a local model if working with private material. The model expands the search once, then answers using the retrieved sources. Inspect citations before acting. It cannot run commands.

## Audit a dataset or find a benchmark

```bash
python3 agents.pyz tool quality eval train.jsonl --eval-path holdout.jsonl --out receipt.json
python3 agents.pyz tool benchmarks search "math reasoning" --has-runner --limit 5
python3 agents.pyz tool metabench --help
```

Use tool datasets or tool models with --help for the optional Hugging Face indexes. Review download sizes first. Training, inference and full evaluation use your project's environments and compute.

## Prepare a draft and inspect an existing job

```bash
python3 agents.pyz doctor
python3 agents.pyz plan --account PROJECT --nodes 2 --gpus 4 --minutes 30 --out smoke.sbatch -- train.py --config smoke.yaml
python3 agents.pyz status 1234
python3 agents.pyz diagnose slurm-1234.out
```

Substitute your actual allocation, entry point, job number and log. The planner will not overwrite a file. Status requires sacct. Diagnostics examine the final 2 MB without uploading logs.

## Install selected skills

```bash
python3 agents.pyz install .agents/skills cluster-training supercomputers dataset-quality
```

Omit the names to install the full pack. If the destination already contains a selected skill, choose an empty directory and compare versions before replacing any local edits.
