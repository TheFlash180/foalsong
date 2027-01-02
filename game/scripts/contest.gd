class_name Contest
extends Node3D
## One class at a show, from the bell to the rosette. A course is a list of steps; each step knows when it is done and what it costs to do it badly.
const LEVELS := ["Village", "County", "National", "Continental", "World"]
const KINDS := {
	"jump": {name = "Show jumping", at = "show", sort = "low", say = "Over the coloured poles, in order, inside the time. Four faults for every pole down.", tip = "Press {jump} when the gold line turns green"},
	"cross": {name = "Cross-country", at = "show", sort = "low", say = "Logs, hedges, ditches and water, out in the open. Be brave, but not late.", tip = "{go} to gallop between the fences, ease off before them"},
	"race": {name = "Flat race", at = "race", sort = "rank", say = "Once round, flat out, seven others beside you. Save some breath for the straight.", tip = "Hold {go} half way to save breath, all the way for the finish"},
	"chase": {name = "Steeplechase", at = "race", sort = "rank", say = "A race with hedges in it. A good jump gains a length, a bad one costs three.", tip = "{jump} for each hedge, {go} for everything else"},
	"barrels": {name = "Barrel racing", at = "show", sort = "time", say = "Three barrels, a clover leaf, and home as fast as you can.", tip = "{slow} into the turn, {go} out of it"},
	"poles": {name = "Pole bending", at = "show", sort = "time", say = "Down the line, weave up, weave back, and run for home.", tip = "Look at the next pole, not at this one"},
	"flags": {name = "Flag race", at = "show", sort = "time", say = "Fetch the flags one by one from the far barrel. Quick feet and quick hands.", tip = "{use} to take a flag, {use} again to put it in"},
	"dressage": {name = "Dressage", at = "show", sort = "score", say = "Ride the figures on the line, in the pace it asks for, as if it were easy.", tip = "Follow the ribbon. Its colour is the pace: blue walk, green trot, gold canter"},
	"reining": {name = "Reining", at = "show", sort = "score", say = "Fast circles, slow circles, spins, and a slide to finish.", tip = "Follow the ribbon and do what the words say"},
	"trail": {name = "Obstacle trail", at = "show", sort = "score", say = "A gate, a bridge, poles, a narrow lane to back out of. No hurry, no mistakes.", tip = "Slowly. {slow} and {move} back to step backwards"},
	"rings": {name = "Ring riding", at = "show", sort = "score", say = "At a canter down the lane, and take the rings on your lance.", tip = "Press {use} when the two circles meet"},
	"archery": {name = "Mounted archery", at = "show", sort = "score", say = "An arrow at every target, at a canter, with no hands on the reins.", tip = "Press {use} when the two circles meet"},
	"high": {name = "Puissance", at = "show", sort = "score", say = "One wall. It gets higher every time.", tip = "A steady canter, and jump when the line turns green"},
	"endurance": {name = "Endurance ride", at = "show", sort = "time", say = "The long road round the whole valley. The horse decides how fast.", tip = "A trot or a slow canter wins this, not a gallop"},
	"hand": {name = "In-hand showing", at = "show", sort = "score", foal = true, say = "For the young ones: a clean coat, a nice trot, and standing still when it counts.", tip = "Walk, then run where the ribbon is green. Stand still at the marks"},
}
const FEE := [5, 20, 60, 150, 400]
const PRIZE := [40, 130, 380, 950, 2600]
var main: Node
var w: World
var pl: Player
var ctl: Controls
var s: Steed
var kind := "jump"
var level := 0
var K: Dictionary
var steps := []
var i := 0
var time := 0.0
var limit := 0.0
var faults := 0.0
var score := 100.0
var phase := "build"             # build, ready, run, done
var count := 0.0
var rivals := []
var medal := 0
var text := ""
var sub := ""
var lines := []
var best_new := false
var refused := 0
var C := Vector2(420, -180)
var ready_at := [Vector2.ZERO, 0.0]
var band: MeshInstance3D
var ribbon: MeshInstance3D
var path := PackedVector2Array()
var gaits := PackedByteArray()
var fee_paid := false
var practice := false
var bot := false
var was_h := 0.0
var things: Array[Node] = []
var watch := []                  # [text, until]
var hour_ := 11.0
var place_ := 0
var top_speed := 0.0
var r := RandomNumberGenerator.new()

func _init(m: Node, k: String, l: int) -> void: main = m; w = Game.world; pl = m.pl; ctl = m.ctl; kind = k; level = l; K = KINDS[k]; r.seed = hash(k) + l * 77
func hour() -> float: return hour_
func tune() -> String: return "race" if kind in ["race", "chase", "barrels", "poles", "flags", "cross"] else "dressage" if kind in ["dressage", "reining", "high", "hand"] else "show_ride"
## a golden arrow over the next thing to ride to: seen over the rider's head, and from far
var beacon: MeshInstance3D
func _beacon(dt: float) -> void:
	if beacon == null:
		beacon = MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = .42; c.bottom_radius = .0; c.height = .72; c.radial_segments = 4; c.rings = 1; beacon.mesh = c; var m := StandardMaterial3D.new(); m.albedo_color = Color(1.0, .74, .20); m.emission_enabled = true; m.emission = Color(1.0, .62, .12); m.emission_energy_multiplier = .75; m.roughness = .35; m.metallic = .2; beacon.material_override = m; beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(beacon); beacon.visible = false
	var st: Dictionary = steps[i] if i < steps.size() and phase in ["ready", "run"] else {}
	if not st.has("at") or kind in ["race", "chase", "dressage", "hand", "reining"]: beacon.visible = false; return
	var a: Vector2 = st.at; var g: Vector3 = w.places.at(a.x, a.y, st.get("up", 2.2)); var d := g.distance_to(pl.at()); beacon.visible = d > 3.5; var k := clampf(d / 20.0, .75, 3.6)
	var to := g + Vector3(0, .75 + k * .55 + d * .035 + .16 * sin(main.clock * 3.6), 0); beacon.position = to if beacon.position.distance_to(to) > 60.0 or not beacon.has_meta("on") else beacon.position.lerp(to, 1.0 - exp(-dt * 9.0)); beacon.set_meta("on", true); beacon.scale = Vector3.ONE * k; beacon.rotation.y += dt * 1.8
func goals() -> Array:
	var o := []; if phase in ["done", "honour"] or i >= steps.size() or kind in ["race", "chase"]: return o      # on a racecourse the rails show the way
	for q in 2: if i + q < steps.size() and steps[i + q].has("at") and not (q == 1 and kind in ["dressage", "reining", "hand", "rings", "archery"]): var a: Vector2 = steps[i + q].at; o.append({"at": w.places.at(a.x, a.y, steps[i + q].get("up", 2.2)), "col": Ui.GOLD if q == 0 else Color(Ui.PALE, .55), "fill": q == 0})
	return o
func note(t: String, secs := 1.6) -> void: watch = [t, main.clock + secs]

func begin() -> void:
	pl.frozen = true; main.life.moving = true; await main.hud.fade(1.0, .4).finished
	s = main.life.herd[Game.horse().id]; if K.get("foal", false): s = main.life.herd[main.life.get_meta("foal")]
	pl.settle(); main.life.let_go(); if pl.steed and (pl.steed != s or K.get("foal", false)): var o := pl.steed; pl.stand(); main.life.home(o)
	if K.get("foal", false): pl.put_down()
	else:
		if not main.life.ready(s): main.life.tack_up(s)
		if pl.mode != "ride": pl.put_down(); pl.sit(s)
	s.figure(); s.breath = 100.0; s.spent = false; s.busy = ""; call("_make_" + kind); s.landed.connect(_landed); s.refused.connect(_refuse); _start_place(); main.cam.tight = 1.0; if main.life.folk.size(): for f in main.life.folk.values(): f.visible = false
	main.here = "?"; band = _band(); add_child(band); main.hud.drop_hints(); await get_tree().process_frame; await get_tree().process_frame; main.life.moving = false; main.hud.fade(0.0, .7); phase = "ready"; count = 3.6 if not Game.testing else .2; main.hud.say_hint(K.tip, 8.0); note(LEVELS[level] + "  ·  " + K.name, 2.4); main.retune()
func _start_place() -> void:
	var a: Vector2 = ready_at[0]; var p := w.places.at(a.x, a.y)
	if K.get("foal", false): pl.put(p, ready_at[1]); s.put(w.places.at(a.x + 1.4, a.y + 1.0), ready_at[1]); main.life.lead(s)
	else: s.put(p, ready_at[1]); pl.position = p
	main.cam.zoom = 1.0; main.cam.snap()
func leave(at_once := false) -> void:
	if phase == "build": return      # not here yet: nothing to leave
	s.landed.disconnect(_landed); s.refused.disconnect(_refuse); s.top_k = 1.0; main.cam.tight = 0.0; main.cam.lead = Vector3.ZERO; pl.frozen = false; main.contest = null
	# the lap of honour may be left from the pause menu: she gets her own legs and eyes back whichever way it ends
	pl.set_process(true); s.ghost = false; pl.who.anim.cheer = 0.0; if hon > 0.0: main.cam.held = Callable()
	ctl.fake.clear(); for f in main.life.folk.values(): f.visible = true
	main.life.crowd_busy(false)
	if not at_once: main.life.arrive(K.at)
	main.hud.drop_hints(); queue_free()

