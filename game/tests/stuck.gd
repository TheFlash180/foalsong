extends Node
## Horse and rider against every kind of wall, fence, tree and corner: can she get off there, can she walk away, can the horse?
var m: Node
var W: World
func w(s: float) -> void: await get_tree().create_timer(s).timeout
var bad := {}
func wrong(k: String, p: Vector3) -> void:
	if not bad.has(k): bad[k] = []
	bad[k].append("%.1f %.1f" % [p.x, p.z])
## nothing solid between two places on the ground
func open(a: Vector3, b: Vector3) -> bool:
	for i in 9: var q := a.lerp(b, i / 8.0); if W.solids.push(q, .05).z > .0: return false
	return true
func _ready() -> void:
	m = Game.main; Game.S.name = "Unicorn"; Game.S.story = 14; m.start(); await w(.5); W = Game.world; var L: Life = m.life; var pl: Player = m.pl; var b: Steed = L.herd.values()[0]; b.D.look.age = 1.0; L.tack_up(b); var r := RandomNumberGenerator.new(); r.seed = int(Game.opt("seed", "1"))
	m.set_process(false); L.set_process(false); pl.set_process(false); m.cam.set_process(false)
	var all: Array = W.solids.all.values().map(func(q): return q[1]); var built := all.filter(func(s): return s[3] >= 0.0); var n := 0; var t0 := Time.get_ticks_msec(); var tries := 0
	while n < int(Game.opt("n", "400")) and Time.get_ticks_msec() - t0 < 70000:
		tries += 1; var s: PackedFloat32Array = built[r.randi() % built.size()] if r.randf() < .85 else all[r.randi() % all.size()]
		var far: float = s[2] + maxf(s[3], 0.0) + .6; var x: float = s[0] + r.randf_range(-far, far); var z: float = s[1] + r.randf_range(-far, far); var p := Vector3(x, W.level(x, z), z)
		if W.solids.push(p, .5).z > 0.0 or W.depth(x, z) > .3: continue
		if pl.mode != "foot": pl.stand()
		b.put(p, r.randf() * TAU); pl.put(p, 0.0); pl.sit(b); for i in 12: b.drive(1.0 / 30.0, Vector2.ZERO)
		if not open(b.position, p): continue
		n += 1; p = b.position
		# the horse: some way out
		var best := 0.0; var yaw := b.yaw
		for k in 8:
			b.put(p, yaw); var a := Vector2.from_angle(k * TAU / 8.0)
			for i in 75: b.drive(1.0 / 30.0, a)
			best = maxf(best, Vector2(b.position.x - p.x, b.position.z - p.z).length()); if best > 2.5: break
		if best < 2.5 and not W.places.inside(p): wrong("horse stuck", p)      # stall doors only open while the day goes on
		b.put(p, yaw); b.speed = 0.0; pl.get_off(); pl._down(1.0); var q := pl.position
		if W.solids.push(q, .24).z > .02: wrong("gets off inside something", q)
		if not open(p, q): wrong("gets off through a wall", q)
		pl.skip_ = null; best = 0.0
		for k in 8:
			pl.put(q, 0.0); var a := Vector2.from_angle(k * TAU / 8.0); for i in 45: pl.drive(1.0 / 30.0, a, 0.0)
			best = maxf(best, Vector2(pl.position.x - q.x, pl.position.z - q.z).length()); if best > 1.2: break
		if best < 1.2: wrong("she is stuck", q)
		pl.put(q, 0.0)
	for k in bad: print("FAIL ", k, " ", bad[k].size(), ": ", ", ".join(bad[k].slice(0, 12)))
	print(n, " places of ", tries, ", ", built.size(), " built things"); print("RESULT ", "ok" if bad.is_empty() else "failed"); get_tree().quit()
