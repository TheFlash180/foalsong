class_name Dog
extends Node3D
## The farm dog: follows her, runs beside the horse, sits when she stands, chases sticks and hens, and smells what is hidden.
var w: World
var main: Node
var body: DogBody
var yaw := 0.0
var speed := 0.0
var mood := "idle"                 # idle, follow, play, fetch, back, nose, show
var t := 0.0
var still := 0.0
var spot := Vector3.INF
var stick: Node3D
var fly := Vector3.ZERO
var hold := false
var bark_t := 8.0
var side := 1.0
var lost := 0.0
var was_ds := 0.0
var ghost := false
var hunt: Node3D
var nose_t := 0.0
var told: Node3D
var told_at := 0.0
var D: Dictionary:
	get: return Game.S.dog
func _init(m: Node) -> void: main = m; w = Game.world; body = DogBody.new(); add_child(body); physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; dress()
func dress() -> void: body.wear(D.coat, D.collar)
func put(p: Vector3, y: float) -> void: position = p; position.y = w.level(p.x, p.z); yaw = y; rotation.y = y; speed = 0.0; mood = "idle"; _drop()
func tame() -> bool: return D.name != ""
func goes() -> bool: return tame() and D.along
## beside her, a little behind: wherever she has just been put
func heel() -> void:
	if not goes(): return
	var pl: Player = main.pl; var f := Vector3(-sin(pl.heading()), 0, -cos(pl.heading())); var r := f.cross(Vector3.UP)
	for q in [[2.2, .5], [-2.2, .5], [0.0, 2.6], [3.2, 2.0], [-3.2, 2.0]]: var p: Vector3 = pl.at() + r * q[0] - f * q[1]; if w.solids.vacant(p.x, p.z, .4) and w.depth(p.x, p.z) < .2: put(p, pl.heading()); return
	put(pl.at() - f * 1.2, pl.heading())
func bark(n := 1, loud := -4.0) -> void:
	for i in n: get_tree().create_timer(i * .32 + .01).timeout.connect(func(): if is_inside_tree(): Sound.play("bark", position + Vector3.UP * .5, loud, 1.0, 7.0); body.pant = -.5)
func fuss() -> void:
	var first: bool = D.did != Game.S.day; if first: D.did = Game.S.day; D.bond = minf(100.0, D.bond + 4.0); Game.dirty = true
	body.wag = 1.0; mood = "show"; t = 2.6; Fx.burst("heart", position + Vector3(0, .9, 0)); Sound.play("pant", position, -4.0); Sound.play("pat", position, -3.0)
func toss() -> void:
	var pl: Player = main.pl; if stick: return
	stick = Node3D.new(); var m := Make.new(); m.pole(Vector3(-.17, 0, 0), Vector3(.15, .015, 0), .013, .009, Make.WOOD, Color(.42, .30, .20), 6); m.pole(Vector3(.04, .0, 0), Vector3(.09, .06, .02), .007, .004, Make.WOOD, Color(.42, .30, .20), 5); m.done(stick); get_parent().add_child(stick)
	var f := Vector3(-sin(main.cam.yaw), 0, -cos(main.cam.yaw)); stick.position = pl.position + Vector3(0, 1.6, 0) + f * .4; fly = f * randf_range(8.5, 11.0) + Vector3(0, 5.2, 0) + f.cross(Vector3.UP) * randf_range(-1.5, 1.5); mood = "fetch"; t = 14.0; bark(1); pl.who.anim.play("gather", 1.0); get_tree().create_timer(.5).timeout.connect(func(): pl.who.anim.action = "")
func _drop() -> void:
	if stick: stick.queue_free(); stick = null
	hold = false; body.carry = 0.0

