class_name Life
extends Node3D
## The days at Larkmead: every horse she has, what it needs, and the jobs that see to it.
var main: Node
var w: World
var pl: Player
var herd := {}                     # id -> Steed
var folk := {}
var taken := false                 # a job has the camera
var moving := false
var opts_ := []
var flock := []
var foals := []                    # Willowmere: [Steed, stall]
var paused_time := false
var brush: Node3D
var dog: Dog
var shoes: Shoes
var fair: Fair
func dog_view(c: Camera3D, _dt: float) -> void: var o := dog.position + Vector3(0, .42, 0); var f := Vector3(-sin(dog.yaw), 0, -cos(dog.yaw)); var r := f.cross(Vector3.UP); var a := (f + r * .55).normalized(); c.fov = 38; c.look_at_from_position(o + a * 2.1 + Vector3(0, .35, 0), o + a.cross(Vector3.UP) * .55)
## Willowmere's own, for a foal
func sires() -> Array:
	var o := []; var i := 0
	for b in ["larkmead", "thoroughbred", "desert", "thistle", "golden", "baroque", "shire", "spotted", "stock", "cob"]: var r := RandomNumberGenerator.new(); r.seed = 400 + i; o.append({"id": 0, "name": ["Captain", "Quicksilver", "Sirocco", "Bramley", "Midas", "Maestro", "Bosun", "Domino", "Ranger", "Patch"][i], "look": Horse.random(r, b), "skill": {}}); i += 1
	return o
## a stall for one more? A foal on the way has its stall already
func room() -> bool: return Game.S.horses.size() + (1 if Game.S.jobs.has("due") else 0) < 10
func expect(a: Dictionary, b: Dictionary, price: int) -> void:
	if Game.S.jobs.has("due") or not room() or not Game.pay(price): return
	var r := RandomNumberGenerator.new(); r.randomize(); var k := {}; for q in a.skill: k[q] = snappedf((a.skill[q] + b.skill.get(q, 30.0)) * .15, .1)
	Game.S.jobs.due = {"day": Game.S.day + 4, "look": Coats.child(r, a.look, b.look), "skill": k, "of": [a.name, b.name]}; Game.dirty = true; Game.save_game(); Sound.play("coins"); main.menu.close(true); main.menu.stack.clear(); main.hud.note("A foal is on the way", "%s and %s, in four nights" % [a.name, b.name])
func due_text() -> String: var n: int = maxi(1, int(Game.S.jobs.due.day) - Game.S.day); return "%s and %s: a foal in %d %s" % [Game.S.jobs.due.of[0], Game.S.jobs.due.of[1], n, "night" if n == 1 else "nights"]
## in the night, when nobody looked
func _born() -> Dictionary:
	var d: Dictionary = Game.S.jobs.get("due", {}); if d.is_empty() or Game.S.day < int(d.day) or Game.S.horses.size() >= w.places.stalls.home.size(): return {}
	var l := Horse.fresh().merged(d.look, true); l.tack = Tack.bare().merged(d.look.get("tack", {}), true); Game.S.jobs.erase("due"); var q = Game.add_horse(Words.HORSES[randi() % Words.HORSES.size()], l, l.age); q.bond = 30.0; for k in d.skill: q.skill[k] = float(d.skill[k])
	bring(q); return q
const FEED := {"hay": ["Hay", 26.0, 0.0, 4], "oats": ["Oats", 20.0, 3.0, 7], "mash": ["Warm bran mash", 34.0, 8.0, 14], "carrot": ["Carrot", 4.0, 5.0, 3], "apple": ["Apple", 4.0, 5.0, 3], "herbs": ["Meadow herbs", 8.0, 14.0, 16]}
func _init(m: Node) -> void: main = m; w = Game.world; pl = m.pl

func build(boot: Boot) -> void:
	for q in Game.S.horses: bring(q); boot.to(boot.want + .02); await get_tree().process_frame
	_people(); await get_tree().process_frame; _hens(); _visitors(); _stands(); add_child(AirLife.new(w)); shoes = Shoes.new(main); add_child(shoes); shoes.build(); fair = Fair.new(main); add_child(fair); dog = Dog.new(main); add_child(dog); dog.put(w.places.at(-21.4, -15.5), PI * .6)
func bring(q: Dictionary) -> Steed: var s := Steed.new(w, q.look, q); s.id = q.id; add_child(s); herd[q.id] = s; home(s); return s
## to its own stall
func home(s: Steed) -> void:
	if pl.led == s: pl.led = null
	if pl.steed == s: pl.stand()
	s.ghost = false
	var i = Game.S.horses.find(s.D); var l: Array = w.places.stalls.home; var st: Dictionary = l[mini(i, l.size() - 1)]; s.set_meta("stall", st); s.put(st.at, st.turn); s.busy = "stall"; s.graze = 0.0
	if not st.has("plate"): var b := Label3D.new(); b.font = w.places.font; b.font_size = 64; b.pixel_size = .0016; b.modulate = Color(.98, .94, .84); b.outline_size = 0; b.position = st.sign; b.rotation.y = st.sign_turn; b.double_sided = false; st.plate = b; w.places.add_child(b)
	st.plate.text = s.D.name
func _people() -> void:
	for q in [["gran", "Gran", w.places.at(-27.4, -21.6), -PI * .5], ["hettie", "Hettie", w.places.at(283.4, 329.2), PI * .5], ["bramble", "Mr Bramble", w.places.at(334.0, -86.0), PI], ["cressida", "Cressida", w.places.at(338.6, -88.0), PI], ["dev", "Dev", w.places.at(7.2, -13.0), PI * .5]]: var f := Folk.new(w, q[0], q[1], q[2], q[3]); add_child(f); folk[q[0]] = f; f.put(q[2], q[3])
