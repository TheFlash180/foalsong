extends Node
## A robot rides classes: --kinds=jump,cross --levels=0,2 ; says how each went
func _ready() -> void:
	var m: Node = Game.main; Game.S.name = "Robot"; m.start(); var L: Life = m.life; Game.S.coins = 99999; Game.opts["bot"] = "1"; await get_tree().create_timer(.3).timeout; var bad := 0
	var q := Game.add_horse("Robot", Horse.fresh().merged({"tack": Tack.bare()}, true), 1.0); for k in q.skill: q.skill[k] = float(Game.opt("skill", "40"))
	L.bring(q); Game.S.on = 1; L.set_meta("foal", q.id); q.clean = 90.0; q.bond = 60.0
	for k in Game.opt("kinds", ",".join(Contest.KINDS.keys())).split(","): for l in Game.opt("levels", "0").split(","):
		q.fit = 90.0; q.clean = 95.0; L.enter(k, int(l)); var c: Contest = m.contest; var t := 0.0; var f0 := Time.get_ticks_msec()
		while m.menu.page != "result" and t < 420.0: await get_tree().process_frame; t += get_process_delta_time(); if Game.has("trace") and fmod(t, 2.0) < get_process_delta_time(): print("   %.0f step %d/%d %s at %.0f %.0f v %.1f %s" % [t, c.i, c.steps.size(), c.steps[mini(c.i, c.steps.size() - 1)].t, c.s.position.x, c.s.position.z, c.s.speed, c.watch])
		if m.menu.page != "result": bad += 1; print("FAIL %s %s: stuck at step %d of %d, %s, at %.0f %.0f" % [k, l, c.i, c.steps.size(), c.steps[mini(c.i, c.steps.size() - 1)].t, c.s.position.x, c.s.position.z]); c.leave(true); m.menu.close()
		else: print("%-10s %s  medal %d  time %.1f (%.1f)  %s  refused %d   breath %d  [%d ms]" % [k, l, c.medal, c.time, c.limit, c.lines, c.refused, c.s.breath, Time.get_ticks_msec() - f0]); m.menu._leave_class()
		await get_tree().create_timer(.3).timeout
	print("RESULT ", "ok" if bad == 0 else "%d stuck" % bad); get_tree().quit()