func _process(dt: float) -> void:
	dt = minf(dt, .05); var c := get_viewport().get_camera_3d(); if c == null: return
	var far := c.global_position.distance_to(global_position); visible = far < 120.0 and (main.contest == null or tame()); if main.phase != "play" and main.phase != "title": return
	var pl: Player = main.pl; var o := pl.at(); var d := Vector2(o.x - position.x, o.z - position.z); var ds := d.length(); t -= dt; body.pant = maxf(body.pant, 0.0) if body.pant >= 0.0 else move_toward(body.pant, 0.0, dt * 3.5)
	var to := Vector2.ZERO; var fast := 0.0; var sit := 0.0; var lie := 0.0; var wag := .25; var sniff := 0.0; var gaze := Vector3.INF; var hs: Steed = pl.steed if pl.steed else null
	if main.contest: _watch(dt); return
	if stick: _stick(dt)
	if goes() and ds > 55.0 and mood != "fetch": if not pl.steed or pl.pace() < 11.0 or ds > 110.0: heel(); position -= Vector3(-sin(pl.heading()), 0, -cos(pl.heading())) * 6.0; speed = 6.0
	match mood:
		"fetch":
			if stick and not hold:
				var s := Vector2(stick.position.x - position.x, stick.position.z - position.z); to = s; fast = 8.0 if s.length() > 3.0 else 3.0
				if s.length() < .5 and stick.position.y - position.y < .7: hold = true; mood = "back"; Sound.play("pat", position, -12.0)
			elif stick == null: mood = "idle"
			if t < 0.0: _drop(); mood = "idle"
		"back":
			to = d; fast = 6.0; wag = .8; if ds < 1.5: _drop(); mood = "show"; t = 2.5; fuss() if D.did != Game.S.day else null; body.wag = 1.0
		"show": wag = 1.0; gaze = o + Vector3(0, 1.4, 0); sit = 1.0 if t < 1.6 else 0.0; if t < 0.0: mood = "idle"
		"play":
			var g := Vector2(spot.x - position.x, spot.z - position.z); to = g; fast = 6.5; wag = .8; if g.length() < 1.0 or t < 0.0: mood = "idle"; t = 3.0
		_:
			if not goes(): _home(dt); return
			_sniff_out(dt)
			if hunt:
				var g := Vector2(hunt.position.x - position.x, hunt.position.z - position.z); gaze = hunt.position; wag = .7
				if g.length() > 3.4 and ds < 26.0: to = g; fast = 4.0; sniff = .6
			elif hs:
				# beside the horse, out of the way of its feet
				var f := hs.fwd(); var r := f.cross(Vector3.UP); var q := hs.position + r * side * (2.1 + hs.size() * .4) - f * (.6 if hs.speed < 6.0 else 1.6) + f * hs.speed * .25; var g := Vector2(q.x - position.x, q.z - position.z); var l := Vector3(position.x - hs.position.x, 0, position.z - hs.position.z); if absf(l.dot(r)) > .8 and hs.speed > .5: side = signf(l.dot(r))
				if hs.speed > .6 or g.length() > 3.0:
					to = g; fast = clampf(hs.speed + (g.length() - .8) * 1.1, 0.0, 14.0)
					if g.length() < .5 and hs.speed > .6: to = Vector2(f.x, f.z)
				else: sit = 1.0 if still > 3.0 else 0.0; gaze = hs.position + Vector3(0, 1.9, 0)
			else:
				if ds > (3.0 if pl.speed < .5 else 1.9): to = d; fast = maxf(1.2, pl.speed + (ds - 2.0) * .9); fast = minf(fast, 11.0)
				elif pl.speed < .4:
					gaze = o + Vector3(0, 1.5, 0); wag = .45; sit = 1.0 if still > 2.5 else 0.0; lie = clampf((still - 16.0) * .8, 0, 1)
					if lie > 0.0: sit = 0.0; gaze = Vector3.INF if fmod(still, 20.0) > 9.0 else gaze
				elif ds < 1.1: to = -d; fast = 1.4
				if t < 0.0 and to == Vector2.ZERO and still > 4.0: t = randf_range(6, 16); _mischief()
	# shut in, or behind a fence: once it makes no headway it comes straight through
	if goes() and mood == "idle" and ds > 6.0 and hunt == null: lost += dt if speed < 1.0 or ds > was_ds - .5 * dt else -dt * 2.0
	else: lost -= dt * .7
	was_ds = ds; lost = clampf(lost, 0.0, 2.6); ghost = lost > 1.4
	still = 0.0 if to.length() > .1 or pl.pace() > .5 else still + dt; bark_t -= dt
	if bark_t < 0.0: bark_t = randf_range(25, 70); if goes() and ds < 20.0: bark(randi_range(1, 2), -9.0)
	_go(dt, to, fast); _show(dt, sit, lie, wag, sniff, gaze)