## horses that belong to nobody you know: in the far paddock, and at the stud
## the lantern: lights itself when it gets dark, and the button says otherwise
var lamp: OmniLight3D
var lamp_on := false
var lamp_set := false
func _lit() -> bool: return lamp_on if lamp_set else w.dark() > .55 and w.indoors < .5
func _lamp(dt: float) -> void:
	if lamp == null: lamp = OmniLight3D.new(); lamp.light_color = Color(1.0, .72, .42); lamp.omni_range = 13.0; lamp.omni_attenuation = 1.1; lamp.shadow_enabled = false; lamp.light_energy = 0.0; add_child(lamp)
	if lamp_set and w.dark() < .2 and not lamp_on: lamp_set = false
	lamp.light_energy = lerpf(lamp.light_energy, 1.9 + .12 * sin(main.clock * 9.0) if _lit() else 0.0, 1.0 - exp(-dt * 6.0)); lamp.visible = lamp.light_energy > .02
	var f := Vector3(-sin(pl.heading()), 0, -cos(pl.heading())); lamp.position = pl.at() + f * (1.9 if pl.steed else .7) + f.cross(Vector3.UP) * .8 + Vector3(0, 2.1 if pl.steed else 1.5, 0)
var crowds := {}
func _stands() -> void:
	for v in w.places.crowd_seats: var c := Crowd.new(w.places.crowd_seats[v], hash(v)); add_child(c); crowds[v] = c
func crowd_cheer(at: String, much: float) -> void:
	for v in crowds: if at in ["show", "race"]: crowds[v].want = maxf(crowds[v].want, much)
var owl_ := 9.0
func _cheer() -> float:
	var x := 0.0
	for c in crowds.values(): x = maxf(x, c.cheer)
	return x
func crowd_busy(on: bool) -> void: for c in crowds.values(): c.busy(on)
func _visitors() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 7
	for q in [["shire", 104.0, 142.0], ["spotted", 92.0, 130.0], ["cob", 300.0, 380.0], ["golden", 312.0, 374.0]]: var s := Steed.new(w, Horse.random(r, q[0])); add_child(s); s.put(w.places.at(q[1], q[2]), r.randf() * TAU); s.busy = "field"; s.set_meta("field", [100.0, 140.0, 40.0, 30.0] if q[2] < 200.0 else [300.0, 378.0, 28.0, 14.0]); s.mute = true
func wake() -> void: clock_h = Game.S.hour; for s: Steed in herd.values(): s.figure()

# --- hens ------------------------------------------------------------------------
func _hens() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 3
	for i in 7: var h := Hen.new(w, i); add_child(h); h.position = w.places.at(-14 + r.randf_range(-5, 6), -33 + r.randf_range(-3, 6)); flock.append(h)

# --- time --------------------------------------------------------------------------
var clock_h := 7.0
var rain_to := 0.0
var rain := 0.0
var rain_for := 0.0
func _process(dt: float) -> void:
	if main.phase != "play": return
	var S: Dictionary = Game.S
	if not paused_time and main.contest == null: var h := dt / 70.0 / float(Game.set_.day_len); S.hour += h; _needs(h)
	if S.hour >= 24.0: S.hour = 23.99; if not main.busy(): _doze()
	rain_for -= dt
	if rain_for < 0.0: rain_for = randf_range(200, 500); rain_to = randf_range(.5, 1.0) if randf() < .16 and S.day > 2 else 0.0
	rain = move_toward(rain, rain_to if main.contest == null else 0.0, dt * .04); var hr: float = main.contest.hour() if main.contest else PORTRAIT if main.menu.page == "you" else S.hour
	if absf(hr - w.hour) > .012 or absf(rain - w.rain) > .01: w.set_time(hr, rain)
	fx_(dt); _herd(dt); _doors()
	if main.contest == null: _near(dt)
func fx_(_dt: float) -> void:
	var f: Fx = main.fx; var inn := w.places.inside(main.cam.cam.global_position); var o: Vector3 = pl.at(); f.rain_want = 0.0 if inn else rain; f.motes_want = .5 if inn else (.35 if rain < .1 and w.dark() < .3 else 0.0); var wood := w.ground(o.x, o.z).b; f.glows_want = clampf(w.dark() * 1.4 - .3, 0, 1) * (1.0 if wood > .3 or main.here == "glade" else .25) * (0.0 if inn or rain > .2 else 1.0); f.petals_want = 1.0 if absf(o.x + 18) < 22 and o.z > 40 and o.z < 205 and rain < .3 else 0.0
	w.places.glow.light_energy = 1.6 * w.dark() if main.here == "glade" or absf(o.x + 330) < 120.0 else 0.0
	Sound.loop("crowd", 0.0 if main.contest == null or not main.contest.K.at in ["show", "race"] else clampf(.16 + _cheer() * .5, 0, .8))
	owl_ -= _dt
	if owl_ < 0.0: owl_ = randf_range(14.0, 40.0); if w.dark() > .7 and rain < .4: var oa := randf() * TAU; Sound.play("owl", pl.at() + Vector3(cos(oa) * 30.0, 12.0, sin(oa) * 30.0), -4.0)
	Sound.loop("rain", rain * (.35 if inn else .8)); Sound.loop("birds", (1.0 - w.dark()) * (1.0 - rain) * (.25 if inn else .55)); Sound.loop("crickets", w.dark() * (1.0 - rain) * (.2 if inn else .5)); Sound.loop("wind", clampf(absf(pl.pace()) / 16.0, 0, 1) * .5 + .08)
	var wd := 99.0; for q in w.land.lines.river: wd = minf(wd, Vector2(q[0] - o.x, q[1] - o.z).length()) if absf(q[0] - o.x) < 60 else wd
	Sound.loop("river", clampf(1.0 - wd / 55.0, 0, 1) * .6)
func _needs(h: float, k := 1.0) -> void:
	for s: Steed in herd.values():
		var D := s.D; var work := 1.0 + (1.2 if pl.steed == s and s.speed > 5.0 else .3 if pl.steed == s else 0.0)
		D.food = maxf(0.0, D.food - 3.6 * h * k * work); D.water = maxf(0.0, D.water - 4.2 * h * k * work); D.clean = maxf(0.0, D.clean - (1.1 + (4.0 if s.speed > 4.0 else 0.0) + rain * 2.0) * h * k); D.bed = maxf(0.0, D.bed - (2.6 if s.busy == "stall" else .4) * h * k); D.joy = maxf(0.0, D.joy - 1.2 * h * k); D.fit = minf(100.0, D.fit + h * 2.0) if s.speed < .5 else maxf(20.0, D.fit - h * work * 3.0)
		if s.busy == "stall" and D.bed < 25.0: D.clean = maxf(0.0, D.clean - h * 3.0 * k)
	coat_t -= 1
	if coat_t < 0: coat_t = 90; for s: Steed in herd.values(): show_dirt(s)
