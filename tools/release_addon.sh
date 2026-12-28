#!/usr/bin/env bash
# Copies the committed addon (HEAD of Amisia/ and the modules' folders: the core and its modules,
# F-202, F-228) into the release folder that Syncthing sends to the PC, one subfolder each
# (_release/Amisia/Amisia, _release/Amisia/Amisia_Gear, ...); a folder of an earlier release goes. Work in progress
# stays on the N100; only a finished version reaches the game.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
REL="${AMISIA_RELEASE:-$HOME/addons/_release/Amisia}"
FOLDERS=(Amisia Amisia_Gear Amisia_Dungeons Amisia_Talents Amisia_Quests Amisia_Characters Amisia_Professions Amisia_Auras)
cd "$ROOT"
if ! git diff --quiet HEAD -- "${FOLDERS[@]}"; then
    echo "${FOLDERS[*]}: uncommitted changes; commit them first" >&2
    exit 1
fi
mkdir -p "$REL"
# everything but the Syncthing marker and ignore file goes, then HEAD comes back
find "$REL" -mindepth 1 -maxdepth 1 ! -name .stfolder ! -name .stignore -exec rm -rf {} +
git archive HEAD "${FOLDERS[@]}" | tar -x -C "$REL"
# the commit the PC now holds: the daily copy of green data (tools/auto_data.py step E, F-344) never puts other code over it
git rev-parse HEAD > "$REL/.amisia-commit"
echo "released $(grep -m1 '^## Version' Amisia/Amisia.toc | cut -d' ' -f3) ($(git rev-parse --short HEAD)) to $REL (${FOLDERS[*]})"
