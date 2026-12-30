# Where the work stands
- **Playable from start to finish:** the story, raising foals, fifteen kinds of class in five levels, tack, shop, map, photo, updates.
- **Tests:** `tools/lint.sh` (compiles), `tools/t.sh story 110` (a robot plays the story), `tools/t.sh classes 100 --kinds=jump,race --levels=0,1 --skill=60` (a robot rides classes; it only canters, so races and timed classes at high levels are beyond it), `tools/shots.sh sheet names` (pictures).
- **GDScript on one line:** after `if x: a; b` everything belongs to the if. `tools/unfold.py`, run by lint, opens the cases it can; lambdas must be split by hand.
- **Never judged here:** speed on a real card, sound, feel.