# --- every frame ---------------------------------------------------------------------
func _process(dt: float) -> void:
	if phase == "build" or main.menu.is_open() or get_tree().paused: return
	_beacon(dt)
	if phase == "honour": _honour(dt); return
	if bot and phase == "run": drive_bot(dt)
	if phase == "ready":
		var c0 := ceili(count); count -= dt; var c1 := ceili(count); if c1 != c0 and c1 in [1, 2, 3]: Sound.play("count", Vector3.INF, -6.0)
		if kind in ["race", "chase"]: for q in rivals: q.s.drive(dt, Vector2.ZERO)
		if count <= 0.0: phase = "run"; pl.frozen = false; Sound.play("bell", Vector3.INF, 0.0); note("Go!", 1.0)
		return
	if phase != "run": for q in rivals: _rival(q, dt)
	if phase != "run": return
	time += dt; top_speed = maxf(top_speed, s.speed); var st: Dictionary = steps[i] if i < steps.size() else {}
	if st.size(): if call("_s_" + st.t, st, dt): i += 1; if i >= steps.size(): finish(); return
	for q in rivals: _rival(q, dt)
	if kind in ["race", "chase"]: _placing()
	if limit > 0.0 and time > limit * 2.6 + 20.0: finish(true)
	_help(dt)
	was = s.position
	if s.speed < .15 and stuck_t < 99.0: stuck_t += dt
	else: stuck_t = 0.0
var was := Vector3.ZERO
var stuck_t := 0.0
func _help(_dt: float) -> void:
	main.cam.lead = Vector3.ZERO; band.visible = false; if i >= steps.size(): return
	var st: Dictionary = steps[i]; if st.has("at"): var a: Vector2 = st.at; main.cam.lead = Vector3(a.x, s.position.y, a.y) if kind in ["jump", "barrels", "poles", "flags", "high", "trail", "cross"] else Vector3.ZERO
	if Game.set_.level_help <= 0.0 or s.air or s.speed < 2.5: return
	var o := Hurdle.ahead(s, 24.0); if o == null: return
	var need := clampf(o.tall - .16, .34, s.scope_() - .16); var half := s.speed * sqrt(2.0 * need / Steed.PULL) + s.speed * .1; var d := o.dist(s) + o.deep * .5 - half; if d > 14.0 or d < -1.4: return
	var p := s.position + s.fwd() * (d + 1.0); band.visible = true; band.position = Vector3(p.x, w.level(p.x, p.z) + .05, p.z); band.rotation.y = s.yaw; var good := absf(d) < .5; band.material_override.albedo_color = Color(.55, 1.0, .5, .95) if good else Color(1.0, .78, .25, .35 + .5 * clampf(1.0 - d / 14.0, 0, 1)); band.scale = Vector3.ONE * (1.25 if good else 1.0)
func _band() -> MeshInstance3D:
	var m := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(2.6, .34); m.mesh = p; var t := StandardMaterial3D.new(); t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; t.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; t.albedo_color = Color(1, .8, .3, .7); m.material_override = t; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visible = false; return m
func _landed(_v: float) -> void:
	if s.quality == 3: note("Perfect", .9); Fx.burst("shine", s.position + Vector3(0, .6, 0), Vector3.UP, .7); main.life.train(s, "jump", .5)
	main.life.train(s, "jump", .3); Game.S.jumped += 1
func _refuse(_o: Hurdle) -> void:
	if i < steps.size() and steps[i].t == "jump" and steps[i].h != _o: note("Not this one", 1.0); return      # in the way, not in the class: no harm done
	refused += 1; faults += 4.0 if kind == "jump" else 20.0; note("Refused", 1.4); Sound.play("ooh", Vector3.INF, -4.0)

# --- the end ---------------------------------------------------------------------------
func finish(gone := false) -> void:
	phase = "done"; band.visible = false; pl.frozen = true; main.cam.tight = .3; call("_judge") if not gone else null; if gone: medal = 0; lines = [["Out of time", ""]]
	Sound.play("bell", Vector3.INF, -2.0); var won := 0; var old: int = Game.medal(kind, level)
	if medal > 0:
		Sound.sting("win"); main.life.crowd_cheer(K.at, 1.6); Sound.play("cheer", Vector3.INF, 0.0); Fx.burst("confetti", s.position + Vector3(0, 3.5, 0)); pl.who.anim.cheer = 1.0; won = int(PRIZE[level] * [0, .45, .7, 1.0][medal]); if old >= medal: won = int(won * .35)
		if not practice: Game.earn(won)
	if medal > 0: Pin.give(s, medal)
	if medal <= 0: Sound.play("clap", Vector3.INF, -3.0); won = 5; Game.earn(5)
	var bk := "%s%d" % [kind, level]; var v: float = time if K.sort in ["time", "rank"] else score if K.sort == "score" else faults * 1000.0 + time; var b: float = Game.S.best.get(bk, -1.0); if not gone and (b < 0.0 or (v < b if K.sort != "score" else v > b)): Game.S.best[bk] = snappedf(v, .01); best_new = b >= 0.0
	if medal > old: var a: Array = Game.S.medals.get(kind, [0, 0, 0, 0, 0]).duplicate(); a[level] = medal; Game.S.medals[kind] = a; Game.changed.emit("medals")
	s.D.wins += 1 if medal == 3 else 0; main.life.fond(s, [.5, 1.5, 2.0, 3.0][medal]); for k in {"jump": ["jump", "agility"], "cross": ["jump", "stamina"], "race": ["speed", "stamina"], "chase": ["speed", "jump"], "barrels": ["agility", "speed"], "poles": ["agility"], "flags": ["agility", "manners"], "dressage": ["manners", "agility"], "reining": ["manners", "agility"], "trail": ["manners"], "rings": ["manners"], "archery": ["manners"], "high": ["jump"], "endurance": ["stamina"], "hand": ["manners"]}[kind]: main.life.train(s, k, 2.6 + medal * .8)
	s.D.fit = maxf(10.0, s.D.fit - 9.0); s.D.clean = maxf(0.0, s.D.clean - 7.0); Game.S.hour = minf(22.5, Game.S.hour + 1.0); Game.dirty = true; Game.save_game(); prize = won; main.tale.step("class", {"kind": kind, "level": level, "medal": medal, "own": s.D.id})
	await get_tree().create_timer(2.6 if not Game.testing else .05).timeout; pl.who.anim.cheer = 0.0; if is_inside_tree() and main.contest == self: main.menu.open("result")
var prize := 0
## once round for everybody who came, with nothing left to do but wave
var hon := 0.0
func honour() -> void:
	main.life.moving = true; await main.hud.fade(1.0, .5).finished; main.life.moving = false; for q in rivals: q.s.visible = false
	for n in get_children(): if n is Hurdle: n.queue_free()
	if ribbon: ribbon.visible = false
	s.ghost = true; s.spent = false; s.breath = 100.0; s.top_k = 1.0; var p := hon_at(0.0); var q := hon_at(.02); s.put(w.places.at(p.x, p.y), look(p, q)); pl.position = s.position; pl.who.anim.cheer = 1.0; pl.set_process(false); hon = .001; main.cam.held = _hon_view; Sound.sting("win"); main.hud.fade(0.0, .6); phase = "honour"; main.hud.title("Lap of honour", "%s and %s" % [Game.S.name, s.D.name], 3.0); main.hud.say_hint("{jump} enough", 5.0)
func hon_at(k: float) -> Vector2:
	if K.at == "race": return oval(start_d + k * 210.0 + 40.0, 0.0)
	var a := PI - k * TAU; return C + Vector2(cos(a) * 33.0, sin(a) * 19.0)
func _hon_view(c: Camera3D, _dt: float) -> void: var f := s.fwd(); var r := f.cross(Vector3.UP); var mid := Vector3(-380, 0, 400) if K.at == "race" else Vector3(C.x, 0, C.y); r *= signf((mid - s.position).dot(r) + .001); var k := clampf(time_h / 13.0, 0, 1); var a := (f * lerpf(1.0, -.15, k) + r * lerpf(.55, 1.0, k)).normalized(); c.fov = 40; c.look_at_from_position(s.position + a * lerpf(6.0, 7.5, k) + Vector3(0, lerpf(1.1, 1.9, k), 0), s.position + Vector3(0, 1.45 * s.size(), 0))
var time_h := 0.0
func _honour(dt: float) -> void:
	time_h += dt; var was_k := fmod(time_h, 1.9); if was_k < dt: Fx.burst("confetti", s.position + Vector3(randf_range(-2, 2), 4.0, randf_range(-2, 2))); main.life.crowd_cheer(K.at, 1.4); if time_h < 9.0: Sound.play("cheer", Vector3.INF, -5.0)
	var a := Vector2(s.position.x, s.position.z); if K.at == "race": hon += dt * s.speed / 210.0
	else: var v := (a - C) / Vector2(33.0, 19.0); hon = fposmod(PI - atan2(v.y, v.x), TAU) / TAU
	s.drive(dt, (hon_at(hon + (.045 if K.at == "race" else .07)) - a).normalized(), .22); pl.position = s.position; if time_h > 13.0 or time_h > .8 and ctl.hit("jump"): phase = "done"; pl.set_process(true); s.ghost = false; pl.who.anim.cheer = 0.0; main.cam.held = Callable(); main.life.moving = true; await main.hud.fade(1.0, .6).finished; main.life.moving = false; leave(); main.hud.fade(0.0, .8); main.tale.after()
