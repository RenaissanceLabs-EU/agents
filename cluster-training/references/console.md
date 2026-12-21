# A training console for multiple providers

Run the harness with Python 3.10 or later. Each selected provider receives your question and excerpts from the public field guide. A second provider uses its own conversation history. Each service counts its own usage.

```bash
python3 agents.pyz chat --project pilot --provider codex,google
```

Sign in with [Codex](https://developers.openai.com/codex/auth/) and [Antigravity CLI](https://antigravity.google/docs/cli/headless/) using their own login commands. The harness delegates to codex exec and agy in temporary working directories. It does not import subscription credentials or change your billing plan. The native clients retain their own permissions, account policies and retention settings.

## Try a session

```text
/budget 2 4 30
/runs
/search checkpoint health
/plan --account PROJECT --nodes 2 --gpus 4 --minutes 30 --out pilot.sh -- train.py
/diagnose slurm-1234.out
/use codex,google
What would you test before increasing the batch size?
/use codex
/clear
/quit
```

Local commands run on your machine. Generated text is never executed by the console. Use /help for commands and Tab for completion on supported terminals. Use /consult only to share a reviewed selection of experiment memory for a single question. Any private information you type as a normal message goes directly to your selected providers.

## Other providers

- /use ollama:MODEL for a local Ollama model.
- /use api:MODEL for an OpenAI-compatible Chat Completions endpoint. Set RL_API_BASE including the API version path and RL_API_KEY in your environment. Use HTTPS or loopback.
- /use dsh:deepseek-v4-flash for the optional [DeepSeek Harness](https://github.com/deepseek-ai/deepseek-harness) SDK runtime. Install deepseek-harness-sdk==0.3.0rc2 in the Python environment running the app and set DEEPSEEK_API_KEY. The training extension uses the sdk-minimal profile.

You can pass one question after the options for noninteractive use. Review answers and check original evidence before acting. A failed provider reports an error independently, without fallback to a different account.

## Graphical workspace

Run `python3 agents.pyz studio --demo` for a local browser workspace. Open the printed loopback address in a browser pane alongside your editor or agent. The demo replays synthetic data. Chat uses your installed providers and may count toward their quotas. Choose a provider in the composer. Pass `--provider api:MODEL` to add a configured endpoint.

Use `python3 agents.pyz studio --metrics train.jsonl` to follow a local or mirrored log. Append a JSON object and newline per measurement. Use ascending steps within each run. GPU percentages come from your logger. The panel retains the most recent 480 values per series. Status and device readings reflect the last reported values, including when a writer stops.

```json
{"run":"pilot","status":"running","step":10,"loss":2.51,"val_loss":2.65,"tokens_per_sec":18200,"gpu":[93,95,88,91]}
```

Alternatively use `studio --project pilot` for journal metrics. Studio saves sent messages and answers locally in a private, unencrypted SQLite database under the memory directory. Scope follows the project and source. Raw snapshot attachments are omitted, but replies may quote them. Run snapshot previews one message’s attachment. Sending shares the displayed metrics with the selected providers for that turn. Stop the local server with Ctrl-C.

## Berzelius

Run `python3 agents.pyz studio --berzelius --account berzelius-YYYY-NNN` with the correct project account. The optional `--archive /path/to/runs` adds historical curves from your local Runs checkout. Set up the berzelius SSH alias and multiplexing first. Sign in via Terminal starts `ssh -fN berzelius` on macOS or Linux. MFA stays in SSH.

The cluster panel reads projinfo, squeue and sacct every 45 seconds. Remaining hours subtract rolling usage from the allocation. Estimates can change. Teammate data is limited to visible queue metadata. Studio reads numeric step lines from recent owned experiment logs, including GRPO reward, KL, cross-entropy and validation NLL. Sample GPU launches one overlapping nvidia-smi step on a single node of an existing allocation. The sample timestamp marks a point reading. No new allocation is requested.

## Monitoring

Run `python3 agents.pyz studio --replay` to test without SSH. Choose **Jump to alerts** and **Show recovery**, or play through the observations. The compressed clock advances three minutes per tick. The baseline intentionally includes an isolated loss spike and a short utilization dip.

In Berzelius mode, open an individual running job and select **Monitor job**. Monitoring is off by default. Choose automatic GPU sampling before starting if desired. Each sample uses an overlapping nvidia-smi step inside the existing allocation on one node at most once every three minutes. The Monitor view offers optional macOS notifications. Delivery depends on local system settings. Studio starts a detached worker for the selected watches. Closing a tab or terminating the Studio server leaves it running. Watches, notification preferences, recent diagnostics and incident history persist in a private, unencrypted SQLite database under the memory directory. Use the same account and project when reopening Studio. Stop watches individually to end monitoring. The worker exits when no watches or reviews remain. Keep the Mac awake and logged in. After a reboot, open Studio again to resume saved watches.

Checks use measured training loss and reported steps in supported log lines. GRPO reward is separate. Jobs without recognized step lines cannot be assessed for lack of progress. The monitor flags two high losses against a rolling median, three low GPU readings, missing progress after a cadence-based grace period, job failures, and lost telemetry. Check the evidence before intervening. The default checks run without model calls. Monitoring never cancels or restarts training. Discuss this run lets you separately review and send a snapshot to the chosen providers.


## Alert investigation and outages

The local investigation compares recent observations and suggests the next check. To prioritize a diagnostic with a model, pass `--investigator ollama:MODEL` or a configured provider to Studio and enable Automatic review in Monitor. Each eligible incident sends its type and a short numeric window to that provider once. The agent chooses from read-only diagnostic checks. Unsupported answers or failed calls leave the deterministic investigation in place. The preference persists until disabled. No model is used for SSH recovery.

A lost connection freezes job checks. Network and scheduler failures retry at increasing intervals up to five minutes. A missing SSH session prompts you to sign in through Terminal. The worker checks for an existing session without prompting for credentials. On recovery it resets the idle clock while keeping learned reporting intervals. Expired SSH, Network loss and Slurm outage are simulated locally in replay mode.

The cluster panel queries anonymous Hopper node allocation and visible job timestamps approximately every three minutes. Pending waits measure time since submission so far. Running waits describe only jobs still active, from submission until start. These are sample summaries, not predictions. A missing timestamp excludes that job from the averages. Allocated GPUs may be idle, and idle devices may be reserved.

## Two read-only views

- `python3 agents.pyz studio --cluster-only` opens an aggregate Berzelius Hopper overview over an existing SSH session. It requests anonymous node allocation, queue reasons and timestamps. It never restores individual watches or queries running jobs for measurements.
- `python3 agents.pyz studio --showcase` opens a guided tour with synthetic runs and scripted conversations. It reads no journal, restores no saved conversations and calls neither SSH nor a model. Choose Checkpoint, Loss spike, GPU use, Cluster or Monitor. To generate the gallery from the checkout, launch this mode with `--port 8853`, then run `node capture-showcase.cjs` with Playwright and Chrome installed.

The 24-hour sample includes Slurm accounting records with valid start and submission times. Wait includes holds and dependencies. Array tasks count separately. The 90th percentile uses nearest rank. Unavailable includes capacity on drained, down or otherwise restricted nodes. Cluster-wide allocation is distinct from measured GPU utilization.
