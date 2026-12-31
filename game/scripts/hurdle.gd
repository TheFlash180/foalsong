class_name Hurdle
extends Node3D
## One thing to jump. It knows how high and deep it is, whether a horse went clean over it, and how its poles fall.
signal over(s: Steed, clean: bool)
static var all: Array[Hurdle] = []
var tall := 1.0
var deep := 0.0
var wide := 3.6
var kind := "rail"
var poles: Array[Node3D] = []
var cups := []
var down := 0
var solid := []
var n := 0                        # its number on the course
var hit_by := {}
var w: World
var near := Vector2.ZERO
var tag: Label3D
const LOOKS := [[Color(.90, .32, .46), Color(.97, .95, .90)], [Color(.16, .48, .54), Color(.97, .95, .90)], [Color(.95, .72, .24), Color(.30, .22, .44)], [Color(.45, .33, .62), Color(.97, .95, .90)], [Color(.26, .50, .30), Color(.97, .93, .80)], [Color(.86, .42, .22), Color(.97, .95, .90)]]
func _enter_tree() -> void: all.append(self)
func _exit_tree() -> void:
	all.erase(self); for i in solid: w.solids.remove(i)
func _init(world: World, k: String, at: Vector2, turn: float, t: float, d := 0.0, wd := 3.6, look := 0, num := 0) -> void:
	w = world; kind = k; tall = t; deep = d; wide = wd; n = num; position = Vector3(at.x, w.height(at.x, at.y), at.y); rotation.y = turn; near = at; build(LOOKS[look % LOOKS.size()], look)