var coat_t := 0
func show_dirt(s: Steed) -> void: s.h.coat.set_shader_parameter("dirt", clampf(1.0 - s.D.clean / 78.0, 0, 1) * .85); s.h.coat.set_shader_parameter("wet", maxf(rain if not w.places.inside(s.position) else 0.0, wetness.get(s.id, 0.0)))
var wetness := {}

# --- what the horses do by themselves -------------------------------------------------------
func _herd(dt: float) -> void:
	for s: Steed in Steed.all:
		if s.has_meta("own_mind"): continue
		_notice(s, dt); if s == pl.steed: continue
		match s.busy:
			"stall", "wait": s.set_meta("t", s.get_meta("t", 3.0) - dt); s.drive(dt, Vector2.ZERO); if s.get_meta("t") < 0.0: s.set_meta("t", randf_range(4, 12)); s.graze = 1.0 if randf() < .45 and s.graze < .5 else 0.0
			"field": _wander(s, dt)
			"led": _led(s, dt)
			"come": _come(s, dt)
			_: s.drive(dt, Vector2.ZERO)
## a horse looks round at whoever comes, and pricks its ears
func _notice(s: Steed, dt: float) -> void:
	var a := s.h.anim; var v := pl.at() - s.position; var d := v.length(); var to := 0.0
	if d < 8.0 and s != pl.steed and s.speed < .6 and s.graze < .5 and s.busy in ["stall", "wait", "field"]:
		var g := wrapf(atan2(-v.x, -v.z) - s.yaw, -PI, PI); if absf(g) < 2.3: to = clampf(g, -.8, .8) * (.6 if s.busy == "stall" else 1.0) * smoothstep(1.3 * s.size(), 2.2 * s.size(), d)      # close by it keeps its head out of her way
	a.neck_yaw = lerpf(a.neck_yaw, to, 1.0 - exp(-dt * 2.2))
func _wander(s: Steed, dt: float) -> void:
	s.set_meta("t", s.get_meta("t", 0.0) - dt); var f: Array = s.get_meta("field"); var g: Vector3 = s.get_meta("goal", s.position)
	if s.get_meta("t") < 0.0: s.set_meta("t", randf_range(6, 22)); s.graze = 1.0 if randf() < .7 else 0.0; if s.graze < .5: s.set_meta("goal", w.places.at(f[0] + randf_range(-1, 1) * f[2], f[1] + randf_range(-1, 1) * f[3])); s.set_meta("fast", randf() < .22)
	var d := Vector2(g.x - s.position.x, g.z - s.position.z); if s.graze > .5 or d.length() < 1.5: s.drive(dt, Vector2.ZERO)
	else: s.drive(dt, d.normalized() * (.9 if s.get_meta("fast", false) else .45), .3 if s.get_meta("fast", false) and d.length() > 9.0 else 0.0)
func _led(s: Steed, dt: float) -> void:
	var b := pl.position + pl.global_basis.x * .75 * pl.lead_side + pl.global_basis.z * (.5 + s.size() * .55); var d := Vector2(b.x - s.position.x, b.z - s.position.z); s.graze = 0.0
	if s.position.distance_to(pl.position) > 9.0: pl.led = null; s.busy = "wait"; main.hud.note("The rope slipped", ""); return
	if d.length() < .45 and pl.speed < .3: s.drive(dt, Vector2.ZERO)
	else: s.drive(dt, d.normalized() * clampf(d.length() * .45, .2, 1.0), .15 if pl.speed > 4.2 and d.length() > 1.2 else 0.0)
	if pl.speed > .5: train(s, "manners", dt * .06); s.D.joy = minf(100.0, s.D.joy + dt * .25); did(s, "lead", dt)
	_rope(pl.global_transform * pl.who.anim.at("hand_r" if pl.lead_side > 0.0 else "hand_l").origin, s.h.global_transform * s.h.anim.by("head", Vector3(0, -.20, -.16)))
func _come(s: Steed, dt: float) -> void:
	var d := Vector2(pl.position.x - s.position.x, pl.position.z - s.position.z); var t: float = s.get_meta("t", 0.0) + dt; s.set_meta("t", t); s.graze = 0.0
	if d.length() < 2.6 or pl.mode != "foot": s.ghost = false; s.busy = "wait"; s.set_meta("t", 6.0); Sound.play("nicker", s.position + Vector3.UP * 1.6, -4.0); return
	if t > 5.0 and s.position.distance_to(s.get_meta("was", Vector3.INF)) < 3.0 or t > 14.0: var a: float = main.cam.yaw; var p := w.places.at(pl.position.x + sin(a) * 16.0 + cos(a) * 5.0, pl.position.z + cos(a) * 16.0 - sin(a) * 5.0); if w.solids.vacant(p.x, p.z, 1.4) and w.depth(p.x, p.z) < .3: s.put(p, atan2(p.x - pl.position.x, p.z - pl.position.z)); s.ghost = true; s.set_meta("t", 1.0)
	if fmod(t, 5.0) < dt: s.set_meta("was", s.position)
	s.drive(dt, d.normalized(), .5 if d.length() > 12.0 else 0.0); if s.ghost and d.length() < 6.0: s.ghost = false
var rope: MeshInstance3D
var rope_t := 0.0
func _rope(a: Vector3, b: Vector3) -> void:
	if rope == null: rope = MeshInstance3D.new(); rope.mesh = ImmediateMesh.new(); var m := StandardMaterial3D.new(); m.albedo_color = Color(.86, .36, .50); m.roughness = .9; m.cull_mode = BaseMaterial3D.CULL_DISABLED; rope.material_override = m; add_child(rope)
	rope_t = .1; rope.visible = true; var im: ImmediateMesh = rope.mesh; im.clear_surfaces(); im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP); var c := get_viewport().get_camera_3d().global_position
	for i in 13: var k := i / 12.0; var p := a.lerp(b, k) - Vector3(0, sin(k * PI) * .22, 0); var q := a.lerp(b, minf(k + .05, 1.0)) - Vector3(0, sin(minf(k + .05, 1.0) * PI) * .22, 0); var s := (q - p + (b - a) * .001).cross(c - p).normalized() * .013; im.surface_set_normal((c - p).normalized()); im.surface_add_vertex(p - s); im.surface_set_normal((c - p).normalized()); im.surface_add_vertex(p + s)
	im.surface_end()
