#!/bin/bash
# tools/stage.sh sheet '[{"cam":[4,1.6,0]}]' [columns] [width]   pictures of horses and riders on a plain stage (game/tests/stage.gd) -> shots/sheet.jpg
cd "$(dirname "$0")/.."; mkdir -p shots; D=$(mktemp -d /tmp/stXXXX)
timeout ${T:-110} xvfb-run -a -s "-screen 0 1920x1080x24" godot --path game --audio-driver Dummy --resolution ${RES:-960x640} --windowed res://tests/stage.tscn -- --out=$D "--stage=$2" ${ARGS} > $D/log 2>&1 &
P=$!; while kill -0 $P 2>/dev/null; do sleep .5; if grep -q 'SCRIPT ERROR' $D/log; then sleep 1; pkill -P $P; kill $P 2>/dev/null; pkill -f "out=$D"; break; fi; done
grep -vE '^(Godot|Vulkan|$)|leaked|at: |godot-cpu-note' $D/log | head -${LINES_MAX:-14}
python3 - $D $1 ${3:-3} ${4:-640} <<'P'
import sys,glob
from PIL import Image
D,S,w,W=sys.argv[1:];w=int(w);W=int(W);im=[Image.open(f).convert('RGB') for f in sorted(glob.glob(D+'/*.png'))]
if not im: sys.exit('no pictures')
w=min(w,len(im));h=int(W*im[0].height/im[0].width);a=Image.new('RGB',(W*w,h*((len(im)+w-1)//w)))
for i,p in enumerate(im): a.paste(p.resize((W,h),Image.LANCZOS),(i%w*W,i//w*h))
a.save(f'shots/{S}.jpg',quality=88)
P
