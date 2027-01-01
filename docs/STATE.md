# Where the work stands
- **Playable from start to finish:** the story, raising foals, fifteen kinds of class in five levels, tack, shop, map, photo, updates.
- **Tests:** `tools/lint.sh` (compiles), `tools/t.sh story 110` (a robot plays the story), `tools/t.sh classes 100 --kinds=jump,race --levels=0,1 --skill=60` (a robot rides classes, one process per kind in parallel: races take a minute), `tools/shots.sh sheet names` (pictures).
- **GDScript on one line:** after `if x: a; b` everything belongs to the if. `tools/unfold.py`, run by lint, opens the cases it can; lambdas must be split by hand.
- **Never judged here:** speed on a real card, sound, feel.
- **Windows check (Build action):** that machine has no graphics card, so Windows draws in software through Direct3D 12: several seconds a picture. The game starts, plays, saves and uninstalls there. It says nothing about speed on a real card, and her GTX 1080 uses Vulkan, which is not tried there. The update test keeps the 3D view off and skips the warm-up, or the version check times out while a picture is drawn. `proof/steps.txt` says how far a run got.
