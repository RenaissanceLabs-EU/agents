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