func _judge() -> void:
	match K.sort:
		"low":
			var tf := maxf(0.0, ceilf((time - limit) * (.25 if kind == "jump" else .4))); lines = [["Time", "%s   (allowed %s)" % [Ui.clock(time), Ui.clock(limit)]], ["Jumping faults", str(int(faults))], ["Time faults", str(int(tf))]]; faults += tf; var u := [0.0, 4.0, 9.0] if kind == "jump" else [4.0, 14.0, 34.0]; medal = 3 if faults <= u[0] else 2 if faults <= u[1] else 1 if faults <= u[2] else 0
		"time": lines = [["Time", Ui.clock(time - faults)], ["Added", "%d s" % int(faults)]]; time += 0.0; lines.append(["To win", Ui.clock(limit)]); medal = 3 if time <= limit else 2 if time <= limit * 1.12 else 1 if time <= limit * 1.32 else 0
		"score": score = clampf(score, 0, 100); var u: Array = [60.0, 72.0, 84.0]; lines.push_front(["Score", "%.1f of 100" % score]); medal = 3 if score >= u[2] else 2 if score >= u[1] else 1 if score >= u[0] else 0
		"rank": lines = [["Place", "%d of %d" % [place_, rivals.size() + 1]], ["Time", Ui.clock(time)], ["Fastest", "%d km/h" % int(top_speed * 3.6)]]; medal = clampi(4 - place_, 0, 3)

# --- kinds of step ------------------------------------------------------------------------
func _s_jump(st: Dictionary, _dt: float) -> bool:
	var o: Hurdle = st.h
	if st.get("clear", 0) != 0: return true
	# past it without jumping it: it has to be done again
	var q := o.local(s.position); if stuck_t > 6.0 and s.position.distance_to(o.position) < 7.0: _refuse(o); stuck_t = 0.0; if refused >= 3 and not kind in ["chase"]: st.clear = 1; faults += 8.0; for k in o.solid: w.solids.remove(k)
	return false and q.x > 0.0
func _over(_s: Steed, clean: bool, st: Dictionary) -> void:
	if _s != s or phase != "run": return
	if i < steps.size() and steps[i] == st:
		st.clear = 1
		if clean: Sound.play("clap", Vector3.INF, -14.0); main.life.crowd_cheer(K.at, .55); st.good = true
		else:
			if kind in ["jump", "cross", "high"]: faults += 4.0 if kind != "cross" else 8.0; note("Pole down" if kind != "cross" else "Hit it", 1.2)
			if kind == "chase": s.speed *= .55
			ctl.rumble(.4, .7, .2); main.cam.shake = .5; Sound.play("ooh", Vector3.INF, -8.0)
	elif kind == "jump" and st.get("clear", 0) == 0: faults += 4.0; note("Wrong fence: look for the gold mark", 2.0)
## ride between two markers
func _s_gate(st: Dictionary, _dt: float) -> bool:
	var a := Vector2(was.x, was.z) if was != Vector3.ZERO else Vector2(s.position.x, s.position.z); var b := Vector2(s.position.x, s.position.z); var n: Vector2 = st.dir; var u0: float = (a - st.at).dot(n); var u1: float = (b - st.at).dot(n); var v: float = absf((b - st.at).dot(n.orthogonal()))
	if u0 <= 0.0 and u1 > 0.0 and v < st.half: Sound.step("chime", mini(i, 8), -10.0); if st.has("say"): note(st.say); return true
	if u0 <= 0.0 and u1 > 0.0 and v < st.half: return true
	return false
func _s_zone(st: Dictionary, _dt: float) -> bool:
	var ok: bool = Vector2(s.position.x, s.position.z).distance_to(st.at) < st.r; if ok: Sound.step("chime", mini(i, 8), -10.0)
	return ok
## all the way round something
func _s_round(st: Dictionary, _dt: float) -> bool:
	var d := Vector2(s.position.x, s.position.z) - Vector2(st.at); var a := d.angle(); if not st.has("a"): if d.length() < 7.5: st.a = a; st.sum = 0.0; return false
	if not st.has("a"): return false
	var e := wrapf(a - st.a, -PI, PI); st.a = a; if d.length() < 11.0: st.sum += e
	if d.length() < 1.05 * s.size() + .1 and not st.has("hit"): st.hit = true; faults += 5.0; time += 5.0; note("Barrel down: 5 seconds", 1.5); Sound.play("knock", s.position, 2.0); (st.node as Node3D).create_tween().tween_property(st.node, "rotation:x", 1.5, .3)
	if absf(st.sum) > st.get("need", 4.6) and (st.get("turn", 0) == 0 or signf(st.sum) == st.turn): Sound.step("chime", mini(i * 2, 8), -8.0); return true
	return false
## past a pole on the right side
func _s_weave(st: Dictionary, _dt: float) -> bool:
	var u := (Vector2(s.position.x, s.position.z) - Vector2(st.at)).dot(st.dir); var v: float = (Vector2(s.position.x, s.position.z) - Vector2(st.at)).dot(Vector2(st.dir).orthogonal())
	if absf(v) < .55 and absf(u) < .7 and not st.has("hit"): st.hit = true; faults += 5.0; time += 5.0; note("Pole down: 5 seconds", 1.4); Sound.play("knock", s.position, 1.0); (st.node as Node3D).create_tween().tween_property(st.node, "rotation:x", 1.5, .4)
	if u > 0.0:
		if signf(v) == st.side and absf(v) < 6.0: Sound.step("chime", i % 8, -12.0)
		else: faults += 5.0; time += 5.0; note("Wrong side: 5 seconds", 1.4)
	return u > 0.0
## stop here, and stand
func _s_halt(st: Dictionary, dt: float) -> bool:
	var d := Vector2(s.position.x, s.position.z).distance_to(st.at); text = st.get("say", "Halt here"); if d < st.r and absf(s.speed) < .25: st.sec = st.get("sec", 0.0) + dt; if st.sec > st.hold: Sound.step("chime", 4, -8.0); text = ""; score -= clampf(d - .6, 0, 2) * 1.5; return true
	else: if st.get("sec", 0.0) > .3: score -= dt * 3.0
	return false
## a press of the button, here
func _s_do(st: Dictionary, _dt: float) -> bool:
	var d := Vector2(s.position.x, s.position.z).distance_to(st.at); text = ""
	if d < st.r: text = st.say; main.hud.prompt("use", st.say); if ctl.hit("use") and s.speed < st.get("slow", 99.0): Sound.play("flag", s.position, 0.0); if st.has("f"): st.f.call(); return true
	if d < st.r: return false
	return false
## backwards out of it
func _s_backup(st: Dictionary, _dt: float) -> bool:
	text = "Step back"; if s.speed < -.2: st.far = st.get("far", 0.0) - s.speed * get_process_delta_time()
	if st.get("far", 0.0) > st.need: text = ""; Sound.step("chime", 5, -8.0); return true
	return false
func _s_turn(st: Dictionary, _dt: float) -> bool:
	text = st.say; if not st.has("y"): st.y = s.yaw; st.sum = 0.0
	if ctl.held("trick") or bot: s.spin_t = .15 * st.get("way", 1.0); if st.get("way", 1.0) < 0.0: s.yaw -= 0.0
	st.sum += wrapf(s.yaw - st.y, -PI, PI); st.y = s.yaw; var turns: float = absf(st.sum) / TAU; sub = "%.1f of %d" % [turns, st.need]
	if turns >= st.need - .12 and not ctl.held("trick") or turns > st.need + .5: var off := absf(turns - st.need); score -= clampf(off - .12, 0, .5) * 20.0; note("Lovely" if off < .15 else "A little far" if turns > st.need else "", 1.0); text = ""; sub = ""; s.spin_t = 0.0; return true
	return false
func _s_slide(st: Dictionary, _dt: float) -> bool:
	text = st.say; var u := (Vector2(s.position.x, s.position.z) - Vector2(st.at)).dot(st.dir)
	if u > -7.0 and s.speed > 4.0: if ctl.strength("slow") > .4: s.speed = maxf(0.0, s.speed - _dt * 9.0); if fmod(main.clock, .06) < _dt: Fx.burst("dust", s.position - s.fwd() * .8, -s.fwd() + Vector3.UP * .5, .8, s.dust())
	if u > -8.0 and s.speed < .4: var off := absf(u); score -= clampf(off - 2.0, 0, 6) * 1.6; note("What a stop!" if off < 2.0 else "Stopped", 1.0); text = ""; return true
	if u > 12.0: score -= 10.0; text = ""; return true
	return false
## along the ribbon: how near to it, and in the right pace
const PACES := ["", "Walk", "Trot", "Canter", "Gallop"]
const PACE_COL := [Color(1, 1, 1), Color(.45, .68, 1.0), Color(.50, .92, .52), Color(1.0, .78, .30), Color(1.0, .45, .42)]
func _s_path(st: Dictionary, dt: float) -> bool:
	var p := Vector2(s.position.x, s.position.z) if not K.get("foal", false) else Vector2(pl.position.x, pl.position.z); var at: int = st.get("k", st.a); var best := 1e9; var bk := at
	for q in range(at, mini(at + 14, st.b + 1)): var d := path[q].distance_to(p); if d < best: best = d; bk = q
	st.k = bk; var g := int(gaits[bk]); var now := s.h.anim.gait; text = PACES[g]; var wrong := 0.0
	if now != g: wrong = 1.0 if absi(now - g) > 1 else .55
	off_t = off_t + dt if wrong > 0.0 else 0.0; var ok := best < 1.1 and wrong == 0.0; sum_t += dt; good_t += dt * clampf(1.0 - maxf(0.0, best - .55) / 3.0, 0, 1) * (1.0 if off_t < 1.1 else 1.0 - wrong); sub = ("Lovely" if ok else "Back to the line" if best > 1.6 else "Slower" if now > g else "Faster" if now < g else "")
	_paint_ribbon(bk); return bk >= st.b - 1
