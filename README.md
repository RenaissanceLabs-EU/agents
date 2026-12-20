# Renaissance Labs Agents

Static preview for agents.renaissancelabs.eu. Serve only the docs directory.

    python3 -m http.server 8817 --bind 127.0.0.1 --directory docs
    python3 docs/agents.pyz --help
    python3 docs/agents.pyz search "NCCL hang"
    python3 docs/agents.pyz install /tmp/my-new-agent-skills cluster-training supercomputers

The Python zipapp contains the same skills.zip served to other hosts. See [the CLI guide](cluster-training/references/harness.md) for dataset checks, local Ollama retrieval, offline benchmark search, installation and Slurm planning. The CLI has no submit or cancel operation. Bundled tools have their own permissions and dependencies. Read their instructions before use.

## Source and release process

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
