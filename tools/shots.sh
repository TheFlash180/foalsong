#!/bin/bash
# tools/shots.sh sheet name,name… [columns] [width] [args]   pictures of the game being played (game/tests/shots.gd) -> shots/sheet.jpg
cd "$(dirname "$0")/.."; mkdir -p shots; D=$(mktemp -d /tmp/shXXXX); S=$1; N=$2; C=${3:-3}; W=${4:-640}; shift 4 2>/dev/null || shift $#
timeout ${T:-115} xvfb-run -a -s "-screen 0 1920x1080x24" godot --path game --audio-driver Dummy --resolution ${RES:-960x540} --windowed --fixed-fps ${FPS:-20} -- --test=shots --out=$D --shots=$N "$@" > $D/log 2>&1 &
P=$!; while kill -0 $P 2>/dev/null; do sleep .5; if grep -qE '^SCRIPT ERROR|SHADER ERROR' $D/log; then sleep 1; pkill -f "out=$D"; break; fi; done
grep -vE '^(Godot|Vulkan|$)|leaked|at: |godot-cpu-note|world ms|^trees' $D/log | head -${LINES_MAX:-20}
python3 - $D $S $C $W $N <<'P'
import sys,os
from PIL import Image
D,S,w,W,N=sys.argv[1:];w=int(w);W=int(W);im=[Image.open(f'{D}/{n}.png').convert('RGB') for n in N.split(',') if os.path.exists(f'{D}/{n}.png')]
if not im: sys.exit('no pictures')
w=min(w,len(im));h=int(W*im[0].height/im[0].width);a=Image.new('RGB',(W*w,h*((len(im)+w-1)//w)))
for i,p in enumerate(im): a.paste(p.resize((W,h),Image.LANCZOS),(i%w*W,i//w*h))
a.save(f'shots/{S}.jpg',quality=88)
P
