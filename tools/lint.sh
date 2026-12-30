#!/bin/bash
# tools/lint.sh [names]: reads scripts (all by default) and shows what doesn't parse. Opens up folded blocks and loosens types Godot can't work out by itself
cd "$(dirname "$0")/../game"; python3 ../tools/unfold.py scripts/*.gd tests/*.gd; if [ $# = 0 ]; then set -- $(cd scripts; ls *.gd | sed 's/.gd$//'); fi
for q in scripts/*.gd; do c=$(sed -n 's/^class_name \([A-Za-z0-9_]*\).*/\1/p' $q | head -1); if [ -n "$c" ] && ! grep -q "\"$c\"" .godot/global_script_class_cache.cfg 2>/dev/null; then ../tools/imp.sh 0 >/dev/null; break; fi; done
read_() { printf '%s\n' "$@" | xargs -P4 -I{} sh -c 'timeout 40 godot --headless --check-only --script res://scripts/{}.gd 2>&1 | grep -A1 -E "Parse Error|SHADER ERROR" | grep -v "^--" | paste - - | sed "s/SCRIPT ERROR: //; s/  *at: GDScript::reload//"' | sort -u; }
for t in 1 2 3 4 5 6; do R=$(read_ "$@"); F=$(echo "$R" | grep 'Cannot infer the type of' | grep "value doesn't have a set type"); [ -z "$F" ] && break
  echo "$F" | python3 -c '
import sys,re
for l in sys.stdin:
    m=re.search(r"type of \"(\w+)\" variable.*res://(scripts/\w+\.gd):(\d+)",l)
    if not m: continue
    v,f,n=m[1],m[2],int(m[3]); L=open(f).read().split("\n"); L[n-1]=re.sub(r"\bvar "+v+r" :=","var "+v+" =",L[n-1]); open(f,"w").write("\n".join(L))'; done
echo "$R" | grep -vE 'Identifier "(Game|Sound|Updates)" not declared|Could not (resolve class|parse global class)|^$' | head -${LINES_MAX:-30}
