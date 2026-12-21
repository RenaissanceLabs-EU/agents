#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
case "$(uname -s)-$(uname -m)" in
  Darwin-arm64) target=macos-arm64 ;;
  Linux-x86_64) target=linux-x86_64 ;;
  *) echo "Unsupported build host" >&2; exit 1 ;;
esac
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
python -m PyInstaller --onefile --name renaissance --log-level WARN \
  --distpath "$work" --specpath "$work" --workpath "$work/build" \
  --add-data "$PWD/docs/agents.pyz:." "$PWD/cluster-training/scripts/rl.py"
RL_MEMORY_DIR="$work/memory" python scripts/smoke.py "$work/renaissance"
mkdir -p dist
COPYFILE_DISABLE=1 tar -czf "dist/renaissance-$target.tar.gz" README.md LICENSE -C "$work" renaissance
if [[ "$target" == macos-arm64 ]]; then
  python -m PyInstaller --onedir --name renaissance --log-level WARN \
    --distpath "$work/mac" --specpath "$work/mac" --workpath "$work/dirbuild" \
    --add-data "$PWD/docs/agents.pyz:." "$PWD/cluster-training/scripts/rl.py"
  bash scripts/mac.sh "$work/mac/renaissance"
fi
