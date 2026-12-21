# Renaissance Labs Agents

[Get the CLI and skill pack](https://agents.renaissancelabs.eu/#setup). [Download Studio for Mac](https://github.com/RenaissanceLabs-EU/agents/releases/download/v0.2.0/Renaissance-Studio-macOS-arm64.zip).

## Native Mac app · v0.2.0

Download and unzip Renaissance Studio on an Apple silicon Mac running macOS 14 or newer. Move it to Applications and open it. Studio starts in Training demo. The SwiftUI client uses Swift Charts and a bundled local helper. It needs no browser or separate Python installation.

- Select **Berzelius** to use an existing SSH control session with the alias `berzelius`. Sign in via Terminal when prompted. Select **Open local data → Connect Runs archive** to include your local Renaissance Runs checkout. The folder stays on your Mac. Open metrics accepts a JSONL file.
- Install and sign in to the Codex and Antigravity CLIs separately. Select Codex, Antigravity or Both agents. Sending shares your question, relevant guide excerpts and that provider’s recent history. Turns with an attachment are excluded from later prompts. The paperclip includes selected metrics and up to 24 samples per curve. Chat also uses real providers in demo mode.
- Ask “Build a widget that lets me adjust GPU count, hours and hourly rate and shows the total cost.” Choose **Open widget** to try it, revise it in chat or pin it. Generated HTML and JavaScript run in an isolated WebKit frame. Review the source and calculations before relying on them. Keep credentials out of widgets. Sharing numeric run metrics is optional. Revisions send the previous source to the selected provider.
- For a native chart, ask “Create a chart widget for GPU usage with a warning below 70%.” You can also use **Widgets → New**. DeepSeek Harness React plugins require their original host.
- Antigravity widget generation defaults to `gemini-4-neon-low`. Set `RL_WIDGET_GOOGLE_MODEL` in the launch environment to change it.
- **Alert replay** tests incidents offline. Live watches are opt-in per job and can continue after closing the app. Stop them in Alerts. Sampling GPU usage creates an overlapping Slurm step. Cluster overview does not sample GPUs.

Run the offline Swift tests with `bash scripts/test-studio.sh "/path/to/Renaissance Studio.app"`. The checks use a temporary app copy and isolated synthetic memory. They interrupt its helper to exercise automatic restart and simulate an outage in replay.

## CLI and skills

The Linux x86-64 archive contains a CLI. Extract it and run `./renaissance --help`. The portable Python 3.10+ build also supports optional tools such as the DeepSeek SDK. External scripts may require Python and their own dependencies. The screenshot gallery shows the CLI's browser companion.

Serve only the docs directory for a local site preview.

    python3 -m http.server 8817 --bind 127.0.0.1 --directory docs
    python3 docs/agents.pyz --help
    python3 docs/agents.pyz search "NCCL hang"
    python3 docs/agents.pyz install /tmp/my-new-agent-skills cluster-training supercomputers

The Python zipapp contains the same skills.zip served to other hosts. See [the CLI guide](cluster-training/references/harness.md) for dataset checks, local Ollama retrieval, offline benchmark search, installation and Slurm planning. The CLI has no submit or cancel operation. Bundled tools have their own permissions and dependencies. Read their instructions before use.

## Source and release process

GitHub Actions runs tests and packages the checked-in Python app on release branches. With Python 3.13 and PyInstaller 6.22.3 installed, run `bash scripts/build-native.sh` on the target architecture. The Mac build needs Xcode. CI produces a development build. Public Mac releases go through Developer ID signing and Apple notarization separately.

The checked-in site works independently. Rebuilding needs Python 3.10+, Git, a clean pinned RenaissanceLabs-EU/learn checkout and a RenaissanceLabs-EU/skills repository containing the pinned objects. Set LEARN_ROOT and SKILLS_ROOT to override the default siblings learn-research and skills. See sources.json for exact commits.

    python3 build.py
    python3 -m unittest discover -s tests -v

To review changes without replacing a working install, fetch the two upstream main branches and run the following against a fresh directory. It uses local Git objects and prints a manifest diff. It never deploys or changes either source checkout.

    python3 refresh.py /tmp/agents-candidate

Review candidate sources.json, Markdown, code in the skill archive, upstream licenses, URLs and examples. To adopt a revision, copy the approved sources.json into this directory, point LEARN_ROOT at the corresponding clean snapshot, rebuild and test. Publish the contents of docs/ together. The hosted check command only compares or stages a download. SHA-256 checks ensure consistency with the trusted manifest, not independent signatures.

Knowledge includes Learn's research briefs, recipes and public NAISS Hemma archive summaries. A hosting path does not imply model ownership. Catalog entries link to their sources. The standalone search stores normalized sparse TF-IDF vectors in SQLite and reranks by term coverage with a guide preference. Optional private Markdown notes are indexed locally. Query expansion and answers require a local Ollama model. No hosted database, API keys, cluster credentials or training data are required for offline search.

New code uses the included MIT license. Bundled upstream works, metadata and fonts retain their own terms. See benchmark-search/assets/NOTICE.md and references/licenses inside the skill pack. Renaissance Labs branding and Learn content come from the corresponding sites.

## Experiment memory and provider console preview

    python3 docs/agents.pyz chat --project pilot --provider codex,google
    python3 docs/agents.pyz memory --project pilot history

See [Experiment memory](cluster-training/references/memory.md) for recording runs, importing events, comparing measurements and tracing retries. The journal lives outside the checkout and is never read by the static site builder. Back it up separately. It is local and unencrypted. Never store credentials or personal data in a journal. The private project key separates records within an account, not users on a shared account.

The [training console](cluster-training/references/console.md) delegates signed-in work to native CLIs and supports Ollama, compatible API endpoints and the optional DeepSeek Harness SDK. The console module is shared with the local Renaissance training fork of deepseek-ai/deepseek-harness at upstream commit 9e7a0955611d0ce6ad198b8b750cbb90ee1d120b. Native clients are independent of the SDK. Temporary working directories limit project exposure but do not isolate credentials or act as a security boundary. CLI clients can retain their own history. In chat, /consult previews project records for a single question before sharing. The separate ask --project command sends matches directly to the configured Ollama service. Never treat model-generated text as verified evidence.