var off_t := 0.0
var sum_t := 0.0
var good_t := 0.0
## the finish of a race
func _s_run(st: Dictionary, _dt: float) -> bool: dist = _along(s, dist_mem); return dist >= st.far
var dist := 0.0
var dist_mem := {"lap": 0, "s": -1.0}
## a target that has to be caught at the right moment
func _s_catch(st: Dictionary, _dt: float) -> bool:
	var u := (Vector2(s.position.x, s.position.z) - Vector2(st.at)).dot(st.dir); var v: float = absf((Vector2(s.position.x, s.position.z) - Vector2(st.at)).dot(Vector2(st.dir).orthogonal()))
	st.u = u
	if u > -9.0 and u < 1.2 and ctl.hit("use"):
		var err := absf(u + st.lead); var slow_ := s.speed < 4.6; var got = err < st.wide and v < 2.2 and not slow_; st.got = got; good_t += 1.0 if got else 0.0; if got: good_q += clampf(1.0 - err / st.wide, 0, 1)
		note(("Bullseye" if err < st.wide * .35 else "Got it") if got else "Too slow: canter" if slow_ else "Missed", .8); Sound.play("ring" if got and kind == "rings" else "arrow", s.position, 2.0); if got: _caught(st)
		if kind == "archery": _arrow(st, got)
		pl.who.anim.lunge = 1.0; get_tree().create_timer(.35).timeout.connect(func(): pl.who.anim.lunge = 0.0); return true
	if u > 1.2: note("Missed", .6); return true
	return false
var good_q := 0.0
func _caught(st: Dictionary) -> void: var n: Node3D = st.node; if kind == "rings": n.visible = false; Fx.burst("shine", n.global_position, Vector3.UP, .5)
func _struck(a: Node3D, to: Vector3, got: bool) -> void:
	if got: Sound.play("thud", to, 0.0)
	else: a.queue_free()
func _arrow(st: Dictionary, got: bool) -> void:
	var a := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = .012; c.bottom_radius = .012; c.height = .75; a.mesh = c; var m := StandardMaterial3D.new(); m.albedo_color = Color(.9, .8, .6); a.material_override = m; add_child(a); var from := s.position + Vector3(0, 2.2, 0); var to: Vector3 = st.node.global_position + (Vector3(r.randf_range(-.2, .2), r.randf_range(-.2, .2), 0) if got else Vector3(1.0, 1.1, 0)); a.position = from; a.basis = Basis(Quaternion(Vector3.UP, (to - from).normalized())); var tw := a.create_tween(); tw.tween_property(a, "position", to if got else to + (to - from), .22); tw.tween_callback(_struck.bind(a, to, got))

# --- building blocks -------------------------------------------------------------------------
func jump(k: String, at: Vector2, deg: float, h: float, d := 0.0, wide := 3.6, num := true) -> Hurdle:
	jumps += 1 if num else 0; var o := Hurdle.new(w, k, at, deg_to_rad(deg), h, d, wide, jumps + level, jumps if num else 0); add_child(o); var st := {"t": "jump", "at": at, "h": o, "up": h + 1.7}; o.over.connect(_over.bind(st)); steps.append(st); return o
var jumps := 0
func gate(at: Vector2, dir: Vector2, half := 5.0, say := "", show_ := true) -> void:
	var st := {"t": "gate", "at": at, "dir": dir.normalized(), "half": half}; if say != "": st.say = say
	steps.append(st); if not show_: return
	var m := Make.new(); for q in [-1.0, 1.0]: var p = at + dir.normalized().orthogonal() * half * q; var o := w.places.at(p.x, p.y); m.pole(o, o + Vector3(0, 2.2, 0), .04, .03, Make.PAINT, Color(.97, .95, .9)); w.places.flag(o + Vector3(0, 1.9, 0), Places.GAY[0] if q > 0.0 else Places.WHITE, .8); w.places.get_child(-1).reparent(self)
	m.done(self)
func barrel(at: Vector2, col := Color(.86, .30, .42)) -> Node3D: var n := Node3D.new(); add_child(n); n.position = w.places.at(at.x, at.y); var m := Make.new(); m.pole(Vector3.ZERO, Vector3(0, .92, 0), .30, .30, Make.PAINT, col, 16, true, Color(.97, .95, .9), 3); m.done(n); return n
func post(at: Vector2, k: int) -> Node3D: var n := Node3D.new(); add_child(n); n.position = w.places.at(at.x, at.y); var m := Make.new(); m.pole(Vector3.ZERO, Vector3(0, 1.85, 0), .035, .035, Make.PAINT, Hurdle.LOOKS[k % 6][0], 10, true, Color(.97, .95, .9), 8); m.pole(Vector3.ZERO, Vector3(0, .06, 0), .18, .16, Make.PAINT, Color(.2, .2, .22), 12); m.done(n); return n
func look(from: Vector2, to: Vector2) -> float: var d := to - from; return atan2(-d.x, -d.y)
## a smooth line through these places, each with the pace from there on
func draw_path(pts: Array, step := 1.0) -> void:
	var c := Curve2D.new(); c.bake_interval = .25; var n := pts.size()
	for q in n:
		var a := Vector2(pts[q][0], pts[q][1]); var t := Vector2.ZERO; if q > 0 and q < n - 1: var p0 := Vector2(pts[q - 1][0], pts[q - 1][1]); var p1 := Vector2(pts[q + 1][0], pts[q + 1][1]); t = (p1 - p0).normalized() * minf(a.distance_to(p0), a.distance_to(p1)) * .36; c.add_point(C + a, -t, t)
		else: c.add_point(C + a)
	var L := c.get_baked_length(); var marks := []; for q in n: marks.append(c.get_closest_offset(C + Vector2(pts[q][0], pts[q][1])) if q > 0 else 0.0)
	for q in range(1, n): marks[q] = maxf(marks[q], marks[q - 1])      # where the line crosses itself the nearest place may be the wrong one
	var k := 0.0; var acc_ := [0.0]
	for q in range(1, n):
		var best := 1e9; var bo: float = acc_[-1]; var o: float = acc_[-1] + .5
		while o <= L:
			var d := c.sample_baked(o).distance_to(C + Vector2(pts[q][0], pts[q][1])); if d < best: best = d; bo = o
			if best < .35 and d > 1.5: break
			o += .25
		acc_.append(bo)
	while k < L:
		path.append(c.sample_baked(k)); var g := 1; for q in n: if acc_[q] <= k + .01: g = pts[q][2]
		gaits.append(g); k += step
	var from := 0 if steps.is_empty() or not steps[-1].has("b") else int(steps[-1].b); steps.append({"t": "path", "a": from, "b": path.size() - 1}); _ribbon()
var rib_mat: StandardMaterial3D
func _ribbon() -> void:
	if ribbon: ribbon.queue_free()
	ribbon = MeshInstance3D.new(); add_child(ribbon); rib_mat = StandardMaterial3D.new(); rib_mat.vertex_color_use_as_albedo = true; rib_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; rib_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; rib_mat.cull_mode = BaseMaterial3D.CULL_DISABLED; ribbon.material_override = rib_mat; ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ribbon.mesh = ImmediateMesh.new(); _paint_ribbon(0)
func _paint_ribbon(k: int) -> void:
	var im: ImmediateMesh = ribbon.mesh; im.clear_surfaces(); var e := mini(path.size() - 1, k + 38); if e - k < 2: return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for q in range(k, e): var d := (path[q + 1] - path[q]).normalized().orthogonal() * .24; var c: Color = PACE_COL[gaits[q]]; c.a = clampf((q - k) / 3.0, 0, 1) * clampf((e - q) / 12.0, 0, 1) * .92; for sg in [-1.0, 1.0]: var p = path[q] + d * sg; im.surface_set_color(c); im.surface_add_vertex(Vector3(p.x, w.height(p.x, p.y) + .06, p.y))
	im.surface_end()

# --- the courses -------------------------------------------------------------------------------
const COURSE := [[-20, 23, -90, "rail"], [8, 23, -90, "oxer"], [20, -14, 90, "planks"], [-7, -14, 90, "rail"], [-15, 4, -90, "oxer"], [11, 4, -90, "gate"], [14, -26, 90, "triple"], [-12, -26, 90, "rail"], [-40, -4, 0, "wall"], [-5, 13.5, -90, "rail"], [22, 13.5, -90, "oxer"], [4, 29, 90, "planks"]]
func _make_jump() -> void:
	var n: int = [6, 8, 10, 11, 12][level]; var h: float = [.60, .85, 1.08, 1.28, 1.46][level]; limit = [60.0, 70.0, 81.0, 87.0, 92.0][level]
	for q in n: var c: Array = COURSE[q]; var hh := h * (.88 + .12 * minf(1.0, q / 5.0)); jump(c[3], C + Vector2(c[0], c[1]), c[2], hh, hh * .8 if c[3] == "oxer" else hh * 1.1 if c[3] == "triple" else 0.0)
	ready_at = [C + Vector2(-41, 23), -PI * .5]; var last: Array = COURSE[n - 1]; var dir := Vector2(-1, 0) if last[2] > 0 else Vector2(1, 0) if last[2] < 0 else Vector2(0, 1); gate(C + Vector2(last[0], last[1]) + dir * 12.0, dir, 5.0)
func _make_high() -> void:
	var h0: float = [.75, 1.0, 1.2, 1.4, 1.58][level]; score = 0.0; hour_ = 19.75; ready_at = [C + Vector2(-40, 12), -PI * .5]; steps.append({"t": "wall", "at": C + Vector2(8, 12), "n": 0, "h": h0}); _wall()
var wall_: Hurdle
func _wall() -> void:
	var st: Dictionary = steps[0]; if wall_: wall_.queue_free()
	wall_ = Hurdle.new(w, "wall", C + Vector2(8, 12), PI * .5, st.h + st.n * .10, 0.0, 4.2, 1, 0); add_child(wall_); wall_.over.connect(func(q: Steed, clean: bool): if q == s: st.res = 1 if clean else -1)
	sub = "Jump %d of 5" % (int(st.n) + 1)
