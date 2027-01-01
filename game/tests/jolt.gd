extends Node
## Does the body of the horse or the rider jerk? At a steady 60 pictures a second: the largest sudden change of speed of each part, in millimetres a picture.
var m: Node
var bad := 0
var go_ := 0.0
func _ready() -> void:
	process_priority = 500; m = Game.main; Game.S.name = "Unicorn"; Game.S.story = 14; m.start(); var s: Steed = m.life.herd.values()[0]; m.life.tack_up(s); var P: Places = Game.world.places
	for q in [["walk", 0.0, .45], ["trot", 0.0, 1.0], ["canter", .45, 1.0], ["gallop", 1.0, 1.0]]:
		s.put(P.at(-60, 150), -PI * .5 - .5); m.pl.sit(s); m.cam.snap(); m.ctl.fake = {"move": Vector2(0, -q[2]), "go": q[1]}
		for i in 240: await get_tree().process_frame
		var a := s.h.anim; var I := HorseMesh.idx; var was := {}; var v0 := {}; var top := {}; var at_ := {}
		for i in 400:
			await get_tree().process_frame
			var inv: Transform3D = s.global_transform.affine_inverse(); var r: Person = s.h.rider; var now := {"body": a.gp[I.body], "chest": a.gp[I.chest], "pelvis": a.gp[I.pelvis], "head": a.gp[I.head], "knee": a.gp[I.cannonFL], "hock": a.gp[I.cannonHL], "hoof F": a.gp[I.hoofFL], "hoof H": a.gp[I.hoofHL], "stifle": a.gp[I.tibL], "elbow": a.gp[I.foreL], "rider hips": r.transform * r.anim.at("pelvis").origin, "rider head": r.transform * r.anim.at("head").origin, "camera": inv * m.cam.cam.global_position}
			for k in now:
				if was.has(k):
					var v: Vector3 = (now[k] - was[k]) * 1000.0
					if v0.has(k): top.get_or_add(k, []).append((v - v0[k]).length())
					v0[k] = v
				was[k] = now[k]
			if OS.has_environment('DBG') and i < 40: print('  ph %.2f' % a.ph, ['hoof H', 'hock', 'stifle', 'hoof F', 'knee'].map(func(k): return '%.0f,%.0f' % [now[k].y * 1000, now[k].z * 1000]))
		var t := "%-7s %.1f m/s " % [q[0], s.speed]
		for k in top: var l: Array = top[k]; l.sort(); t += " %s %.1f/%.1f" % [k, l[l.size() / 2], l[-3]]
		print(t)
		for k in ["body", "head", "rider hips", "rider head"]:
			if top[k][-1] > 22.0: bad += 1; print("FAIL %s: %s jerks %.0f mm" % [q[0], k, top[k][-1]])
	# off and on, over a fence, turning: nothing may snap
	for q in [["off and on", 8.0], ["over jumps", 9.0], ["winding", 8.0]]:
		s.put(P.at(-60, 150), -PI * .5 - .5); var a := s.h.anim; var I := HorseMesh.idx; var was := Vector3.ZERO; var v0 := Vector3.ZERO; var tip := 0.0; var tv := 0.0; var worst := [0.0, 0.0, 0.0]; var when := [0.0, 0.0, 0.0]; var cy := 0.0; var cv := 0.0
		for i in int(q[1] * 60):
			var k := i / 60.0
			match q[0]:
				"off and on": m.ctl.fake = {"move": Vector2(0, -1) if fmod(k, 4.0) < 2.6 else Vector2.ZERO, "go": 1.0 if fmod(k, 4.0) < 2.0 else 0.0}
				"over jumps": m.ctl.fake = {"move": Vector2(0, -1), "go": .5}; if i > 120 and i % 110 == 0: s.leap()
				"winding": m.ctl.fake = {"move": Vector2(sin(k * 2.0), -1).normalized(), "go": .7}
			await get_tree().process_frame
			var now: Vector3 = a.gp[I.chest]; var v := now - was; var b: float = a.body_p; var y: float = m.cam.cam.global_position.y - s.position.y; var l := [(v - v0).length() * 1000.0, rad_to_deg(absf(b - tip - tv)), absf(y - cy - cv) * 1000.0]
			if i > 3:
				for e in 3: if l[e] > worst[e]: worst[e] = l[e]; when[e] = k
			cv = y - cy; cy = y; tv = b - tip; tip = b; was = now; v0 = v
		print("%-10s body %.0f mm (%.2f s), tips %.1f degrees (%.2f s), camera %.0f mm (%.2f s)" % [q[0], worst[0], when[0], worst[1], when[1], worst[2], when[2]])
		if worst[0] > 30.0 or worst[1] > 4.0: bad += 1; print("FAIL it snaps")
	print("RESULT ", "ok" if bad == 0 else "%d failed" % bad); get_tree().quit()