func build(c: Array, look: int) -> void:
	var m := Make.new(); var hw := wide * .5; var th := maxf(tall, .1); var g := func(x: float, z: float) -> float: var q := Vector2(x, z).rotated(-rotation.y); return w.height(position.x + q.x, position.z + q.y) - position.y
	match kind:
		"rail", "oxer", "triple", "planks", "gate":
			var rows := [0.0] if kind in ["rail", "planks", "gate"] else [-deep * .5, deep * .5] if kind == "oxer" else [-deep * .5, 0.0, deep * .5]
			for i in rows.size():
				var z: float = rows[i]; var ht: float = th if kind != "triple" else th * [.6, .8, 1.0][i]
				for s in [-1.0, 1.0]: var x: float = s * (hw + .1); m.box(Vector3(x, .75, z), Vector3(.10, 1.75, .10), Make.PAINT, c[1]); m.box(Vector3(x + s * .75, .72, z), Vector3(.08, 1.45, .08), Make.PAINT, c[1]); for y in [.25, .55, .85, 1.15]: m.box(Vector3(x + s * .38, y, z), Vector3(.72, .13, .05), Make.PAINT, c[0]); m.box(Vector3(x + s * .3, .05, z), Vector3(.9, .1, .5), Make.PAINT, c[0])
				var k := maxi(1, int(ht / .32)) if i == 0 else 1
				for j in k:
					var y: float = ht - j * (.30 if kind != "planks" else .27)
					if y < .15: continue
					var pn := Node3D.new(); add_child(pn); pn.position = Vector3(0, y, z); var pm := Make.new()
					if kind == "planks": pm.box(Vector3.ZERO, Vector3(wide, .22, .035), Make.PAINT, c[j % 2]); pm.box(Vector3(0, 0, .02), Vector3(wide * .4, .22, .01), Make.PAINT, c[1 - j % 2])
					elif kind == "gate" and j == 0: for y2 in [0.0, -.5]: pm.beam(Vector3(-hw, y2, 0), Vector3(hw, y2, 0), .04, .09, Make.PAINT, c[1]);
					else: pm.pole(Vector3(-hw, 0, 0), Vector3(hw, 0, 0), .052, .052, Make.PAINT, c[0], 10, true, c[1], 7)
					if kind == "gate" and j == 0: for q in int(wide / .3): pm.box(Vector3(-hw + .15 + q * .3, -.25, 0), Vector3(.05, .6, .03), Make.PAINT, c[1])
					pm.done(pn); poles.append(pn)
					if kind == "gate": break
			if look % 2 == 0: for s in [-1.0, 1.0]: _pots(Vector3(s * (hw + .6), 0, -.6), look)
		"wall":
			m.box(Vector3(0, (th - .22) * .5, 0), Vector3(wide, th - .22, .42), Make.BRICK, Color(.70, .34, .28)); for i in 7: var pn := Node3D.new(); add_child(pn); pn.position = Vector3(-hw + (i + .5) * wide / 7.0, th - .11, 0); var pm := Make.new(); pm.box(Vector3.ZERO, Vector3(wide / 7.0 - .03, .22, .46), Make.PAINT, c[i % 2]); pm.done(pn); poles.append(pn)
			for s in [-1.0, 1.0]: m.box(Vector3(s * (hw + .3), (th + .35) * .5, 0), Vector3(.6, th + .35, .6), Make.PAINT, c[1]); m.box(Vector3(s * (hw + .3), th + .42, 0), Vector3(.7, .14, .7), Make.PAINT, c[0])
		"hedge":
			_hedge(th, maxf(deep, .7)); m.beam(Vector3(-hw, .3, .55), Vector3(hw, .3, .55), .12, .12, Make.BOARD, c[1]); for s in [-1.0, 1.0]: m.box(Vector3(s * (hw + .1), .7, 0), Vector3(.12, 1.7, .12), Make.BOARD, c[1])
		"log":
			var r := th * .5; m.pole(Vector3(-hw - .5, g.call(-hw, 0) + r, 0), Vector3(hw + .5, g.call(hw, 0) + r, 0), r, r * .88, Make.WOOD, Color(.42, .31, .21), 14); for s in [-1.0, 1.0]: _pots(Vector3(s * (hw + .9), 0, .3), look)
		"logs":
			var r := th * .27; for q in [[-r, r], [r, r], [0.0, r * 2.72]]: m.pole(Vector3(-hw, q[1], q[0]), Vector3(hw, q[1], q[0]), r, r * .95, Make.WOOD, Color(.46, .34, .23), 12)
			for s in [-1.0, 1.0]: for z in [-r * 2.2, r * 2.2]: m.box(Vector3(s * (hw - .3), th * .45, z), Vector3(.1, th * .95, .1), Make.WOOD, Color(.34, .25, .17))
		"ditch":
			m.box(Vector3(0, -.02, 0), Vector3(wide, .06, deep), Make.GLASS, Color(.10, .22, .28)); for z in [-1.0, 1.0]: m.box(Vector3(0, .02, z * (deep * .5 + .1)), Vector3(wide + .2, .14, .2), Make.WOOD, Color(.46, .34, .23)); m.box(Vector3(0, .12, -(deep * .5 + .3)), Vector3(wide, .3, .3), Make.STONE, Color(.6, .57, .52))
		"table":
			m.box(Vector3(0, th - .05, 0), Vector3(wide, .1, maxf(deep, .9)), Make.WOOD, Color(.55, .41, .27)); for z in [-1.0, 1.0]: m.box(Vector3(0, th * .5, z * maxf(deep, .9) * .42), Vector3(wide - .1, th - .1, .08), Make.WOOD, Color(.47, .35, .23))
		"barrels": for i in int(wide / .62): m.pole(Vector3(-hw + .31 + i * .62, 0, 0), Vector3(-hw + .31 + i * .62, th, 0), .29, .29, Make.PAINT, c[i % 2], 14)
		"pole": 
			var pn := Node3D.new(); add_child(pn); pn.position = Vector3(0, .06, 0); var pm := Make.new(); pm.pole(Vector3(-hw, 0, 0), Vector3(hw, 0, 0), .055, .055, Make.PAINT, c[0], 10, true, c[1], 7); pm.done(pn)
	if kind in ["log", "logs", "hedge", "table", "ditch", "barrels", "gate"] and n > 0: for s in [-1.0, 1.0]: m.pole(Vector3(s * (hw + .35), 0, .2), Vector3(s * (hw + .35), 1.6, .2), .025, .025, Make.PAINT, Color(.95, .95, .92)); m.box(Vector3(s * (hw + .35) + .16, 1.45, .2), Vector3(.3, .22, .02), Make.PAINT, Color(.86, .16, .18) if s > 0.0 else Color(.96, .95, .92))
	m.done(self)
	if n > 0: tag = Label3D.new(); tag.text = str(n); tag.font_size = 96; tag.pixel_size = .0046; tag.outline_size = 18; tag.modulate = Color(.2, .08, .18); tag.outline_modulate = Color(1, .97, .9); tag.position = Vector3(-hw - .75, .42, .75); tag.double_sided = false; add_child(tag)
	if kind != "pole":
		var x := Vector2(cos(rotation.y), -sin(rotation.y)); solid.append(w.solids.box(position.x, position.z, hw + .1, maxf(deep * .5, .12), rotation.y, position.y - 1.0, position.y + tall)); for s in [-1.0, 1.0]: var e: Vector2 = near + x * s * (hw + .5); solid.append(w.solids.box(e.x, e.y, .42, .2, rotation.y, position.y - 1.0, position.y + 1.6))
