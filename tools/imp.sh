#!/bin/bash
# tell Godot about new files, and show only what is wrong
cd "$(dirname "$0")/.."; timeout 280 godot --headless --path game --import 2>&1 | grep -E '^(SCRIPT ERROR|ERROR|SHADER)|Parse Error|at: ' | grep -v main.tscn | head -${1:-14}