func _s_wall(st: Dictionary, _dt: float) -> bool:
	text = "The wall: %.2f m" % (st.h + st.n * .10)
	if st.has("res") and not s.air:
		var ok: bool = st.res > 0; st.erase("res"); if ok: st.n += 1; score = st.n * 20.0; note("%.2f metres!" % (st.h + (st.n - 1) * .10), 1.6); Sound.play("cheer", Vector3.INF, -4.0)
		if not ok: refused += 1; note("Bricks down", 1.4); Sound.play("ooh", Vector3.INF, -4.0)
		if st.n >= 5 or refused >= 3: lines = [["Highest", "%.2f m" % (st.h + (st.n - 1) * .10) if st.n > 0 else "none yet"]]; score = [0.0, 45.0, 62.0, 66.0, 75.0, 100.0][st.n]; text = ""; return true
		st.wait = true
	if st.get("wait", false) and s.position.x > C.x + 14.0 or s.position.x < C.x - 6.0 and st.get("wait", false): st.wait = false; _wall()
	if stuck_t > 4.0 and s.position.distance_to(wall_.position) < 6.0: stuck_t = 0.0; st.res = -1
	return false
func _make_barrels() -> void:
	limit = [30.0, 27.5, 25.5, 24.0, 22.5][level]; var B := [Vector2(-8, -13), Vector2(-8, 13), Vector2(20, 0)]; ready_at = [C + Vector2(-42, 0), -PI * .5]; gate(C + Vector2(-34, 0), Vector2(1, 0), 6.0, "", false)
	for q in 3: var n := barrel(C + B[q], Hurdle.LOOKS[q][0]); steps.append({"t": "round", "at": C + B[q], "node": n, "turn": 1.0 if q == 0 else -1.0, "need": 4.4})
	gate(C + Vector2(-34, 0), Vector2(-1, 0), 7.0)
func _make_poles() -> void:
	limit = [39.0, 36.0, 34.0, 32.0, 30.0][level]; var P := []; for q in 6: P.append([C + Vector2(-20 + q * 8.4, 0), post(C + Vector2(-20 + q * 8.4, 0), q)])
	ready_at = [C + Vector2(-42, 5), -PI * .5]; gate(C + Vector2(-34, 5), Vector2(1, 0), 6.0, "", false); steps.append({"t": "gate", "at": C + Vector2(27, 5), "dir": Vector2(1, 0), "half": 7.0})
	for q in 6: steps.append({"t": "weave", "at": P[5 - q][0], "node": P[5 - q][1], "dir": Vector2(-1, 0), "side": 1.0 if q % 2 == 0 else -1.0})
	for q in 6: steps.append({"t": "weave", "at": P[q][0], "node": P[q][1], "dir": Vector2(1, 0), "side": -1.0 if q % 2 == 0 else 1.0})
	steps.append({"t": "gate", "at": C + Vector2(27, 4), "dir": Vector2(1, 0), "half": 9.0}); gate(C + Vector2(-34, 5), Vector2(-1, 0), 9.0)
func _make_flags() -> void:
	var n: int = [2, 2, 3, 3, 4][level]; limit = [48.0, 45.0, 62.0, 59.0, 74.0][level]; var A := C + Vector2(-28, 0); var B := C + Vector2(26, 0); barrel(A, Color(.23, .5, .5)); barrel(B); ready_at = [C + Vector2(-41, 3), -PI * .5]
	for q in n:
		var fl := Node3D.new(); add_child(fl); var m := Make.new(); m.pole(Vector3.ZERO, Vector3(0, 1.0, 0), .012, .012, Make.PAINT, Color(.9, .85, .7), 6); m.tri(Vector3(0, .98, 0), Vector3(0, .68, 0), Vector3(.42, .83, 0), Make.CLOTH, Places.GAY[q % 5], true); m.done(fl); things.append(fl); fl.position = w.places.at(B.x - .12 + q * .08, B.y, .75); fl.rotation.y = q
		steps.append({"t": "do", "at": B, "r": 3.0, "slow": 5.5, "say": "Take the flag", "f": func(): fl.reparent(pl.who); fl.position = Vector3(.45, 1.0, -.2)}); steps.append({"t": "do", "at": A, "r": 3.0, "slow": 5.5, "say": "Put it in", "f": func(): fl.reparent(self); fl.global_transform = Transform3D(Basis(Vector3.UP, q * 1.3), w.places.at(A.x + q * .1, A.y, .75))})
	gate(C + Vector2(-36, 0), Vector2(-1, 0), 9.0)
func _make_dressage() -> void:
	C = Vector2(420, -82); hour_ = 15.0; ready_at = [C + Vector2(27, 0), PI * .5]; var W := 1; var T := 2; var G := 3
	draw_path([[26, 0, T], [2, 0, T], [0, 0, W]]); steps.append({"t": "halt", "at": C + Vector2(0, 0), "r": 2.4, "hold": 1.8, "say": "Halt, and salute"})
	match level:
		0: draw_path([[0, 0, W], [-14, 0, W], [-25, -4, W], [-20, -8, T], [0, -8.4, T], [20, -8, T], [27, 0, T], [20, 8, T], [0, 8.4, T], [-12, 7, T], [-18, 0, T], [-10, -6, T], [0, -2, W], [8, 0, W]])
		1: draw_path([[0, 0, T], [-16, 0, T], [-26, 4, T], [-20, 8.2, T], [-6, 8.4, T], [4, 0, T], [-6, -8.4, T], [-16, 0, T], [-6, 8.4, G], [10, 8.4, G], [24, 6, G], [27, 0, G], [22, -7, G], [8, -8.4, G], [-10, -8.4, T], [-24, -6, T], [-24, 4, W], [-14, 7, W], [0, 0, W], [8, 0, W]])
		2: draw_path([[0, 0, G], [-16, 0, G], [-26, -4, G], [-20, -8.3, G], [-4, -8.4, G], [6, 0, G], [-4, 8.4, T], [-16, 8, T], [-26, 2, T], [-20, -6, T], [0, 0, T], [18, 7, T], [27, 0, T], [18, -8, G], [4, -8.4, G], [-4, 0, G], [4, 8.2, G], [14, 0, G], [4, -8, T], [-12, -7, W], [-12, 2, W], [0, 0, W], [8, 0, W]])
		_: draw_path([[0, 0, G], [-15, 0, G], [-26, 4, G], [-18, 8.4, G], [-6, 0, G], [-12, -8, G], [-22, -7, T], [-26, 0, T], [-20, 7, T], [0, -7, T], [18, 7, T], [27, 0, G], [20, -8.3, G], [10, -1, G], [2, 8, G], [-6, 0, G], [2, -8, G], [12, -4, T], [22, 6, T], [12, 8.3, T], [-4, 2, T], [-16, -6, W], [-22, 2, W], [-10, 4, G], [2, 6, G], [14, 0, T], [6, -4, W], [2, 0, W], [8, 0, W]])
	steps.append({"t": "halt", "at": path[-1], "r": 2.6, "hold": 1.8, "say": "Halt, and salute"})
func _make_reining() -> void:
	hour_ = 17.0; ready_at = [C + Vector2(-40, 0), -PI * .5]; var G := 3; var F := 4
	draw_path([[-38, 0, G], [-10, 0, G], [0, 0, G], [14, 14, F], [30, 0, F], [14, -14, F], [0, 0, G], [10, 8, G], [18, 0, G], [10, -8, G], [0, 0, 1]]); steps.append({"t": "turn", "say": "Hold {trick}: spin", "need": [2, 2, 3, 4, 4][level], "at": C}); draw_path([[0, 0, G], [-14, -14, F], [-30, 0, F], [-14, 14, F], [0, 0, G], [-10, -8, G], [-18, 0, G], [-10, 8, G], [0, 0, G], [18, 22, G], [36, 20, G], [38, 4, G], [28, -4, F]]); steps.append({"t": "slide", "at": C + Vector2(-20, -8), "dir": Vector2(-1, 0), "say": "Gallop, then hold {slow}: slide!"})
	if level > 1: steps.append({"t": "backup", "need": 3.0, "at": C + Vector2(-20, -8)}); steps.append({"t": "turn", "say": "Hold {trick}: spin", "need": 3, "at": C + Vector2(-18, -8)})
	steps.append({"t": "halt", "at": C + Vector2(-20, -8), "r": 9.0, "hold": 1.6, "say": "Stand still"})