## stall doors open for whoever comes with a horse, and for her
func _doors() -> void:
	if rope and rope.visible: rope_t -= get_process_delta_time(); rope.visible = rope_t > 0.0
	for n in w.places.stalls:
		if main.here != {"home": "yard", "stud": "stud"}[n]: continue
		for s: Dictionary in w.places.stalls[n]:
			var c := Vector3((s.a.x + s.b.x) * .5, pl.position.y, (s.a.y + s.b.y) * .5); var d := pl.at().distance_to(c); var h: Steed = pl.led if pl.led else pl.steed
			var want: bool = d < 1.9 or (h != null and h.position.distance_to(c) < 3.4 and d < 6.0)
			if want != (s.want > .5): w.places.door(s, want); Sound.play("door", c, -9.0)

# --- what can be done where she stands -------------------------------------------------------
func add(l: Array, act: String, text: String, f: Callable) -> void:
	for q in l: if q[0] == act: return
	l.append([act, text, f])
func _near(dt: float) -> void:
	if not main.can_move() or pl.frozen or pl.mode in ["up", "down"]: opts_ = []; return
	var l := []; var p := pl.at(); var S: Dictionary = Game.S
	if pl.mode == "ride":
		var s := pl.steed
		if s.speed < 2.5 and not s.air: add(l, "mount", "Get off", pl.get_off)
		for f: Folk in folk.values(): if f.visible and f.position.distance_to(p) < 4.2 and s.speed < 2.0: add(l, "use", "Talk to " + f.name_, func(): main.tale.meet(f))
		for q in w.places.spots: if q[0] in ["show", "race"] and p.distance_to(q[1]) < q[2] + 3.0 and s.speed < 4.0: add(l, "use", "See today's classes", main.menu.open.bind("classes"))
		if s.speed < 6.0: add(l, "alt", "Pat", pat.bind(s))
		ride_(s, dt)
	else:
		if dog.visible and dog.position.distance_to(p) < 1.9 and pl.hold == "" and pl.led == null and mine_near() == null:
			if dog.tame(): add(l, "use", "Fuss over " + Game.S.dog.name, fuss_dog); add(l, "alt", "Throw a stick", dog.toss)
			else: add(l, "use", "Say hello to the dog", main.tale.meet_dog)
		for f: Folk in folk.values(): if f.visible and f.position.distance_to(p) < 2.5: add(l, "use", "Talk to " + f.name_, func(): main.tale.meet(f))
		var s := mine_near(); if s: _beside(l, s)
		_places(l, p); main.tale.offer(l, p)
		if pl.led: add(l, "alt", "Let go of the rope", let_go)
		elif pl.hold != "": add(l, "alt", "Put it down", pl.put_down)
	opts_ = l; if l.size(): main.hud.prompts(l.map(func(q): return [q[0], q[1]]))
	for q in l: if main.ctl.hit(q[0]): q[2].call(); return
	if main.ctl.hit("call") and pl.mode == "foot": whistle()
	if main.ctl.hit("bag"): treat()
	if main.ctl.hit("lamp"): lamp_on = not _lit(); lamp_set = true; Sound.play("ui_ok")
	_lamp(dt)
func mine_near() -> Steed:
	var b: Steed = null; var bd := 2.6
	for s: Steed in herd.values():
		var d := minf(s.position.distance_to(pl.position), (s.position + s.fwd() * s.size()).distance_to(pl.position)); if s.busy == "stall": d -= 1.0
		if d < bd: bd = d; b = s
	return b
func _beside(l: Array, s: Steed) -> void:
	var D := s.D; var st: Dictionary = s.get_meta("stall", {}); var inn: bool = st.size() and s.position.distance_to(st.at) < 2.6
	match pl.hold:
		"hay", "oats", "mash", "herbs": add(l, "use", "Give %s the %s" % [D.name, FEED[pl.hold][0].to_lower()], feed.bind(s, pl.hold)); return
		"water": add(l, "use", "Fill %s's bucket" % D.name, water.bind(s)); return
	if D.look.age >= .68: add(l, "mount", "Get on %s" % D.name if ready(s) else "Saddle up and ride", ride.bind(s))
	elif pl.led != s: add(l, "mount", "Lead %s" % D.name, lead.bind(s))
	if D.look.age >= .68 and pl.led != s and pl.hold == "" and D.clean > 86.0 and D.bed > 55.0: add(l, "alt", "Lead", lead.bind(s))
	if pl.led == s: if inn: add(l, "use", "Settle %s in" % D.name, func(): let_go(); s.busy = "stall"); 
	if pl.led == s: return
	if inn and D.bed < 55.0: add(l, "use", "Muck out the stall", muck.bind(s))
	elif D.clean < 86.0: add(l, "use", "Groom %s" % D.name, groom.bind(s))
	else: add(l, "use", "Fuss over %s" % D.name, pat.bind(s))
	if inn and D.bed < 55.0: add(l, "alt", "Groom", groom.bind(s))
func ready(s: Steed) -> bool: return s.D.look.has("tack") and s.D.look.tack.saddle != "none"
func _places(l: Array, p: Vector3) -> void:
	for q in w.places.spots:
		if p.distance_to(q[1]) > q[2]: continue
		match q[0]:
			"feed": add(l, "use", "Fetch some feed", main.menu.open.bind("feed"))
			"tack": add(l, "use", "Tack room", main.menu.open.bind("tack"))
			"water": if pl.hold == "": add(l, "use", "Fill a bucket", func(): pl.take("water", _bucket()); Sound.play("pour", p, -3.0))
			"home": add(l, "use", "Go inside", main.menu.open.bind("house"))
			"hens": add(l, "use", "Look for eggs", eggs)
			"show", "race": add(l, "use", "See today's classes", main.menu.open.bind("classes"))
			"stud": pass