func _pots(p: Vector3, k: int) -> void: var v := (Transform3D(Basis(Vector3.UP, rotation.y), position)) * p; w.places.flowers_in(v, .8, .5, 9, rotation.y, k * 7 + int(p.x * 3), .8); var f := w.places.get_child(-1); f.reparent.call_deferred(self)
static var _leaf: ShaderMaterial
func _hedge(t: float, d: float) -> void:
	var m := Make.new(); m.box(Vector3(0, t * .42, 0), Vector3(wide, t * .84, d), Make.CLOTH, Color(.10, .22, .07)); m.done(self); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; var q := QuadMesh.new(); q.size = Vector2(.42, .42); mm.mesh = q; var r := RandomNumberGenerator.new(); r.seed = 4; mm.instance_count = int(wide * 90)
	for i in mm.instance_count: var a := r.randf(); var p := Vector3(r.randf_range(-.5, .5) * wide, r.randf_range(.05, .92) * t, (d * .5 + .02) * (1 if i % 2 == 0 else -1)) if a < .68 else Vector3(r.randf_range(-.5, .5) * wide, t * .92, r.randf_range(-.5, .5) * d); mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(r.randf_range(-1.2, 1.2), r.randf() * TAU, r.randf() * TAU)).scaled(Vector3.ONE * r.randf_range(.6, 1.1)), p))
	if _leaf == null: _leaf = w.flora.cards(6) if w.flora else null
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; if w.flora: mi.material_override = _leaf_mat()
	add_child(mi)
static var _lm: StandardMaterial3D
func _leaf_mat() -> Material:
	if _lm == null: _lm = StandardMaterial3D.new(); _lm.albedo_texture = load("res://assets/tex/leaves_a.webp"); _lm.uv1_scale = Vector3(.25, .5, 1); _lm.uv1_offset = Vector3(.5, .5, 0); _lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; _lm.alpha_scissor_threshold = .35; _lm.cull_mode = BaseMaterial3D.CULL_DISABLED; _lm.roughness = .8; _lm.albedo_color = Color(.75, .95, .6)
	return _lm

