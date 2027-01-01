extends Node
## The camera next to walls: it may not look through one, and not stand in one.
var m: Node
func w(s: float) -> void: await get_tree().create_timer(s).timeout
func _ready() -> void:
	m = Game.main; Game.S.name = "Unicorn"; Game.S.story = 14; m.start(); await w(.3); var W: World = Game.world; var pl: Player = m.pl; var P = W.places; var r := RandomNumberGenerator.new(); r.seed = int(Game.opt("seed", "1"))
	m.life.set_process(false); pl.set_process(false); m.set_process(false); var bad := {}; var n := 0
	var high: Array = W.solids.all.values().map(func(q): return q[1]).filter(func(s): return s[3] >= 0.0 and P.inside(Vector3(s[0], W.level(s[0], s[1]) + 1.0, s[1])))      # the walls of the buildings
	print("walls: ", high.size()); var t0 := Time.get_ticks_msec()
	while n < 1500 and Time.get_ticks_msec() - t0 < 60000:
		var s: PackedFloat32Array = high[r.randi() % high.size()]; var far: float = s[2] + s[3] + 2.5; var x: float = s[0] + r.randf_range(-far, far); var z: float = s[1] + r.randf_range(-far, far); var p := Vector3(x, W.level(x, z), z)
		if W.solids.push(p, .3).z > 0.0: continue
		n += 1; pl.put(p, r.randf() * TAU); m.cam.snap(); m.cam.yaw = r.randf() * TAU; m.cam.pitch = r.randf_range(-.6, .2); for i in 40: m.cam.idle = 0.0; m.cam._process(1.0 / 60.0)
		var c: Vector3 = m.cam.cam.global_position; var t: Vector3 = m.cam.target; var ins: bool = P.inside(t)
		if W.solids.push(c, .05).z > 0.0: _add(bad, "stands in something, " + ("inside" if ins else "outside"), p)
		if W.solids.clear(t, c, .02) < .98: _add(bad, "looks through something, " + ("inside" if ins else "outside"), p)
	for k in bad: print("FAIL ", k, " ", bad[k].size(), ": ", ", ".join(bad[k].slice(0, 10)))
	print(n, " places"); print("RESULT ", "ok" if bad.is_empty() else "failed"); get_tree().quit()
func _add(b: Dictionary, k: String, p: Vector3) -> void:
	if not b.has(k): b[k] = []
	b[k].append("%.1f %.1f" % [p.x, p.z])