func _bucket() -> Node3D: var n: Node3D = load("res://assets/props/wooden_bucket_01.glb").instantiate(); var r := Node3D.new(); r.add_child(n); r.set_meta("drop", .40); return r
func fetch(what: String) -> void:
	if Game.S.stock.get(what, 0) <= 0: return
	Game.S.stock[what] -= 1; Game.dirty = true; var n: Node3D
	if what == "hay": n = Node3D.new(); var m := Make.new(); m.box(Vector3(0, 0, 0), Vector3(.62, .30, .36), Make.STRAW, Color(.62, .60, .28)); m.done(n); n.set_meta("drop", .16)
	else: n = _bucket()
	pl.take(what, n)
func eggs() -> void:
	if Game.S.jobs.get("eggs", 0) == Game.S.day: main.hud.note("No more eggs today", ""); return
	Game.S.jobs.eggs = Game.S.day; var n := randi_range(3, 7); Game.earn(n * 3); await job("gather", 1.8); main.hud.note("%d eggs" % n, "Gran sells them at the gate: %d coins" % (n * 3)); Sound.play("coins")
func fuss_dog() -> void: dog.fuss(); pl.face_to = atan2(-(dog.position.x - pl.position.x), -(dog.position.z - pl.position.z)); await job("gather", 1.5); pl.face_to = INF
## a job done with the hands, a few seconds long
func job(act: String, secs: float, sound := "") -> void:
	pl.frozen = true; working = true; pl.who.anim.play(act, 1.0); if sound != "": Sound.play(sound, pl.position, -3.0)
	var t := 0.0; while t < secs: await get_tree().process_frame; t += get_process_delta_time(); if sound != "" and fmod(t, 1.1) < get_process_delta_time(): Sound.play(sound, pl.position, -5.0)
	pl.who.anim.action = ""; pl.frozen = false; working = false
var working := false

# --- caring for a horse -------------------------------------------------------------------
func fond(s: Steed, n: float) -> void: s.D.bond = clampf(s.D.bond + n * (1.6 if s.D.bond < 40 else 1.0), 0, 100); s.D.joy = clampf(s.D.joy + n * 2.0, 0, 100); Game.dirty = true; if n >= .5: Fx.burst("heart", s.position + s.fwd() * .8 + Vector3(0, 1.9 * s.size(), 0)); Sound.play("heart", Vector3.INF, -12.0)
func did(s: Steed, k: String, n := 1.0) -> void:
	if s.D.did.get("day", 0) != Game.S.day: s.D.did = {"day": Game.S.day}
	s.D.did[k] = s.D.did.get(k, 0.0) + n
func done_today(s: Steed, k: String) -> float: return s.D.did.get(k, 0.0) if s.D.did.get("day", 0) == Game.S.day else 0.0
func feed(s: Steed, what: String) -> void:
	var f: Array = FEED[what]; pl.hold = ""; pl.put_down(); s.D.food = minf(100.0, s.D.food + f[1]); s.D.joy = minf(100.0, s.D.joy + f[2]); did(s, "feed"); fond(s, .8); s.graze = 1.0; s.set_meta("t", 8.0); Sound.play("eat", s.position + Vector3.UP, 0.0); main.tale.step("feed", s)
func water(s: Steed) -> void: pl.put_down(); s.D.water = 100.0; did(s, "water"); fond(s, .5); Sound.play("pour", s.position, 0.0); main.tale.step("water", s)
func treat(s: Steed = null) -> void:
	if s == null: s = pl.steed if pl.steed else mine_near()
	var k := "carrot" if Game.S.stock.carrot > 0 else "apple"; if s == null: return
	if Game.S.stock[k] <= 0: main.hud.note("No carrots or apples left", "Gran's shelf in the feed room has more"); return
	Game.S.stock[k] -= 1; feed_treat(s, k)
func feed_treat(s: Steed, k: String) -> void: s.D.food = minf(100.0, s.D.food + 4.0); Sound.play("eat", s.position + Vector3.UP, 0.0); s.h.anim.mouth = .6; var n := done_today(s, "treat"); did(s, "treat"); fond(s, 1.2 if n < 3 else .2); main.hud.note("%s liked the %s" % [s.D.name, FEED[k][0].to_lower()], ""); main.tale.step("treat", s)
func pat(s: Steed) -> void:
	if pl.mode == "ride": pl.pat_t = 1.4
	else: pl.stroke(s)
	var n := done_today(s, "pat"); did(s, "pat"); Sound.play("pat", s.position + Vector3.UP * 1.4, -4.0); if randf() < .4: Sound.play("nicker", s.position + Vector3.UP * 1.6, -6.0)
	fond(s, .6 if n < 6 else .05)
func muck(s: Steed) -> void: await job("dig", 3.6, "straw"); s.D.bed = 100.0; did(s, "muck"); fond(s, .4); main.hud.note("Fresh straw", ""); main.tale.step("muck", s)
func lead(s: Steed) -> void:
	if pl.hold != "": pl.put_down()
	if s.D.look.tack.head == "none": var t: Dictionary = s.D.look.tack; t.head = "halter"; s.h.tack.wear(t)
	if pl.led and pl.led != s: let_go()
	s.ghost = false; pl.led = s; pl.lead_side = 1.0 if (pl.global_transform.affine_inverse() * (s.position + s.fwd() * .5 * s.size())).x > -.15 else -1.0; s.busy = "led"; Sound.play("leather", s.position + Vector3.UP, -8.0)
func let_go() -> void: if pl.led: var s := pl.led; pl.led = null; var st: Dictionary = s.get_meta("stall", {}); s.busy = "stall" if st.size() and s.position.distance_to(st.at) < 2.2 else "wait"; s.set_meta("t", 4.0)
func tack_up(s: Steed) -> void:
	var t: Dictionary = s.D.look.get("tack", {}); var keep := s.D.get("gear", {}) as Dictionary; var g: Dictionary = Tack.fresh(); g.merge(keep, true); if t.has("set"): g = t
	if g.saddle == "none": g.saddle = "english"
	if g.head != "bridle": g.head = "bridle"
	s.D.look.tack = g; s.h.look.tack = g; s.h.tack.wear(g)
func ride(s: Steed) -> void:
	if s.D.look.age < .68 or pl.mode != "foot": return
	if pl.led != s: let_go()
	if not ready(s): tack_up(s); Sound.play("saddle", s.position + Vector3.UP, 0.0)
	Game.S.on = Game.S.horses.find(s.D); pl.led = null; pl.get_on(s); main.tale.step("ride", s)
