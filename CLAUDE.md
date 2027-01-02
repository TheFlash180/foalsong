# Foalsong: notes for Claude
A free, installable horse game by TheFlash180, for one player in particular: Unicorn, who plays with a controller on a GTX 1080. Read `docs/DESIGN.md`, then `docs/STATE.md`.

- **Everything must cost nothing**, and everything in it must be free to give away (`docs/ASSETS.md`).
- **The bar:** realistic, colourful, smooth, full controller support. Don't copy another game's names, shapes or art.
- **Every screen** works with a controller alone, and with keys and mouse.
- **Saves:** see `scripts/game.gd` (`FRESH`). Never rename or reorder what is in it.
- **Credit** the maker as TheFlash180, never by real name.
- **Check each change:** `tools/lint.sh`, `tools/t.sh story 110`, `tools/t.sh friends 110` (saves too), `tools/t.sh jolt 90` and `tools/t.sh smooth 90` (nothing may jerk while riding), `tools/t.sh reins 115` (the horse goes where the stick points, the camera stays calm), `tools/t.sh monkey 110 --known` and with a few `--seed=N` (a robot that does anything at any moment), `tools/t.sh ends 115` (every class left halfway), `tools/t.sh stuck 110`, `tools/t.sh away 80` (also `--part=b`: ridden at walls and trees, it comes away again), `tools/t.sh view 100` (walls: horse and rider, the camera), `tools/t.sh long 115 --part=a` (also b, c: nothing may pile up), `tools/t.sh classes 100 --kinds=.. --levels=..`, and look at pictures (`tools/shots.sh`). There is no graphics card or speaker on the build machine: speed, sound and feel can't be judged there. Say so.
- **Release:** raise `config/version` in `game/project.godot`, write `packaging/release-notes.md` (newest first), run the "Build" action with release = yes. Never mark a release as a prerelease: the game looks at "latest".