## what a dog does when nobody asks anything of it
func _mischief() -> void:
	var L: Life = main.life; var k := randf()
	for h: Node3D in L.flock: if h.position.distance_to(position) < 16.0 and k < .55: spot = h.position; mood = "play"; t = 3.0; bark(2, -7.0); return
	if k < .7: var a := randf() * TAU; var p := position + Vector3(cos(a), 0, sin(a)) * randf_range(3, 6); if w.solids.vacant(p.x, p.z, .5) and w.depth(p.x, p.z) < .3: spot = p; mood = "play"; t = 2.5; body.bow = 1.0
## a horseshoe somewhere near: it stands and points with its nose
func _sniff_out(dt: float) -> void:
	nose_t -= dt; if nose_t > 0.0: return
	nose_t = .7; var was := hunt; hunt = main.life.shoes.nearest(position, 26.0)
	if hunt and hunt == told and main.clock - told_at > 14.0: hunt = null; return      # said often enough: back to her side
	if hunt and hunt != told: told = hunt; told_at = main.clock
	if hunt and was == null: bark(2, -3.0); if "nose" not in Game.S.tips: Game.S.tips.append("nose"); main.hud.say_hint("%s has found something. Look where the nose points." % D.name, 7.0)
## at a show it waits beside the ring and watches
func _watch(dt: float) -> void:
	if mood != "ring": mood = "ring"; _drop(); var k: String = main.contest.K.at; put(w.places.at(-352.0, 312.0) if k == "race" else w.places.at(371.0, -163.5), 0.0); mood = "ring"
	var s: Vector3 = main.pl.at(); var v := s - position; yaw = lerp_angle(yaw, atan2(-v.x, -v.z), 1.0 - exp(-dt * 2.0)); rotation.y = yaw; speed = 0.0; _show(dt, 1.0, 0.0, .6, 0.0, s + Vector3(0, 1.5, 0))
## before it has a name, or when it is told to stay: about the yard
func _home(dt: float) -> void:
	var b := w.places.at(-21.4, -15.5); var g := Vector2(b.x - position.x, b.z - position.z); var o: Vector3 = main.pl.at(); var ds := o.distance_to(position); if g.length() > 60.0: put(b, PI * .6)
	var go := g if g.length() > 1.4 else Vector2.ZERO; still = still + dt if go == Vector2.ZERO else 0.0; if ds < 4.0 and not main.pl.steed: var v := o - position; yaw = lerp_angle(yaw, atan2(-v.x, -v.z), 1.0 - exp(-dt * 3.0))
	_go(dt, go, 1.5); _show(dt, 1.0 if still > 1.0 and ds < 7.0 else 0.0, 1.0 if still > 3.0 and ds >= 7.0 else 0.0, .9 if ds < 6.0 else .1, 0.0, o + Vector3(0, 1.5, 0) if ds < 9.0 else Vector3.INF)
func _stick(dt: float) -> void:
	if hold: stick.position = body.at_mouth(); stick.rotation = Vector3(0, yaw, 0); return
	if fly == Vector3.ZERO: return
	fly.y -= 9.8 * dt; stick.position += fly * dt; stick.rotate_y(dt * 9.0); var g := w.level(stick.position.x, stick.position.z) + .03; if w.solids.push(stick.position, .1, .3).z != 0.0: fly.x = 0.0; fly.z = 0.0
	if stick.position.y < g:
		stick.position.y = g
		if fly.y < -2.5: fly = Vector3(fly.x * .35, -fly.y * .25, fly.z * .35); Sound.play("step_grass", stick.position, -14.0)
	else: return
	if stick.position.y <= g and absf(fly.y) < .7: fly = Vector3.ZERO