func whistle() -> void:
	Sound.play("whistle", pl.position + Vector3.UP * 1.5, 0.0); pl.who.anim.play("wave", 1.3); var s: Steed = herd.get(Game.horse().get("id", -1)); if s == null or s.D.look.age < .6: return
	if s.position.distance_to(pl.position) < 3.0 or s.busy == "led": return
	if s.busy == "stall": var st: Dictionary = s.get_meta("stall"); w.places.door(st, true); s.put(w.places.at(st.front.x, st.front.z), atan2(-(pl.position.x - st.front.x), -(pl.position.z - st.front.z)))
	s.busy = "come"; s.set_meta("t", 0.0); s.set_meta("was", s.position); Sound.play("neigh", s.position + Vector3.UP * 1.6, 2.0, 1.0 / s.size(), 20.0)
func train(s: Steed, k: String, n: float) -> void: var v: float = s.D.skill[k]; s.D.skill[k] = minf(100.0, v + n * (1.0 - v / 112.0) * (.7 + s.D.bond * .006))
var turned := 0.0
func ride_(s: Steed, dt: float) -> void:
	if s.speed > 8.5: train(s, "speed", dt * .03); train(s, "stamina", dt * .03)
	elif s.speed > 5.0: train(s, "stamina", dt * .03)
	if s.speed > 3.0 and absf(s.flat_) > .5: train(s, "agility", dt * .05)
	if s.speed > 1.0: Game.S.rode += s.speed * dt; s.D.bond = minf(100.0, s.D.bond + dt * .012); s.D.joy = minf(100.0, s.D.joy + dt * .08)
	if fmod(main.clock, 5.0) < dt: s.figure()

# --- grooming: the brush follows the stick, over her or him ----------------------------------------
func groom(s: Steed) -> void:
	if taken: return
	pl.put_down(); let_go(); taken = true; s.busy = "held"; s.graze = 0.0; var left := pl.position.distance_to(s.position - s.global_basis.x) < pl.position.distance_to(s.position + s.global_basis.x); var sg := -1.0 if left else 1.0; var out := s.global_basis.x.normalized() * sg
	var tool := Make.new(); tool.box(Vector3(0, .02, 0), Vector3(.085, .035, .19), Make.WOOD, Color(.55, .33, .20)); tool.box(Vector3(0, -.012, 0), Vector3(.078, .03, .18), Make.STRAW, Color(.72, .58, .36)); tool.box(Vector3(0, .045, 0), Vector3(.03, .012, .15), Make.CLOTH, Color(.86, .36, .50)); brush = Node3D.new(); add_child(brush); tool.done(brush); var z := 0.0; var a := .55; var clean: float = s.D.clean; var spots := []; var J := s.size(); var r := RandomNumberGenerator.new(); r.randomize()
	for i in 9: spots.append([r.randf_range(-.72, .62), r.randf_range(.12, 1.25), 1.0])
	pl.skip_ = s; pl.mode = "still"; var t := 0.0; var strokes := 0.0; var still := 0.0; var end := 0.0; s.h.anim.ears = Vector2(-.1, .3); main.hud.say_hint("{move} brush, long calm strokes    {alt} done", 30.0); var cz := 0.0; var over_ := main.hud.panel as Control; over_.set_meta("groom", spots)
	while taken:
		await get_tree().process_frame; var dt := get_process_delta_time(); t += dt; var mv: Vector2 = main.ctl.move(); if main.menu.is_open(): continue
		if Game.testing: var goal: Array = [0, .6, 0]; for q in spots: if q[2] > 0.0: goal = q; break
		z = clampf(z + mv.x * sg * -1.0 * dt * 1.7, -.85, .72); a = clampf(a + mv.y * dt * 2.0, .02, 1.5); var fast := mv.length(); cz = lerpf(cz, z * .5, 1.0 - exp(-dt * 3.0))
		# a point on the barrel of the horse: round in section, a little narrower at the ends
		var hh := s.h; var by: float = hh.back_y(z / 1.0) if absf(z) < .5 else hh.back_y(clampf(z, -.5, .5)) - (absf(z) - .5) * .06; var wd := .30 * (1.0 - .10 * absf(z)); var hg := .34; var loc := Vector3(sin(a) * wd * sg, by - hg + cos(a) * hg, z); var at := hh.global_transform * loc; var nm := (hh.global_basis * Vector3(sin(a) * sg, cos(a), 0)).normalized()
		brush.global_transform = Transform3D(Basis(nm.cross(hh.global_basis.z.normalized()).normalized() * -sg, nm, hh.global_basis.z.normalized()).orthonormalized(), at + nm * .035)
		pl.position = s.position + out * (.88 * J) + hh.global_basis.z.normalized() * (z + .12); pl.position.y = w.level(pl.position.x, pl.position.z); pl.yaw = atan2(out.x, out.z); pl.who.anim.hand_r = pl.global_transform.affine_inverse() * (at + nm * .07); pl.who.anim.hand_w = Vector2(0, 1); pl.who.anim.look_at_pitch = -.2
		if fast > .2:
			strokes += dt * fast; if fmod(strokes, .55) < dt * fast: Sound.play("brush", at, -8.0); main.ctl.hum(.12, .0, .16)
			for q in spots:
				if q[2] <= 0.0 or absf(q[0] - z) > .17 or absf(q[1] - a) > .30: continue
				q[2] -= dt * fast * 2.6; if q[2] <= 0.0: Fx.burst("puff", at, nm, .5, Color(.6, .5, .4)); Sound.step("chime", spots.filter(func(x): return x[2] <= 0.0).size(), -10.0)
		var left_ := spots.filter(func(x): return x[2] > 0.0).size(); s.D.clean = maxf(s.D.clean, lerpf(clean, 100.0, 1.0 - left_ / 9.0)); show_dirt(s); s.drive(dt, Vector2.ZERO)
		main.hud.set_meta("dust", spots.map(func(q): var lo := Vector3(sin(q[1]) * .31 * sg, hh.back_y(clampf(q[0], -.5, .5)) - .34 + cos(q[1]) * .35, q[0]); return [hh.global_transform * lo, q[2]]))
		main.cam.held = func(c: Camera3D, _d: float): var o := s.position + Vector3(0, 1.12 * J, 0) + hh.global_basis.z.normalized() * cz; c.fov = 74.0; var to := o + out * 1.48 * J + hh.global_basis.z.normalized() * .78 + Vector3(0, .74, 0); c.look_at_from_position(c.global_position.lerp(to, 1.0 - exp(-dt * 7.0)), o)
		if left_ == 0: end += dt
		if end > 1.0 or main.ctl.hit("alt") or (Game.testing and t > 1.0): break
	var got := spots.filter(func(x): return x[2] <= 0.0).size(); if Game.testing: got = 9; s.D.clean = 100.0
	taken = false; main.cam.held = Callable(); main.cam.idle = 0.0; brush.queue_free(); pl.who.anim.hand_w = Vector2.ZERO; pl.mode = "foot"; pl.skip_ = null; main.hud.remove_meta("dust"); main.hud.drop_hints(); s.busy = "stall" if s.has_meta("stall") and s.position.distance_to(s.get_meta("stall").at) < 2.6 else "wait"
	if got > 5: did(s, "groom"); fond(s, 2.0); main.hud.note("%s shines" % s.D.name if got == 9 else "Much better", ""); Fx.burst("shine", s.position + Vector3(0, 1.3, 0)); main.tale.step("groom", s)

