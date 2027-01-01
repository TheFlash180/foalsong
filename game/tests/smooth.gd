extends Node
## Is riding smooth? Frames of uneven length, as on a real computer: how much the horse jumps about in the picture, and which frames cost too much.
var m: Node
var bad := 0
func ok(b: bool, t: String) -> void: print(("ok   " if b else "FAIL ") + t); if not b: bad += 1
func _ready() -> void:
	m = Game.main; Game.S.name = "Unicorn"; Game.S.story = 14; m.start(); var L: Life = m.life; var P: Places = Game.world.places; var s: Steed = L.herd.values()[0]; L.tack_up(s); var r := RandomNumberGenerator.new(); r.seed = 5
	for q in [["trot", 0.0, 1.0], ["canter", .4, 1.0], ["gallop", 1.0, 1.0]]:
		s.put(P.at(-60, 150), -PI * .5 - .5); m.pl.sit(s); m.cam.snap(); m.ctl.fake = {"move": Vector2(0, -q[2]), "go": q[1]}
		for i in 200: await get_tree().process_frame
		var dt := get_process_delta_time(); var was_z := 0.0; var was_y := 0.0; var was_p := s.position; var hz := []; var hy := []; var sp := []; var ph := []; var wp: float = s.h.anim.ph; var gaits := {}; var wsp := s.speed
		for i in 420:
			Engine.time_scale = r.randf_range(.55, 1.0) if r.randf() < .8 else r.randf_range(1.4, 2.4); await get_tree().process_frame
			var v: Vector3 = m.cam.cam.global_transform.affine_inverse() * (s.position + Vector3(0, 1.2, 0)); if i > 2: hz.append(absf(v.z - was_z)); hy.append(absf(v.y - was_y)); var d := Vector2(s.position.x - was_p.x, s.position.z - was_p.z).length() / dt; sp.append(absf(d - s.speed)); ph.append(fposmod(s.h.anim.ph - wp, 1.0) / dt / maxf(s.speed, .1))
			dt = get_process_delta_time(); was_z = v.z; was_y = v.y; was_p = s.position; wp = s.h.anim.ph; gaits[s.h.anim.gait] = gaits.get(s.h.anim.gait, 0) + 1
		Engine.time_scale = 1.0
		for a in [hz, hy, sp, ph]: a.sort()
		print("%-7s %.1f m/s  to and fro: middle %.1f mm, worst %.1f mm;  up and down: %.1f, %.1f mm;  speed off by %.3f, %.3f;  stride %.3f..%.3f  gaits %s" % [q[0], s.speed, hz[hz.size() / 2] * 1000, hz[-5] * 1000, hy[hy.size() / 2] * 1000, hy[-5] * 1000, sp[sp.size() / 2], sp[-5], ph[4], ph[-5], str(gaits)])
		ok(hz[-5] < .025, "%s holds still in the picture" % q[0]); ok(hy[-5] < .03, "%s does not bob" % q[0])
	# what single frames cost, out across the country
	var ts := []; var t0 := Time.get_ticks_usec(); m.ctl.fake = {"move": Vector2(0, -1), "go": .8}
	for i in 1500: await get_tree().process_frame; var t := Time.get_ticks_usec(); ts.append([(t - t0) / 1000.0, i, s.position]); t0 = t; if i % 300 == 299: s.put(P.at([-60, 200, -100, -300, 100][i / 300], [150, 200, -300, 200, -400][i / 300]), float(i))
	var c := ts.map(func(x): return x[0]); c.sort(); print("frames: middle %.1f ms, 99 of 100 under %.1f, worst %.1f" % [c[750], c[1485], c[-1]]); ts.sort_custom(func(a, b): return a[0] > b[0]); for i in 8: print("  %.1f ms at frame %d, %s" % ts[i])
	print("RESULT ", "ok" if bad == 0 else "%d failed" % bad); get_tree().quit()
