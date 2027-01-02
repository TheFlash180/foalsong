extends Node
## The horse goes the way the stick points, as seen in the picture: every direction, from a halt, a trot and a gallop, and the camera does not run round after it.
var m: Node
var bad := 0
func ok(b: bool, t: String) -> void: print(("ok   " if b else "FAIL ") + t); if not b: bad += 1
func off(s: Steed, v: Vector2) -> float: var d := v.rotated(-m.cam.yaw); return absf(wrapf(atan2(-d.x, -d.y) - s.yaw, -PI, PI))
func _ready() -> void:
	m = Game.main; Game.S.name = "Unicorn"; Game.S.story = 14; m.start(); var L: Life = m.life; var P: Places = Game.world.places; var s: Steed = L.herd.values()[0]; L.tack_up(s); m.ctl.pad = true
	for steer in [1.0, 2.0, .5]:
		Game.set_.steer = steer
		for g in [["halt", 0.0, 0.0], ["trot", 1.0, 0.0], ["canter", 1.0, .5], ["gallop", 1.0, 1.0]]:
			for a in [45, 90, 135, 180, -90, -135] if steer == 1.0 else [135, -170]:
				s.put(P.at(-60, 150), -PI * .5 - .5); m.pl.sit(s); s.breath = 100.0; s.flat_ = 0.0; m.cam.snap(); m.cam.idle = 9.0; m.ctl.fake = {"move": Vector2(0, -g[1]), "go": g[2]}
				for i in (30 if g[1] == 0.0 else 260): await get_tree().process_frame
				var v := Vector2(0, -1).rotated(deg_to_rad(a)); var y0: float = m.cam.yaw; m.ctl.fake = {"move": v, "go": g[2]}; var t := 0.0; var there := -1.0; var cam_ := 0.0; var wrong := 0.0; var o0 := off(s, v)
				while t < 5.0:
					await get_tree().process_frame; t += get_process_delta_time(); var o := off(s, v); wrong = maxf(wrong, o - o0); if o < .2 and there < 0.0: there = t
					if t < 2.0: cam_ = absf(wrapf(m.cam.yaw - y0, -PI, PI))
				ok(there > 0.0 and there < [.4, .7, 1.3, 2.1][["halt", "trot", "canter", "gallop"].find(g[0])] + absf(a) / 180.0 * 1.3 * (1.0 if steer >= 1.0 else 2.6) and off(s, v) < .2 and cam_ < 1.0 and wrong < .25, "turn %.1f  %-6s %4d degrees: there in %.1f s, then %.0f degrees off, the camera went %.0f, %.1f m/s" % [steer, g[0], a, there, rad_to_deg(off(s, v)), rad_to_deg(cam_), s.speed])
	Game.set_.steer = 1.0; print("RESULT ", "ok" if bad == 0 else "%d failed" % bad); get_tree().quit()