# --- night and morning --------------------------------------------------------------------
func _doze() -> void: main.hud.note("So late…", ""); sleep()
func sleep() -> void:
	if moving: return
	moving = true; pl.frozen = true; await main.hud.fade(1.0, .7).finished; pl.settle(); pl.stand()
	pl.put_down(); let_go(); var S: Dictionary = Game.S; var h: float = 24.0 - S.hour + 7.0; for i in 4: _needs(h / 4.0, .55)
	var news := []; S.day += 1; S.hour = 7.0; rain = 0.0; rain_to = 0.0; rain_for = 120.0
	for s: Steed in herd.values():
		var D := s.D; D.days += 1; var care: float = (minf(D.food + 25.0, 100.0) + minf(D.water + 25.0, 100.0) + D.clean + minf(D.bed + 20.0, 100.0) + D.joy) / 500.0; D.fit = 100.0; D.bond = clampf(D.bond + (care - .35) * 5.0, 0, 100)
		if "Stable hand" in S.farm or "hand" in S.farm: D.food = maxf(D.food, 85.0); D.water = maxf(D.water, 90.0); D.bed = maxf(D.bed, 85.0)
		if D.look.age < 1.0: var was: float = D.look.age; D.look.age = minf(1.0, was + .055 + .06 * care); D.grow = D.look.age; s.h.setup(D.look); s.figure(); var n := stage(D.look.age); if n != stage(was): news.append("%s is %s now" % [D.name, {"foal": "a foal", "weanling": "a weanling", "yearling": "a yearling", "young horse": "big enough to ride", "grown": "fully grown"}[n]])
		home(s); show_dirt(s)
	if "oathouse" in S.farm: S.stock.hay += 5; S.stock.oats += 3; news.append("fresh hay is in")
	Game.S.on = clampi(S.on, 0, S.horses.size() - 1) if S.horses.size() else -1; pl.put(w.places.at(-26.5, -18), -PI * .5); main.cam.snap(); w.set_time(7.0, 0.0); main.remember(); Game.dirty = true; Game.save_game(); await get_tree().create_timer(.6).timeout; Sound.play("rooster", Vector3.INF, -6.0); main.hud.fade(0.0, 1.2); pl.frozen = false; moving = false; main.hud.title("Day %d" % S.day, "    ".join(news), 2.6); dog.put(w.places.at(-24.4, -15.0), PI * .5)
	var b := _born(); if b.size(): main.tale.born(b)
	else: main.tale.step("sleep")
static func stage(a: float) -> String: return "foal" if a < .22 else "weanling" if a < .45 else "yearling" if a < .68 else "young horse" if a < 1.0 else "grown"
## to another place, by the road, in no time
func travel(where: String) -> void:
	if moving or main.contest: return
	moving = true; main.menu.close(true); await main.hud.fade(1.0, .5).finished; arrive(where); main.hud.fade(0.0, .8); moving = false
const DOORS := {"yard": [-4.0, 14.0, 0.0], "show": [328.0, -46.0, 0.0], "race": [-378.0, 282.0, PI], "stud": [268.0, 326.0, -PI * .5], "glade": [-330.0, -538.0, 0.0], "round": [86.0, 60.0, -PI * .5], "arena": [42.0, 38.0, PI]}
func arrive(where: String) -> void:
	pl.settle(); var d: Array = DOORS[where]; var p := w.places.at(d[0], d[1]); var far := pl.at().distance_to(p); Game.S.hour = minf(23.5, Game.S.hour + far / 900.0)
	if pl.mode == "ride": pl.steed.put(p, d[2]); pl.position = p
	else: pl.put(p, d[2]); if pl.led: pl.led.put(w.places.at(d[0] + 1.6, d[1] + 1.0), d[2])
	main.cam.snap(); main.here = "?"; dog.heel()
func mirror(c: Camera3D, dt: float) -> void:
	pl.who.anim.calm = .82; pl.who.anim.smile = .45
	# the right stick turns her round, and comes nearer
	var st := Vector2(Input.get_joy_axis(main.ctl.device, JOY_AXIS_RIGHT_X), Input.get_joy_axis(main.ctl.device, JOY_AXIS_RIGHT_Y)) if main.ctl.pad and main.menu.page == "you" else Vector2.ZERO; if absf(st.x) > .18: turn += st.x * dt * 2.6
	if absf(st.y) > .25: nearer = clampf(nearer - st.y * dt * .9, -.5, .35)
	if pl.who.get_parent() == pl: pl.who.rotation.y = lerp_angle(pl.who.rotation.y, turn, 1.0 - exp(-dt * 10.0))
	var k: float = clampf(main.menu.close_up + nearer, 0.0, 1.15) if main.menu else 0.0; mk = lerpf(mk, k, 1.0 - exp(-dt * 5.0)); var o := pl.position; var hd: float = (pl.who.J[Person.idx.head].y + .075) * pl.who.tall; var far := lerpf(4.2, 2.1, minf(mk, 1.0)); var tall_ := lerpf(2.45, .50, mk); c.fov = rad_to_deg(2.0 * atan(tall_ * .5 / far))
	var at := o + Vector3(0, lerpf(1.0, hd, smoothstep(0.0, .8, mk)), 0); var f := Vector3(-sin(pl.yaw), 0, -cos(pl.yaw)); var side := f.cross(Vector3.UP); c.look_at_from_position(at + f * far + Vector3(0, .04 + .1 * (1.0 - mk), 0) + side * .12, at + side * tall_ * .46)
