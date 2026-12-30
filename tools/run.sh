#!/bin/bash
# tools/run.sh scene seconds [args]: runs a scene of game/tests without a screen, stops at the first script error
cd "$(dirname "$0")/.."; S=$1; T=$2; shift 2; L=$(mktemp /tmp/runXXXX); timeout $T xvfb-run -a -s "-screen 0 1920x1080x24" godot --path game --audio-driver Dummy --windowed --resolution ${RES:-960x540} res://tests/$S.tscn -- "$@" --id=$L > $L 2>&1 &
P=$!; while kill -0 $P 2>/dev/null; do sleep .4; if grep -qE 'SCRIPT ERROR|SHADER ERROR' $L; then sleep 1; pkill -f "id=$L"; break; fi; done
grep -vE '^(Godot|Vulkan|$)|leaked|godot-cpu-note|^ *at: (free|~|cleanup)' $L | head -${LINES_MAX:-30}
