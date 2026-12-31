#!/bin/bash
# tools/t.sh test seconds [args]: one robot test without a screen, stops at the first script error
cd "$(dirname "$0")/.."; S=$1; T=$2; shift 2; L=$(mktemp /tmp/tXXXX); timeout $T godot --headless --path game --fixed-fps 60 --audio-driver Dummy -- --test=$S "$@" --id=$L > $L 2>&1 &
P=$!; while kill -0 $P 2>/dev/null; do sleep .4; if grep -qE '^SCRIPT ERROR' $L; then sleep 1; pkill -f "id=$L"; break; fi; done
grep -vE '^(Godot|Vulkan|$)|leaked|still in use|^ *at: (free|~|cleanup|clear)' $L | head -${LINES_MAX:-400}
