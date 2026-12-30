#!/bin/bash
# tools/lint.sh [names]: reads scripts (all by default) and shows what doesn't parse
cd "$(dirname "$0")/../game"; if [ $# = 0 ]; then set -- $(cd scripts; ls *.gd | sed 's/.gd$//'); fi
printf '%s\n' "$@" | xargs -P4 -I{} sh -c 'timeout 40 godot --headless --check-only --script res://scripts/{}.gd 2>&1 | grep -A1 -E "Parse Error|SHADER ERROR" | grep -v "^--" | paste - - | sed "s/SCRIPT ERROR: //; s/  *at: GDScript::reload//"' | sort -u | grep -vE 'Could not resolve class|Cannot infer the type.*because the value doesn.t have a set type.*tests' | head -30
