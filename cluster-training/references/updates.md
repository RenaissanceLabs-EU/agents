# Refresh the field guides

The site publishes manifest.json with SHA-256 digests, upstream commits and stable paths for every reference. From the standalone harness use `python3 agents.pyz check` to compare with the current site. For a self-hosted preview pass --site followed by its base URL.

Run `python3 agents.pyz check --download candidate.zip` to stage a pack with the digest from the site manifest, inspect its changed files and install in a fresh directory. Keep local notes separately. Restart the host after switching skill directories. Knowledge indexes are keyed by content. Never silently replace installed code or custom skills.

Before a run, confirm cluster policies with the operator and dataset terms with their publisher. This snapshot is a reference, not a live allocation or leaderboard.
