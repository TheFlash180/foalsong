extends Node
## what one frame of horse and rider costs the processor, part by part (microseconds). Also a fingerprint of the pose, to prove a speed-up changed nothing
func _ready() -> void:
	seed(1); var m: Node = Game.main; Game.S.name = "Robot"; m.start(); Game.opts["bot"] = "1"; await get_tree().create_timer(.3).timeout
	var q := Game.add_horse("Robot", Horse.fresh().merged({"tack": Tack.bare()}, true), 1.0); m.life.bring(q); Game.S.on = 1; m.life.set_meta("foal", q.id); m.life.enter("race", 4); var c: Contest = m.contest
	await get_tree().create_timer(12.0).timeout
	var s: Steed = c.rivals[0].s; var h := s.h; var n := 300; var dt := 1.0 / 60.0; var sum := {}
	h.anim.fine = true; h.rider.anim.fine = true
	for part: Array in [["move", func(): s._move(dt, Vector2(0, -1), .8, 0.0)], ["horse anim", func(): h.anim.update(dt)], ["rider anim", func(): h.rider.anim.update(dt)], ["tack", func(): h.tack.update(dt, Vector2.ZERO)], ["rival think", func(): c._rival(c.rivals[1], dt)], ["pose, all", func(): s.pose(dt)], ["solids", func(): Game.world.solids.push(s.position, .36, 1.7)], ["level", func(): Game.world.level(s.position.x, s.position.z)]]:
		var t := Time.get_ticks_usec(); for i in n: part[1].call()
		sum[part[0]] = (Time.get_ticks_usec() - t) / float(n)
	for k in sum: print("COST %-12s %7.0f us" % [k, sum[k]])
	var a := h.rider.anim; a._t = 1.0; a._bl = 3.0; a.seated = 1.0; a.fold = .3; a.rise = .2; a.sway = 0.0; a.lunge = 0.0; a.cheer = .6; a.pat = .3; a.tip = .05; a.roll = .02; a.look_at_yaw = .4; a.seat = Vector3(0, 1.5, 0); a.stir_l = Vector3(-.3, .9, -.1); a.stir_r = Vector3(.3, .9, -.1); a.rein_l = Vector3(-.08, 1.7, -.4); a.rein_r = Vector3(.08, 1.7, -.4); a.update(0.0); var fp := 0.0
	for i in a.X.size(): fp += (a.X[i].x * 3.1 + a.X[i].y * 7.7 + a.X[i].z * 11.3) * (i + 1) + a.G[i].x.y * i + a.G[i].z.x * 2.0 * i
	print("COST pose mark %.5f" % fp)
	print("COST whole frame %7.0f us" % await _frame())
	# who else is at work: each part put to rest for a moment
	var l := []; _busy(get_tree().root, l)
	for o: Node in l:
		if not is_instance_valid(o) or o == m: continue
		var base := await _frame(40); var md := o.process_mode; o.process_mode = Node.PROCESS_MODE_DISABLED; var less := await _frame(40); if not is_instance_valid(o): continue
		o.process_mode = md; if base - less > 120.0: print("COST   %-26s %6.0f us" % [o.get_script().resource_path.get_file() if o.get_script() else o.get_class(), base - less])
	get_tree().quit()
func _frame(n := 200) -> float:
	var t := Time.get_ticks_usec(); for i in n: await get_tree().process_frame
	return (Time.get_ticks_usec() - t) / float(n)
func _busy(n: Node, l: Array) -> void:
	if n != self and n.is_processing() and n.get_script(): l.append(n)
	for c in n.get_children(): _busy(c, l)
