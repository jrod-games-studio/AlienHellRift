#!/bin/bash
# usage: tools/run_smoke.sh <godot-binary> <hero> <weapon_id> <gun|melee> [frames]
GODOT="$1"; shift
"$GODOT" --headless --fixed-fps 60 --path "$(dirname "$0")/.." tools/smoke_test.tscn -- "$@" 2>&1 \
 | sed 's/\x1b\[[0-9;]*m//g' \
 | grep -v -E '^\s*$|leaked|ObjectDB|still in use|RID alloc|cleanup \(|clear \(|_free_rids|resource.cpp' \
 | awk '!seen[$0]++' | head -40