## its own measure: x along it, z through it
func local(p: Vector3) -> Vector2: var d := Vector2(p.x - position.x, p.z - position.z); return Vector2(d.x * cos(rotation.y) - d.y * sin(rotation.y), d.x * sin(rotation.y) + d.y * cos(rotation.y))
## how far off its near side is, straight ahead of this horse
func dist(s: Steed) -> float: var q := local(s.position); var f := local(position + s.fwd()); return (absf(q.y) - deep * .5) / maxf(absf(f.y), .3)
static func ahead(s: Steed, reach := 12.0) -> Hurdle:
	var best: Hurdle = null; var bd := reach
	for o in all:
		if o.kind == "pole" or absf(o.near.x - s.position.x) > reach + 3.0 or absf(o.near.y - s.position.z) > reach + 3.0: continue
		var q := o.local(s.position); var f := o.local(o.position + s.fwd())
		if absf(f.y) < .35 or signf(f.y) == signf(q.y): continue
		var d := (absf(q.y) - o.deep * .5) / absf(f.y); var x := q.x + f.x * d; if absf(x) < o.wide * .5 - .1 and d < bd and d > -.2: bd = d; best = o
	return best
## the horse is in the air over it: do its legs clear it?
func cross(s: Steed, was: Vector3) -> void:
	var a := local(was); var b := local(s.position); if absf(b.x) > wide * .5 + .2 or absf(b.y) > 4.0: return
	for z in ([0.0] if deep < .3 else [-deep * .5, deep * .5]):
		for leg in [[.72, 0], [-.78, 1]]:
			var o: float = leg[0] * s.size() * signf(local(position + s.fwd()).y); if signf(a.y + o - z) == signf(b.y + o - z): continue
			var k := str(s.get_instance_id()) + str(z) + str(leg[1]); if hit_by.has(k): continue
			hit_by[k] = true; var u := clampf(s.fly / maxf(s.dur, .1), 0, 1); var feet := s.position.y - position.y + .10 + .40 * pow(sin(u * PI), .7) * minf(1.0, s.leap_rise + .3); var need := tall if z == 0.0 or kind != "triple" else tall * (.6 if z * signf(local(position + s.fwd()).y) < 0.0 else 1.0)
			if feet < need and kind != "ditch": knock(s)
			elif kind == "ditch" and s.position.y < position.y + .08: hits.append(s)
func knock(s: Steed) -> void:
	hits.append(s); if not s.mute: Sound.play("knock", position + Vector3(0, tall, 0), 2.0)
	if poles.is_empty() or down >= 2 or kind == "gate" and down: return
	var p: Node3D = poles[0] if kind != "wall" else poles[clampi(int((local(s.position).x / wide + .5) * 7.0), 0, 6)]; if p.has_meta("down"): p = poles[mini(1, poles.size() - 1)]
	if p.has_meta("down"): return
	down += 1; p.set_meta("down", true); p.set_meta("was", p.transform); var go := local(position + s.fwd()).y; var tw := create_tween().set_parallel(); var y := p.position.y; var t := sqrt(y / 5.0) + .05; tw.tween_property(p, "position:z", p.position.z + signf(go) * randf_range(.7, 1.6), t * 1.5); tw.tween_property(p, "position:y", .07, t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); tw.tween_property(p, "rotation:y", randf_range(-.35, .35), t * 1.5); tw.tween_property(p, "rotation:x", signf(go) * randf_range(1.0, 4.0), t * 1.5)
	if has_meta("practice"): _again()
	if not s.mute: get_tree().create_timer(t).timeout.connect(func(): Sound.play("pole", position, 0.0))
var hits := []
## it has landed
func done(s: Steed) -> void:
	var clean := not s in hits; hits.erase(s); var k := str(s.get_instance_id()); for q in hit_by.keys(): if q.begins_with(k): hit_by.erase(q)
	over.emit(s, clean)
## at home somebody puts the pole back, once the horse is well away
func _again() -> void:
	await get_tree().create_timer(6.0).timeout
	while Game.main.pl.at().distance_to(position) < 9.0: await get_tree().create_timer(1.0).timeout
	mend()
func mend() -> void:
	down = 0; hits.clear(); hit_by.clear()
	for p: Node3D in poles:
		if p.has_meta("was"): p.transform = p.get_meta("was"); p.remove_meta("down")
