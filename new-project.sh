#!/bin/bash
# Usage: ./new-project.sh <esp-idf|pico> <target-directory>
set -euo pipefail
platform=${1:?platform: esp-idf or pico}
target=${2:?target directory}
here=$(cd "$(dirname "$0")" && pwd)
[ -d "$here/platforms/$platform" ] || { echo "Unknown platform: $platform" >&2; exit 1; }
[ ! -e "$target" ] || { echo "Already exists: $target" >&2; exit 1; }

# Skills by Andreas Spiess (MIT), pinned to one commit. Change it deliberately.
skills_repo=https://github.com/SensorsIot/Embedded-AI-Harness.git
skills_commit=db6a0933075bb9ff5a99bb8e307a54b6a01af57d
cache="$here/.skills-cache/$skills_commit"
if [ ! -f "$cache/LICENSE" ]; then
  mkdir -p "$cache"
  git -C "$cache" init -q
  git -C "$cache" fetch -q --depth 1 "$skills_repo" "$skills_commit"
  git -C "$cache" checkout -q FETCH_HEAD
fi

mkdir -p "$target/.devcontainer" "$target/.claude/skills" "$target/docs"
. "$here/config.env"
image="$REGISTRY/embedded-$platform:$("$here/images/version.sh" "$platform")"
sed "s#@IMAGE@#$image#" "$here/platforms/$platform/devcontainer.json" > "$target/.devcontainer/devcontainer.json"
cp "$here/platforms/$platform/CLAUDE.md" "$target/"
printf '/build/\n/sdkconfig\n/sdkconfig.old\n/managed_components/\n' > "$target/.gitignore"
printf '# Idea\n\nWhat it does, for whom, which board, what it talks to, what happens on failure.\n' > "$target/docs/idea.md"

if [ "$platform" = esp-idf ]; then
  cp -R "$cache/.claude/skills/." "$target/.claude/skills/"
else
  # The testbench and toolchain skills are ESP32 only.
  for s in grill-me define build; do cp -R "$cache/.claude/skills/$s" "$target/.claude/skills/"; done
fi
cp "$cache/LICENSE" "$target/.claude/skills/LICENSE-Embedded-AI-Harness"

git -C "$target" init -q -b main
git -C "$target" add -A
git -C "$target" commit -q -m "Project skeleton: $platform"
echo "Done: $target"