func _go(dt: float, to: Vector2, fast: float) -> void:
	var want := fast if to.length() > .12 else 0.0; var tn := 0.0
	if want > 0.0: var d := wrapf(atan2(-to.x, -to.y) - yaw, -PI, PI); var m := 9.0 if speed < 3.0 else 4.5; tn = clampf(d * 7.0, -m, m); yaw = wrapf(yaw + tn * dt, -PI, PI); if absf(d) > 1.2: want = minf(want, 1.2)
	body.turn = lerpf(body.turn, clampf(tn * .22, -1, 1), 1.0 - exp(-dt * 7.0)); speed = move_toward(speed, want, dt * (11.0 if want > speed else 15.0)); var f := Vector3(-sin(yaw), 0, -cos(yaw)); var x := position + f * speed * dt; var r := w.solids.push(Vector3(x.x, position.y, x.z), .22, .7); if not ghost: x.x = r.x; x.z = r.y
	for s in Steed.all:
		if not s.visible: continue
		var g: Vector3 = s.fwd() * .5 * s.size(); for q in [g, -g]: var c: Vector3 = s.position + q; var e := Vector2(x.x - c.x, x.z - c.z); var rr := .22 + .42 * s.size(); if e.length() < rr and e.length() > .001: var u := e.normalized() * rr; x.x = c.x + u.x; x.z = c.z + u.y
	var y := w.level(x.x, x.z); var deep := w.depth(x.x, x.z) if y < w.water_y else 0.0; if deep > .28: y = w.water_y - .36; speed = minf(speed, 2.4); body.mat.set_shader_parameter("wet", 1.0); damp = 30.0
	if damp > 0.0: damp -= dt; if deep <= .28: body.mat.set_shader_parameter("wet", clampf(damp / 20.0, 0, 1))
	var a := position + f * .3; var b := position - f * .3; body.slope = lerpf(body.slope, clampf(atan2(w.level(a.x, a.z) - w.level(b.x, b.z), .6), -.5, .5) if deep <= 0.0 else 0.0, 1.0 - exp(-dt * 8.0)); position = Vector3(x.x, lerpf(position.y, y, 1.0 - exp(-dt * 18.0)), x.z); rotation.y = yaw
var damp := 0.0
func _show(dt: float, sit: float, lie: float, wag: float, sniff: float, gaze: Vector3) -> void:
	var c := get_viewport().get_camera_3d(); if not visible: return
	var k := 1.0 - exp(-dt * 6.0); body.speed = speed; var halt := 1.0 if speed < .25 else 0.0; body.sit = lerpf(body.sit, sit * halt, k); body.lie = lerpf(body.lie, lie * halt, k * .7); body.wag = lerpf(body.wag, wag, 1.0 - exp(-dt * 2.0)); body.sniff = lerpf(body.sniff, sniff, k); body.bow = lerpf(body.bow, 0.0, k * .35); body.ears = lerpf(body.ears, clampf((speed - 3.0) / 5.0, 0, 1), k); body.carry = lerpf(body.carry, 1.0 if hold else 0.0, k)
	if body.pant >= 0.0: hot = clampf(hot + dt * (.10 if speed > 4.0 else -.05), 0, 1); body.pant = lerpf(body.pant, hot if not hold else 0.0, k)
	var l := Vector2.ZERO; if gaze != Vector3.INF: var h := to_local(gaze) - Vector3(0, .6, -.35); var a := atan2(-h.x, -h.z); if absf(a) < 2.2: l = Vector2(clampf(a, -1.2, 1.2), clampf(atan2(h.y, Vector2(h.x, h.z).length()), -.5, .8))
	body.look = body.look.lerp(l, 1.0 - exp(-dt * 5.0)); body.detail(c.global_position.distance_to(global_position)); body.update(dt)
	if body.struck and speed > 3.0 and c.global_position.distance_to(global_position) < 14.0: Sound.play("step_grass", position, -22.0, 1.5, 3.0)
var hot := 0.0
