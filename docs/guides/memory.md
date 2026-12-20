# What did we learn last time?

Record a run once, then append observations, failures and decisions with a source for each. The harness retrieves related runs when you supply the same project. It never trains model weights or submits a job.

## Try a fictional failure and retry

These commands create a local example. Replace the project, identifiers and evidence with your own when working on real runs.

```bash
python3 agents.pyz memory --project demo add trial1 run "Swedish SFT on H200" --config '{"microbatch":4,"accumulation":2}' --source example
python3 agents.pyz memory --project demo add trial1 failure "CUDA OOM during backward" --source example
python3 agents.pyz memory --project demo add trial1 decision "Halve microbatch and double accumulation to hold effective batch fixed" --source example
python3 agents.pyz memory --project demo add trial2 run "Retry Swedish SFT on H200" --parent trial1 --config '{"microbatch":2,"accumulation":4}' --source example
python3 agents.pyz memory --project demo add trial2 result "Passed 100 steps" --metrics '{"peak_gib":58}' --source example
```

## Bring that history into the next job

```bash
python3 agents.pyz search --project demo "GPU out of memory"
python3 agents.pyz plan --project demo --context "Swedish SFT H200" --account PROJECT --out retry.sbatch -- train.py
python3 agents.pyz memory --project demo history trial1
python3 agents.pyz memory --project demo compare trial1 trial2
```

Add --project demo to diagnose or ask for related records. Add --log slurm.out to a failure entry to save recognized signal categories only. Compare reports the latest measurement per run and differences for shared numeric metrics. An absent baseline stays missing.

## Import and privacy

Use memory --project NAME import events.json for an array of objects with run, kind, note and source. Optional fields include config, parent and metrics. Place parent runs first. Import validates the whole batch and skips duplicate observations.

The private SQLite files live under ~/.local/share/renaissance-agents/memory by default. Set RL_MEMORY_DIR to a private 0700 directory for a different location. Keep it outside repositories and public services. Project names separate history within one account. Files are unencrypted. Keep credentials, private samples and personal data out of notes and source references.

Search, plan and diagnose work offline. Asking a model with --project sends matching history to the configured Ollama service on localhost. Use an approved local model. Omit --project for a session without experiment memory.