var turn := 0.0
const PORTRAIT := 9.4                # the light she is looked at in
var nearer := 0.0
var mk := 0.0

# --- shows, foals and the tack room -------------------------------------------------------------------
func enter(k: String, l: int, practice := false) -> void:
	if main.contest: return
	crowd_busy(true); var c = Contest.new(main, k, l); c.practice = practice; c.bot = Game.has("bot"); main.contest = c; main.add_child(c); c.begin()
func make_foals() -> void:
	if foals.size(): return
	var r := RandomNumberGenerator.new(); r.seed = 900 + int(Game.S.jobs.get("foalset", 0)) * 13; var st: Array = w.places.stalls.stud; var bs := ["larkmead", "thistle", "desert", "thoroughbred", "spotted", "cob", "golden", "stock", "shire"]; var uni: bool = str(Game.S.name).strip_edges().to_lower() == "unicorn" and not Game.S.jobs.has("unifoal")
	for i in st.size():
		var grown := i >= 7; var b: String = bs[(i + int(Game.S.jobs.get("foalset", 0)) * 2) % bs.size()]; var l := Horse.random(r, b); l.age = 1.0 if grown else .05; l.tack = Tack.bare(); if i == 6 and uni: l = Tale.unicorn_look(.05)
		var s := Steed.new(w, l); add_child(s); s.put(st[i].at, st[i].turn); s.busy = "stall"; s.mute = i % 3 != 0; var q: Array = Coats.BREEDS[l.breed].stats; var sum := 0; for x in q: sum += x
		foals.append([s, st[i], (sum - 24) * 45 + (900 if grown else 150), i])
func foal_view(c: Camera3D, dt: float) -> void:
	if foals.is_empty(): return
	var f: Array = foals[clampi(main.menu.remember.get("foal", 0), 0, foals.size() - 1)]; var s: Steed = f[0]; var st: Dictionary = f[1]; var small: bool = s.h.look.age < .5; var o := s.position + Vector3(0, .85 if small else 1.35, 0); var to: Vector3 = st.front - st.at; to.y = 0; to = to.normalized(); var p := s.position + to * (2.5 if small else 3.3) + Vector3(0, 1.35 if small else 1.8, 0); w.places.door(st, true); s.graze = 0.0; s.h.anim.ears = Vector2(1, 1); var want := atan2(-to.x, -to.z) + .75; s.yaw = lerp_angle(s.yaw, want, 1.0 - exp(-dt * 2.0)); s.rotation.y = s.yaw
	var side := to.cross(Vector3.UP); c.fov = 48; c.look_at_from_position(c.global_position.lerp(p, 1.0 - exp(-dt * 5.0)) if c.global_position.distance_to(p) < 14.0 else p, o - side * (-.55 if small else -.75)); w.indoors = 1.0
func adopt(i: int, price: int) -> void:
	if price > 0 and not Game.pay(price): return
	var f: Array = foals[i]; var s: Steed = f[0]; var l: Dictionary = s.h.look; if l.horn: Game.S.jobs.unifoal = 1
	var q = Game.add_horse(Words.HORSES[randi() % Words.HORSES.size()], l, l.age); q.bond = 20.0; Sound.play("nicker", s.position + Vector3.UP); s.D = q; s.id = q.id; herd[q.id] = s; foals.remove_at(i); s.set_meta("fresh", true); main.menu.remember.foal = 0; main.menu.naming = q; main.menu.stack.clear(); main.menu.page = ""; seen_ = s; main.menu.open("name")
var seen_: Steed
## it has a name now: home, all together
func named(q: Dictionary) -> void:
	var s: Steed = herd[q.id]; var st: Dictionary = s.get_meta("stall", {}); if st.has("plate"): st.plate.text = q.name
	if not s.has_meta("fresh"): return
	s.remove_meta("fresh"); moving = true; var first: bool = main.tale.n == 5; if first: main.tale.n = 6
	await main.hud.fade(1.0, .6).finished; pl.settle(); let_go(); if pl.steed: var h := pl.steed; pl.stand(); home(h)
	else: for o: Steed in herd.values(): if o.busy in ["wait", "come"]: home(o)
	home(s); var a: Dictionary = s.get_meta("stall"); pl.put(w.places.at(a.front.x, a.front.z), atan2(-(a.at.x - a.front.x), -(a.at.z - a.front.z))); main.cam.snap(); main.here = "?"; main.hud.fade(0.0, 1.0); moving = false
	if first: await main.wait(.8); await main.tale.say("gran", ["Oh, look at those legs! Well chosen, love. {foal}. It suits.", "Welcome to Larkmead, little one. Fetch something from the feed room, will you?"])
var out: Steed
func bring_out(id := -1) -> void:
	if out and id < 0: return
	var s: Steed = herd.get(id if id > 0 else Game.horse().get("id", 1)); if s == null or s == pl.steed: s = null if s == null else s
	if s == null: return
	out = s; was_ = [s.position, s.yaw, s.busy]; s.graze = 0.0; if s != pl.steed: s.busy = "held"; s.put(w.places.at(2, 22), PI * .5)
var was_ := []
func put_back() -> void:
	if out: if out != pl.steed: out.put(was_[0], was_[1]); out.busy = was_[2]
	out = null
func horse_view(c: Camera3D, _dt: float) -> void:
	var s: Steed = out if out else seen_ if seen_ else herd.get(Game.horse().get("id", 1)); if s == null: return
	var J := s.size(); var o := s.position + Vector3(0, 1.1 * J, 0); var f := s.fwd(); var r := f.cross(Vector3.UP); var a := (r + f * .45).normalized(); var p := o + a * 4.6 * J + Vector3(0, .5, 0); c.fov = 46; var sd := a.cross(Vector3.UP); c.look_at_from_position(p, o + sd * 1.25 * J)