func _make_trail() -> void:
	limit = [130.0, 120.0, 130.0, 120.0, 115.0][level]; ready_at = [C + Vector2(-41, 20), -PI * .5]; var m := Make.new(); var o := func(x: float, z: float, up := 0.0) -> Vector3: return w.places.at(C.x + x, C.y + z, up)
	var tight := [2.2, 1.9, 1.7, 1.5, 1.35][level] as float
	for q in [18.4, 21.6]: m.box(o.call(-26, q, .75), Vector3(.14, 1.5, .14), Make.BOARD, Places.WHITE)
	var g := Node3D.new(); add_child(g); g.position = o.call(-26, 18.5); var gm := Make.new(); for y in [.3, .65, 1.0]: gm.beam(Vector3(0, y, .1), Vector3(0, y, 3.0), .05, .12, Make.BOARD, Hurdle.LOOKS[1][0]); gm.done(g)
	gm = null; var gs := w.solids.wall(C + Vector2(-26, 18.4), C + Vector2(-26, 21.6), .1); solids_.append(gs); steps.append({"t": "do", "at": C + Vector2(-28.0, 20), "r": 2.6, "slow": 1.0, "say": "Open the gate", "f": func(): w.solids.remove(gs); g.create_tween().tween_property(g, "rotation:y", 1.6, .8); Sound.play("door", g.position)}); steps.append({"t": "gate", "at": C + Vector2(-24, 20), "dir": Vector2(1, 0), "half": 3.0})
	for q in 5: slow_poles.append(o.call(-10 + q * 1.5, 20)); m.pole(o.call(-10 + q * 1.5, 18, .07), o.call(-10 + q * 1.5, 22, .07), .06, .06, Make.PAINT, Hurdle.LOOKS[q % 6][0], 10, true, Places.WHITE, 7)
	steps.append({"t": "gently", "at": C + Vector2(-2, 20), "dir": Vector2(1, 0), "half": 2.6, "from": C + Vector2(-11, 20), "max": 2.5, "say": "Over the poles, at a walk"})
	m.box(o.call(16, 20, .10), Vector3(6.0, .2, tight), Make.WOOD, Color(.58, .44, .30)); for q in [-1.0, 1.0]: m.box(o.call(16, 20 + q * (tight * .5 + .05), .24), Vector3(6.0, .1, .1), Make.PAINT, Places.WHITE)
	steps.append({"t": "gently", "at": C + Vector2(19.4, 20), "dir": Vector2(1, 0), "half": tight * .5 + .5, "from": C + Vector2(12, 20), "max": 2.6, "say": "Over the bridge, at a walk", "narrow": tight * .5})
	steps.append({"t": "halt", "at": C + Vector2(34, 8), "r": 1.9, "hold": 3.0, "say": "Into the square, and stand"}); for q in [[-2, 0, 0], [2, 0, 0], [0, -2, 1], [0, 2, 1]]: var c := Vector2(34 + q[0], 8 + q[1]); var e := Vector2(0, 2) if q[2] == 0 else Vector2(2, 0); m.pole(o.call(c.x - e.x, c.y - e.y, .06), o.call(c.x + e.x, c.y + e.y, .06), .055, .055, Make.PAINT, Hurdle.LOOKS[2][0], 8, true, Places.WHITE, 7)
	for q in 5: var p := post(C + Vector2(26 - q * 6.0, -6), q); steps.append({"t": "weave", "at": C + Vector2(26 - q * 6.0, -6), "node": p, "dir": Vector2(-1, 0), "side": 1.0 if q % 2 == 0 else -1.0})
	for z in [-1.0, 1.0]: m.pole(o.call(-34, -20 + z * tight * .62, .07), o.call(-22, -20 + z * tight * .62, .07), .06, .06, Make.PAINT, Hurdle.LOOKS[0][0], 8, true, Places.WHITE, 9)
	steps.append({"t": "halt", "at": C + Vector2(-31, -20), "r": 2.0, "hold": .8, "say": "Down the lane, and stop at the end"}); steps.append({"t": "backup", "need": 6.0, "at": C + Vector2(-24, -20)})
	if level > 0: jump("log", C + Vector2(0, -24), -90, .35 + level * .1, 0.0, 3.6, false)
	steps.append({"t": "halt", "at": C + Vector2(24, -22), "r": 2.2, "hold": 2.0, "say": "Stand here to finish"}); m.done(self)
var solids_ := []
var slow_poles := []
func _s_gently(st: Dictionary, dt: float) -> bool:
	var u: float = (Vector2(s.position.x, s.position.z) - Vector2(st.from)).dot(st.dir); text = st.say
	if u > 0.0:
		if s.speed > st.max: score -= dt * 5.0; sub = "Slower"
		else: sub = ""
	if u > 1.0 and st.has("narrow"): var v: float = absf((Vector2(s.position.x, s.position.z) - Vector2(st.at)).dot(Vector2(st.dir).orthogonal())); if v > st.narrow and not st.has("off"): st.off = true; score -= 12.0; note("Off the edge", 1.4)
	if _s_gate(st, dt): text = ""; sub = ""; return true
	if u > (Vector2(st.at) - Vector2(st.from)).length() + 3.0: score -= 15.0; note("Missed it", 1.4); text = ""; sub = ""; return true
	return false
func _make_rings() -> void: _lane(true)
func _make_archery() -> void: _lane(false)
func _lane(rings: bool) -> void:
	hour_ = 14.0; var n := 5; var laps: int = [1, 1, 2, 2, 2][level]; ready_at = [C + Vector2(-43, 24), -PI * .5]
	for l in laps:
		var z := 24.0 if l == 0 else -24.0; var d := Vector2(1, 0) if l == 0 else Vector2(-1, 0)
		for q in n:
			var at := C + Vector2((-26 + q * 13.5) * d.x, z); var nd := Node3D.new(); add_child(nd); var m := Make.new(); var side := d.orthogonal() * (-1.0 if rings else -6.0); var nose := -side.normalized()
			if rings: var p := at + d.orthogonal() * 1.7; var o := w.places.at(p.x, p.y); var fr := Make.new(); fr.pole(o, o + Vector3(0, 3.6, 0), .06, .05, Make.PAINT, Hurdle.LOOKS[q % 6][0], 8, true, Places.WHITE, 7); fr.beam(o + Vector3(0, 3.5, 0), Vector3(at.x, o.y + 3.5, at.y) + Vector3(0, 0, 0), .06, .06, Make.PAINT, Places.WHITE); fr.done(self); nd.position = w.places.at(at.x, at.y, 2.55); var t := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = .10; tm.outer_radius = .14; t.mesh = tm; t.rotation = Vector3(PI * .5, 0, 0) if absf(d.y) > .5 else Vector3(0, 0, PI * .5); var sm := StandardMaterial3D.new(); sm.albedo_color = Ui.GOLD; sm.metallic = .8; sm.roughness = .3; sm.emission_enabled = true; sm.emission = Color(.7, .4, .1); t.material_override = sm; nd.add_child(t); m.beam(Vector3(0, .14, 0), Vector3(0, .95, 0), .012, .012, Make.PAINT, Color(.9, .3, .4))
			else:
				var p := at - d.orthogonal() * 7.0; nd.position = w.places.at(p.x, p.y, 1.35); nd.rotation.y = atan2(at.x - p.x, at.y - p.y); for e in 5: var ra := .62 - e * .12; m.pole(Vector3(0, 0, e * .012 - (.1 if e == 0 else 0.0)), Vector3(0, 0, e * .012 + .02), ra, ra, Make.PAINT, [Color(.96, .95, .9), Color(.12, .12, .14), Color(.25, .50, .78), Color(.86, .20, .22), Color(1.0, .80, .25)][e], 24)
				for x in [-.4, .4]: m.beam(Vector3(x, .3, -.05), Vector3(x * 1.4, -1.4, -.35), .06, .06, Make.WOOD, Places.OAK)
			m.done(nd); steps.append({"t": "catch", "at": at, "dir": d, "node": nd, "lead": .6 if rings else .0, "wide": [1.5, 1.25, 1.05, .9, .78][level], "up": 2.6}); nose = nose
		if l + 1 < laps: steps.append({"t": "zone", "at": C + Vector2(39, 0), "r": 9.0}); steps.append({"t": "zone", "at": C + Vector2(38, -22), "r": 8.0})
	steps.append({"t": "tally", "n": n * laps})
	if rings: var lance := Node3D.new(); pl.who.add_child(lance); lance.name = "Lance"; things.append(lance); var lm := Make.new(); lm.pole(Vector3(.26, 1.0, .5), Vector3(.10, 1.45, -1.9), .02, .012, Make.PAINT, Hurdle.LOOKS[0][0], 8, true, Places.WHITE, 9); lm.done(lance)
	else:
		var bow := Node3D.new(); pl.who.add_child(bow); things.append(bow); var bm := Make.new(); var pr := Vector3(-.42, .75, -.32); for q in 9: var a := (q + 1) / 9.0; var nx := Vector3(-.42, .75 + a * 1.1, -.32 - sin(a * PI) * .22); bm.beam(pr, nx, .022, .03, Make.WOOD, Color(.45, .25, .12)); pr = nx
		bm.beam(Vector3(-.42, .75, -.32), Vector3(-.42, 1.85, -.32), .004, .004, Make.PAINT, Places.WHITE); bm.done(bow)
func _exit_tree() -> void:
	for q in things: if is_instance_valid(q): q.queue_free()
	for q in solids_: w.solids.remove(q)
func _s_tally(st: Dictionary, _dt: float) -> bool: score = good_t / st.n * 88.0 + good_q / st.n * 20.0; lines = [["Hits", "%d of %d" % [int(good_t), st.n]]]; return true
## the long line of a road or path, thinned out
func _road(n: String, back := false, off := 0.0) -> Array:
	var o := []; var l: Array = w.land.lines[n]; for q in range(0, l.size()): o.append(Vector2(l[q][0], l[q][1]))
	if back: o.reverse()
	return o
