extends Node
## Ridden straight at whatever stands there, then the stick the other way: the horse must come away from every fence, wall and tree, on foot too.
var m: Node
var bad := 0
func hold(v: Vector2, go: float, secs: float) -> void:
	var t := 0.0
	while t < secs: m.ctl.fake = {"move": v.rotated(m.cam.yaw), "go": go}; await get_tree().process_frame; t += get_process_delta_time()
func _ready() -> void:
	m = Game.main; Game.S.name = "Unicorn"; Game.S.story = 14; m.start(); var L: Life = m.life; var P: Places = Game.world.places; var s: Steed = L.herd.values()[0]; L.tack_up(s); m.ctl.pad = true; var n := 0; var hits := 0
	var half := 1 if "--part=b" in OS.get_cmdline_user_args() else 0; var at_ := -1
	for c in [[4, 20], [-14, -30], [22, -10], [-60, -28], [420, -82], [14, -10], [30, -10], [250, -170], [330, -160], [-380, 330], [-250, 400], [-90, 120], [300, -120], [-240, 30]]:
		at_ += 1; if at_ % 2 != half: continue
		for a in 6:
			var v := Vector2.from_angle(a * TAU / 6.0 + .3); var q := P.at(c[0], c[1])
			if not Game.world.solids.vacant(q.x, q.z, 1.2): continue
			var foot: bool = a % 3 == 2
			if foot: m.pl.stand(); m.pl.put(q, 0.0); s.put(q + Vector3(0, 0, 300), 0.0)
			else: s.put(q, atan2(-v.x, -v.y)); m.pl.sit(s); s.breath = 100.0
			m.cam.snap(); await hold(v, .7, 4.0 if not foot else 3.0); n += 1; var p: Vector3 = m.pl.at(); var held: bool = absf(m.pl.pace()) < 1.0; hits += 1 if held else 0
			var w0 := Vector2(c[0] - p.x, c[1] - p.z); var back := w0.normalized() if w0.length() > 4.5 else -v
			await hold(back, .3, 3.5); var gone: float = (m.pl.at() - p).length(); var good: bool = gone > minf(4.0, w0.length() * .8 if w0.length() > 4.5 else 4.0) or c[1] == -10 and (w0.length() <= 4.5 or absf(p.z + 10.0) > 1.6)      # in the barn: not when it walked into a stall
			if not good: bad += 1; print("FAIL %s from %d %d toward %.1f: stood at %.1f %.1f, came only %.1f m away, %.1f m/s, off %.0f" % ["walker" if foot else "horse", c[0], c[1], v.angle(), p.x, p.z, gone, m.pl.pace(), rad_to_deg(absf(wrapf(atan2(-back.x, -back.y) - m.pl.heading(), -PI, PI)))])
	print("ok   %d rides, %d of them against something" % [n, hits]); print("RESULT ", "ok" if bad == 0 else "%d failed" % bad); get_tree().quit()