func _make_cross() -> void:
	limit = 0.0; hour_ = 10.0; var h: float = [.5, .68, .86, 1.02, 1.16][level]; var P := [Vector2(300, -150), Vector2(262, -190), Vector2(214, -214), Vector2(160, -206), Vector2(118, -170), Vector2(92, -118), Vector2(40, -98), Vector2(-10, -112), Vector2(-60, -128), Vector2(-120, -120), Vector2(-160, -80), Vector2(-150, -30), Vector2(-160, 20), Vector2(-150, 76), Vector2(-104, 90), Vector2(-46, 78), Vector2(-30, 128), Vector2(10, 168), Vector2(70, 188), Vector2(140, 184), Vector2(190, 150), Vector2(214, 90), Vector2(224, 30), Vector2(230, -30), Vector2(250, -80), Vector2(286, -110), Vector2(300, -130)]
	var n: int = [9, 13, 17, 22, 26][level]; var kinds := ["log", "hedge", "logs", "table", "ditch", "rail", "barrels", "log", "oxer", "hedge"]; ready_at = [P[0], look(P[0], P[1])]; var len := 0.0
	for q in range(1, n):
		var a: Vector2 = P[q - 1]; var b: Vector2 = P[q]; var m := a.lerp(b, .62); len += a.distance_to(b); if w.depth(m.x, m.y) > -.3 or w.level(m.x, m.y) < w.water_y + .3 or not w.solids.vacant(m.x, m.y, 2.6): steps.append({"t": "zone", "at": b, "r": 11.0}); continue
		var k: String = kinds[(q + level) % kinds.size()]; var hh := minf(h, .95) if k in ["barrels", "table"] else h; jump(k, m, rad_to_deg(look(a, b)), hh * (.12 if k == "ditch" else 1.0), hh * 1.5 if k == "ditch" else hh * .8 if k in ["table", "oxer"] else .7 if k == "hedge" else 0.0, 5.0)
	var e: Vector2 = P[n - 1]; var d = (P[n - 1] - P[n - 2]).normalized(); gate(e + d * 10.0, d, 8.0, "", true); len += 10.0; limit = len / [6.3, 7.3, 8.2, 8.9, 9.5][level]
func _make_endurance() -> void:
	hour_ = 8.0; var R := []; R.append_array([Vector2(300, -120), Vector2(240, -60), Vector2(200, 20), Vector2(180, 110), Vector2(120, 200), Vector2(20, 205), Vector2(-90, 208)])
	if level > 0: R.append_array([Vector2(-60, 130), Vector2(-150, 90), Vector2(-160, 0), Vector2(-150, -70)])
	else: R.append_array([Vector2(-90, 130), Vector2(-150, 60), Vector2(-150, -40)])
	R.append_array([Vector2(-60, -120), Vector2(40, -110), Vector2(120, -170), Vector2(220, -210), Vector2(290, -170)])
	ready_at = [R[0], look(R[0], R[1])]; var len := 0.0
	for q in range(1, R.size()):
		var d: Vector2 = (R[q] - R[q - 1]).normalized(); len += R[q].distance_to(R[q - 1]); if w.depth(R[q].x, R[q].y) > .3: continue
		gate(R[q], d, 9.0, "", true); steps[-1].t = "zone"; steps[-1].r = 12.0
	limit = len / [4.7, 5.2, 5.7, 6.2, 6.8][level]
func _make_hand() -> void:
	C = Vector2(338, -160); ready_at = [C + Vector2(-20, 12), -PI * .5]; draw_path([[-19, 12, 1], [-4, 12, 1], [12, 12, 1], [20, 4, 2], [12, -11, 2], [-6, -12, 2], [-18, -8, 2], [-19, 0, 1], [-8, 0, 1], [0, 0, 1]]); steps.append({"t": "stand", "at": C, "r": 3.0, "hold": 4.0})
func _s_stand(st: Dictionary, dt: float) -> bool:
	text = "Stand still, and let them look"; if pl.position.distance_to(w.places.at(st.at.x, st.at.y)) < st.r + 2.0 and pl.speed < .1 and s.speed < .3: st.sec = st.get("sec", 0.0) + dt; sub = "%d" % ceili(st.hold - st.sec); s.h.anim.ears = Vector2(1, 1)
	if st.get("sec", 0.0) > st.hold: text = ""; sub = ""; var line := good_t / maxf(sum_t, .1); score = line * 48.0 + s.D.clean * .22 + s.D.bond * .12 + s.D.skill.manners * .12 + 14.0 - level * 5.0; lines = [["Paces", "%d%%" % int(line * 100)], ["Coat", "%d%%" % int(s.D.clean)], ["Manners", "%d%%" % int(s.D.skill.manners)]]; return true
	return false

# --- races ----------------------------------------------------------------------------------------
const OV := {c = Vector2(-380, 400), half = 125.0, r = 70.0}
const LAP := 939.82
## a place on the course: how far round, and how far out from the middle line
static func oval(d: float, off := 0.0) -> Vector2:
	d = fposmod(d, LAP); var L := 250.0; var B := PI * 70.0; var c: Vector2 = OV.c
	if d < L: return c + Vector2(125.0 - d, -70.0 - off)
	d -= L; if d < B: return c + Vector2(-125, 0) + Vector2.from_angle(-PI * .5 - d / 70.0) * (70.0 + off)
	d -= B; if d < L: return c + Vector2(-125.0 + d, 70.0 + off)
	d -= L; return c + Vector2(125, 0) + Vector2.from_angle(PI * .5 - d / 70.0) * (70.0 + off)
static func round_(p: Vector2) -> Vector2:      # -> how far round, how far out
	var q: Vector2 = p - OV.c
	if absf(q.x) <= 125.0: return Vector2(125.0 - q.x, -q.y - 70.0) if q.y < 0.0 else Vector2(250.0 + PI * 70.0 + q.x + 125.0, q.y - 70.0)
	if q.x < 0.0: var v := q - Vector2(-125, 0); return Vector2(250.0 + wrapf(-PI * .5 - v.angle(), 0.0, TAU) * 70.0, v.length() - 70.0)
	var v2 := q - Vector2(125, 0); return Vector2(500.0 + PI * 70.0 + wrapf(PI * .5 - v2.angle(), 0.0, TAU) * 70.0, v2.length() - 70.0)
const NAMES := ["Bramble", "Sea Holly", "Mr Toast", "Hazelnut", "Tumbleweed", "Lady Pepper", "Moonraker", "Clementine", "Old Thunder", "Figaro"]
var start_d := 0.0
var far_ := 0.0
func _make_race() -> void: _race(false)
func _make_chase() -> void: _race(true)
func _race(hedges: bool) -> void:
	far_ = [620.0, 860.0, 1060.0, 1400.0, 1880.0][level]; start_d = 85.0 - far_; hour_ = 14.5; limit = far_ / 9.0; var n: int = [4, 5, 6, 7, 7][level]; var lane := n / 2
	var a := oval(start_d, 0.0); var b := oval(start_d + 5.0, 0.0); ready_at = [oval(start_d, -9.0 + lane * 2.35), look(a, b)]; var ks := ["thoroughbred", "thoroughbred", "desert", "golden", "larkmead"]
	for q in n:
		var ln := q if q < lane else q + 1; var o := Steed.new(w, Horse.random(r, ks[r.randi() % ks.size()])); o.h.look.tack = Tack.fresh().merged({"pad": Places.GAY[q % 5].to_html(false), "leather": "black"}, true); add_child(o); o.h.tack.wear(o.h.look.tack); var p := Person.new(); var lk := jockey(q); add_child(p); p.setup(lk); o.h.mount(p); o.set_meta("own_mind", true); o.mute = q > 2; o.put(w.places.at(oval(start_d, -9.0 + ln * 2.35).x, oval(start_d, -9.0 + ln * 2.35).y), ready_at[1])
		rivals.append({"s": o, "off": -9.0 + ln * 2.35, "name": NAMES[(q + level * 3) % 10], "mem": {"lap": 0, "s": -1.0}, "d": 0.0, "v": pace_() * (1.0 + (q - n * .5) * .012 + r.randf_range(-.012, .012)), "kick": r.randf_range(.72, .9), "want": -8.0 + (q % 4) * 2.3})
	if hedges:
		var c: int = [3, 4, 5, 7, 9][level]; var gap := (far_ - 190.0) / c; for q in c: var d := start_d + 110.0 + q * gap; var p := oval(d, 0.0); var p2 := oval(d + 1.0, 0.0); var o := Hurdle.new(w, "hedge", p, look(p, p2), [.55, .7, .85, 1.0, 1.1][level], .9, 23.6, 4, 0); add_child(o); o.over.connect(func(q2: Steed, clean: bool): if q2 == s and not clean: s.speed *= .6; note("Through the top of it", 1.0); ctl.rumble(.4, .7, .25); main.cam.shake = .6)
	# the gates they start from. High: the eye is behind the horse, and looks under it
	var m := Make.new(); for q in n + 2: var p := oval(start_d - .6, -10.2 + q * 2.35); var o := w.places.at(p.x, p.y); m.box(o + Vector3(0, 2.2, 0), Vector3(.12, 4.4, .12), Make.PAINT, Color(.16, .32, .24))
	var e0 := oval(start_d - .6, -10.2); var e1 := oval(start_d - .6, -10.2 + (n + 1) * 2.35); m.beam(w.places.at(e0.x, e0.y, 4.4), w.places.at(e1.x, e1.y, 4.4), .24, .3, Make.PAINT, Places.WHITE); m.done(self)
	steps.append({"t": "run", "far": far_, "at": oval(85.0, 0.0), "up": 4.0})
func pace_() -> float: return [9.0, 9.5, 9.85, 10.25, 10.45][level] * (.95 if kind == "chase" else 1.0) * (1.0 if far_ < 1100.0 else .985)
static func jockey(q: int) -> Dictionary: var l := Person.fresh(); var c: Color = Places.GAY[(q * 2) % 5]; l.merge({"skin": ["fair", "natural", "bronze", "deep", "east"][q % 5], "top": "shirt", "top_kind": 2 + q % 5, "top_col": c.to_html(false), "top_col2": Places.GAY[(q * 2 + 1) % 5].to_html(false), "bottom": "breeches", "bottom_col": "f4f1ea", "boots": "tallboots", "boots_col": "17120f", "hat": "helmet", "hat_col": c.darkened(.2).to_html(false), "hair": ["braid", "short", "ponytail"][q % 3]}, true); return l
func _along(q: Steed, mem: Dictionary) -> float:
	var d := round_(Vector2(q.position.x, q.position.z)).x; if mem.s < 0.0: mem.s = d; mem.o = wrapf(d - fposmod(start_d, LAP), -LAP * .5, LAP * .5)
	mem.o += wrapf(d - mem.s, -LAP * .5, LAP * .5); mem.s = d; return mem.o
func _rival(q: Dictionary, dt: float) -> void:
	var o: Steed = q.s; q.d = _along(o, q.mem); var k: float = q.d / far_; var v: float = q.v * (.985 if k < q.kick else 1.06) * (1.0 + .012 * sin(time * .5 + q.off)); if q.d > far_ + 8.0: v *= maxf(.0, 1.0 - (q.d - far_) / 90.0)
	# never quite out of reach, never quite beaten: a little help both ways on the first levels
	if phase == "run": v *= 1.0 + clampf((dist - q.d) * .0012, -.03, .03) * (1.4 - level * .3)
	q.off = move_toward(q.off, q.want + (1.8 if _boxed(q) else 0.0), dt * .8); var a := oval(start_d + q.d + 7.0 + o.speed * .5, q.off); var d := a - Vector2(o.position.x, o.position.z); o.top_k = v / maxf(o.top() / o.top_k, 1.0); o.breath = 100.0; o.drive(dt, d.normalized(), 1.0 if v > 8.0 else .5 if v > 5.0 else 0.0)
	if kind == "chase" and not o.air and o.coil <= 0.0: var h := Hurdle.ahead(o, 14.0); if h: var half := o.speed * sqrt(2.0 * clampf(h.tall - .16, .34, 1.4) / Steed.PULL) + o.speed * .1; if h.dist(o) + h.deep * .5 < half + o.speed * dt: o.leap()
func _boxed(q: Dictionary) -> bool:
	for e in rivals: if e != q and e.d > q.d and e.d - q.d < 5.0 and absf(e.off - q.off) < 1.5 and e.s.speed < q.v: return true
	return absf(round_(Vector2(s.position.x, s.position.z)).y - q.off) < 1.5 and dist > q.d and dist - q.d < 5.0 and s.speed < q.v
func _placing() -> void: place_ = 1; for q in rivals: if q.d > dist or q.d >= far_ and dist < far_: place_ += 1

# --- a robot that rides every class (tests, films) ----------------------------------------------------
var slow_t := 0.0
var back_ := 0.0
var round_t := 0.0
var round_s := 1.0
func drive_bot(dt: float) -> void:
	var f := ctl.fake; if i >= steps.size(): f.move = Vector2.ZERO; return
	var st: Dictionary = steps[i]; var p := Vector2(s.position.x, s.position.z); var to: Vector2 = st.get("at", p); var go := .5; var slow := 0.0; var mag := 1.0
	match st.t:
		"jump", "wall":
			var o: Hurdle = st.h if st.t == "jump" else wall_; var n := Vector2(sin(o.rotation.y), cos(o.rotation.y)) * (1.0 if st.t == "wall" or true else 1.0); var from := -n if (p - o.near).dot(n) < 0.0 else n; var dirn: Vector2 = -Vector2(sin(o.rotation.y), cos(o.rotation.y)) if st.t == "jump" else Vector2(1, 0)
			if st.t == "wall": dirn = Vector2(1, 0)
			from = -dirn; var u := (p - o.near).dot(from); var v := absf((p - o.near).dot(from.orthogonal())); var a0 := o.near + from * 15.0
			if st.get("go_", null) != o and (p.distance_to(a0) < 3.4 or u > 13.0 and v < 1.5 and u < 60.0): st.go_ = o
			if st.get("go_", null) == o and (u < .5 or v > 1.0 + u * .30) and not s.air: st.go_ = null
			if st.get("go_", null) == o: to = o.near + from * maxf(-3.0, u - 6.0); go = .5 if kind != "cross" else .55
			else: to = a0 + from * 2.0; go = .3; if u < 3.0: to += from.orthogonal() * 9.0 * signf((p - o.near).dot(from.orthogonal()) + .01)
			if st.get("go_", null) != o and p.distance_to(to) < 9.0 and absf(Vector2(s.fwd().x, s.fwd().z).angle_to(to - p)) > .9: go = 0.0; slow = .5 if s.speed > 3.0 else 0.0
			if u > 18.0: go = .6 if kind != "cross" else .8
			var h := Hurdle.ahead(s, 11.0); if h == o and not s.air: var half := s.speed * sqrt(2.0 * clampf(o.tall - .16, .34, s.scope_() - .16) / Steed.PULL) + s.speed * .1; if o.dist(s) + o.deep * .5 <= half + .15: f["jump!"] = true
		"round":
			var d := p - Vector2(st.at)
			if d.length() > 9.0 and not st.has("a"):
				to = st.at + (Vector2(st.at) - p).normalized().orthogonal() * 3.2 * st.turn; go = 1.0 if d.length() > 24.0 else .7 if d.length() > 16.0 else .25; slow = .5 if d.length() < 14.0 and s.speed > 5.5 else 0.0
			else: var a = d.angle() + .75 * st.turn; to = st.at + Vector2.from_angle(a) * 3.4; go = .1; slow = .4 if s.speed > 5.0 else 0.0
		"weave": var e: Vector2 = Vector2(st.dir).orthogonal() * st.side; to = st.at + e * 1.25 + Vector2(st.dir) * .6; go = .3; slow = .3 if s.speed > 5.8 else 0.0
		"gate", "zone":
			if st.t == "gate": to = st.at + Vector2(st.dir) * 4.0
			go = .6 + .4 * clampf((s.easy_() - 7.35) / maxf(s.top() - 7.4, .1), 0, 1) if kind == "endurance" else .8; if kind == "endurance" and s.breath < 40.0: go = .3
		"gently":
			to = st.at + Vector2(st.dir) * 3.0; var u: float = (p - Vector2(st.from)).dot(st.dir)
			if u < -1.5:
				to = st.from; go = 0.0
			mag = .45; go = 0.0
		"do":
			go = .5 if p.distance_to(st.at) > 12.0 else 0.0
			if p.distance_to(st.at) < st.r + 4.0:
				slow = .85 if s.speed > 3.0 else 0.0; mag = .5; if p.distance_to(st.at) < st.r - .3 and s.speed < st.get("slow", 9.0) - .2: f["use!"] = true
			if st.get("slow", 9.0) < 2.0 and p.distance_to(st.at) < st.r - .5: mag = 0.0
		"halt", "stand": var d := p.distance_to(st.at); go = 0.0 if d < 14.0 else .4; mag = .45 if d < 7.0 else 1.0; if d < 1.0 or d < st.r - .4: mag = 0.0; slow = 1.0 if s.speed > .3 else 0.0
		"backup": f.move = Vector2(0, 1); f.slow = 1.0; f.go = 0.0; return
		"turn": mag = 0.0; f.trick = st.get("sum", 0.0) == 0.0 or absf(st.sum) / TAU < st.need - .1; go = 0.0
		"slide": var u: float = (p - Vector2(st.at)).dot(st.dir); to = st.at + Vector2(st.dir) * 20.0; go = 1.0 if u < -7.0 else 0.0; slow = 1.0 if u > -7.0 else 0.0; mag = 1.0 if u < -7.0 else 0.0
		"path": var k: int = st.get("k", st.a); var g := int(gaits[mini(k + 1, gaits.size() - 1)]); to = path[mini(k + int(2 + s.speed * .55), path.size() - 1)]; mag = [0, .5, .85, 1, 1][g]; go = [0, 0, 0, .3, .75][g]; if s.h.anim.gait > g: slow = .5
		"catch": to = st.at + Vector2(st.dir) * 6.0; go = .3; if st.get("u", -99.0) > -st.lead - .15: f["use!"] = true
		"run":
			var me := round_(p); to = oval(me.x + 9.0 + s.speed * .4, clampf(me.y, -9.0, 9.0) * .8 - 1.0); go = (.6 + .4 * clampf((s.easy_() - 7.35) / maxf(s.top() - 7.4, .1), 0, 1) if s.breath < 35.0 + 55.0 * (1.0 - dist / far_) else 1.0); var h := Hurdle.ahead(s, 14.0)
			if h and not s.air: var half := s.speed * sqrt(2.0 * clampf(h.tall - .16, .34, s.scope_() - .16) / Steed.PULL) + s.speed * .1; if h.dist(s) + h.deep * .5 <= half + .2: f["jump!"] = true
	if s.speed < .5 and mag > .4 and not s.air: slow_t += dt
	else: slow_t = maxf(0.0, slow_t - dt * 2.0)
	if slow_t > 1.6: slow_t = 0.0; back_ = 1.6; round_t = 1.6; round_s = -round_s
	if back_ > 0.0: back_ -= dt; f.move = Vector2(signf(sin(time * .7)), 1).rotated(0); f.slow = 1.0; f.go = 0.0; f.erase("jump!"); return
	if round_t > 0.0: round_t -= dt; if to.distance_to(p) > 1.0: to = p + (to - p).normalized().orthogonal() * 9.0 * round_s; go = minf(go, .2)      # past the end of whatever stood there, not straight back at it
	var me2 := p if not K.get("foal", false) else Vector2(pl.position.x, pl.position.z); var d2 := to - me2; var want := d2.normalized() * mag if d2.length() > .3 else Vector2.ZERO; f.move = want.rotated(main.cam.yaw); f.go = go if mag > 0.0 else 0.0; f.slow = slow; if K.get("foal", false): f.go = .3 if st.t == "path" and gaits[mini(st.get("k", 0) + 1, gaits.size() - 1)] == 2 else 0.0
