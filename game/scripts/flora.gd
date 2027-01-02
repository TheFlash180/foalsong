class_name Flora
extends Node3D
## Grass, flowers, trees, bushes and stones. Everything is placed from numbers, so nothing has to be stored.
const CELL := 64.0
## height, radius of the crown, how high it begins, limbs, leaf picture(s), size of a twig, trunk, how much it hangs, shape (0 round, 1 broad, 2 slim), warm and cool colour
const KINDS := [
	{name = "oak", h = 12.5, r = 5.6, y0 = .24, limbs = 9, sub = 6, tile = [0], card = 2.3, trunk = .42, droop = .05, shape = 0, warm = Color(1.08, 1.0, .72), cool = Color(.82, .94, .80)},
	{name = "lime", h = 14.5, r = 4.8, y0 = .20, limbs = 11, sub = 6, tile = [1], card = 2.1, trunk = .34, droop = .12, shape = 0, warm = Color(1.05, 1.02, .74), cool = Color(.78, .92, .74)},
	{name = "jacaranda", h = 10.5, r = 6.2, y0 = .30, limbs = 9, sub = 6, tile = [3, 3, 3, 2], card = 2.1, trunk = .34, droop = .10, shape = 1, warm = Color(1.06, 1.0, 1.05), cool = Color(.92, .92, 1.08)},
	{name = "fir", h = 19.0},
	{name = "apple", h = 5.2, r = 2.7, y0 = .28, limbs = 8, sub = 5, tile = [4], card = 1.25, trunk = .16, droop = .08, shape = 1, warm = Color(1.05, 1.0, .85), cool = Color(.95, 1.0, .90)},
	{name = "willow", h = 9.5, r = 5.0, y0 = .30, limbs = 10, sub = 7, tile = [5], card = 2.4, trunk = .40, droop = 1.25, shape = 1, warm = Color(1.1, 1.08, .75), cool = Color(.92, 1.04, .80)},
	{name = "maple", h = 9.5, r = 4.2, y0 = .24, limbs = 9, sub = 6, tile = [7], card = 1.9, trunk = .26, droop = .05, shape = 0, warm = Color(1.0, .92, .70), cool = Color(.95, .70, .60)},
	{name = "poplar", h = 17.0, r = 1.9, y0 = .10, limbs = 20, sub = 4, tile = [1, 0], card = 1.7, trunk = .26, droop = -.5, shape = 2, warm = Color(1.02, 1.0, .72), cool = Color(.84, .96, .78)}]
var w: World
var grass: Array[MultiMeshInstance3D] = []
var rng := RandomNumberGenerator.new()
var trees := []                  # [x, z, kind, scale]
func _init(world: World) -> void: w = world
func _ready() -> void: physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

# --- grass and flowers -----------------------------------------------------------
func _blades(count: int, segs: int, spread: float, width: float) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var r := RandomNumberGenerator.new(); r.seed = 4
	for b in count:
		var a := r.randf() * TAU; var dir := Vector3(cos(a), 0, sin(a)); var side := Vector3(-dir.z, 0, dir.x); var o := Vector3(r.randf_range(-spread, spread), 0, r.randf_range(-spread, spread)); var lean := r.randf_range(.05, .34); var hh := r.randf_range(.55, 1.0); var prev: Array = []
		for s in segs + 1:
			var k := float(s) / segs; var c := o + dir * lean * k * k; c.y = k * hh; var hw := width * (1.0 - pow(k, 1.6)) * .5; var cur: Array = [c - side * hw, c + side * hw]
			if s > 0:
				var q := [prev[0], prev[1], cur[1], cur[0]]; var u := [0.0, 1.0, 1.0, 0.0]
				for i in ([0, 1, 2, 0, 2, 3] if s < segs else [0, 1, 2]): st.set_uv(Vector2(u[i], q[i].y)); st.set_normal(Vector3.UP); st.add_vertex(q[i])
			prev = cur
	st.index(); return st.commit()
func _tuft() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 2:
		var a := PI * i / 2.0; var s := Vector3(cos(a), 0, sin(a)) * .25
		for t in [[-1, 0], [1, 0], [1, 1], [-1, 0], [1, 1], [-1, 1]]: st.set_uv(Vector2(.5 + t[0] * .5, 1.0 - t[1])); st.set_normal(Vector3.UP); st.add_vertex(s * t[0] + Vector3(0, t[1] * .50, 0))
	return st.commit()
const CUT := 5
var beds := []
var amount := 1.0
var seen_from := Vector3.INF
func grass_all() -> void:
	rng.seed = 12
	#       tile, count, mesh, near, reach, height
	for g in [[40.0, 17000, _blades(9, 3, .26, .017), 0.0, 19.0, .40], [110.0, 28000, _blades(8, 2, .5, .042), 15.5, 53.0, .43], [300.0, 34000, _blades(6, 1, 1.0, .13), 46.0, 145.0, .47], [90.0, 12000, _tuft(), 0.0, 44.0, 0.0]]:
		var side: float = g[0] / CUT; var lots := []; for i in CUT * CUT: lots.append(PackedVector3Array())
		for i in g[1]: var x: float = rng.randf() * g[0]; var z: float = rng.randf() * g[0]; lots[mini(int(x / side), CUT - 1) + CUT * mini(int(z / side), CUT - 1)].append(Vector3(x, 0, z))
		var fl: bool = g[5] == 0.0; var m := w.ground_mat("res://shaders/flowers.gdshader" if fl else "res://shaders/grass.gdshader"); m.set_shader_parameter("tile", g[0]); m.set_shader_parameter("near", g[3]); m.set_shader_parameter("reach", g[4]); m.set_shader_parameter("tall", g[5]); if fl: m.set_shader_parameter("card", load("res://assets/tex/flowers.webp"))
		var bed := {tile = g[0], near = g[3], from = g[3], reach = g[4], mat = m, lots = [], share = 1.0, at = Vector3.INF, fl = fl}; beds.append(bed)
		for l: PackedVector3Array in lots:
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = g[2]; mm.instance_count = l.size(); for i in l.size(): mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, l[i]))
			var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); grass.append(mi); bed.lots.append(mi)
func grass_amount(k: float) -> void: amount = k; seen_from = Vector3.INF
## the beds go along with the eye; each plot learns where its tufts are now, so plots behind the eye aren't drawn
func follow(at: Vector3) -> void:
	var all := seen_from == Vector3.INF; seen_from = at
	for b in beds.size():
		var q: Dictionary = beds[b]; var room: float = q.tile * .02; if not all and absf(at.x - q.at.x) < room and absf(at.z - q.at.z) < room: continue
		q.at = at; if amount != q.share: q.share = amount; for mi in q.lots: mi.multimesh.visible_instance_count = int(mi.multimesh.instance_count * amount)
		var t: float = q.tile; var s := t / CUT; var hf := t * .5; var xs := []; var zs := []
		for i in CUT:
			var x := at.x + fposmod(i * s - at.x + hf, t) - hf; var z := at.z + fposmod(i * s - at.z + hf, t) - hf
			xs.append([x, x + s] if x + s <= at.x + hf - room and x >= at.x - hf + room else [at.x - hf, at.x + hf]); zs.append([z, z + s] if z + s <= at.z + hf - room and z >= at.z - hf + room else [at.z - hf, at.z + hf])
		for i in CUT * CUT:
			var x: Array = xs[i % CUT]; var z: Array = zs[i / CUT]; var dx := maxf(maxf(x[0] - at.x, at.x - x[1]), 0.0); var dz := maxf(maxf(z[0] - at.z, at.z - z[1]), 0.0); var fx := maxf(at.x - x[0], x[1] - at.x); var fz := maxf(at.z - z[0], z[1] - at.z); var mi: MultiMeshInstance3D = q.lots[i]
			mi.visible = dx * dx + dz * dz < (q.reach + room * 1.5) * (q.reach + room * 1.5) and fx * fx + fz * fz > q.from * q.from * .55
			if mi.visible: var e := room + 2.0; var y := w.span(x[0] - e, x[1] + e, z[0] - e, z[1] + e); mi.custom_aabb = AABB(Vector3(x[0] - e, y.x, z[0] - e), Vector3(x[1] - x[0] + e * 2.0, y.y - y.x, z[1] - z[0] + e * 2.0))

# --- trees -----------------------------------------------------------------------
func _tube(st: SurfaceTool, pts: Array, rad: Array, sides: int, dark := 1.0) -> void:
	var up := Vector3(.31, .1, .94); var run := 0.0; var last := []
	for i in pts.size():
		var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized(); var a := d.cross(up).normalized(); var b := d.cross(a); var now := []; if i > 0: run += pts[i].distance_to(pts[i - 1])
		for s in sides + 1: var an := TAU * s / sides; var o := a * cos(an) + b * sin(an); now.append([pts[i] + o * rad[i], o, Vector2(float(s) / sides, run)])
		if i > 0: for s in sides: for t in [last[s], now[s + 1], last[s + 1], last[s], now[s], now[s + 1]]: st.set_normal(t[1]); st.set_uv(t[2]); st.set_color(Color(dark, 1, 1)); st.add_vertex(t[0])
		last = now
func _card(st: SurfaceTool, o: Vector3, dir: Vector3, size: float, roll: float, tile: int, mid: Vector3, r: float, green: float, droop: float, sheet: Vector2, cols: float) -> void:
	var side := dir.cross(Vector3.UP if absf(dir.y) < .95 else Vector3.RIGHT).normalized().rotated(dir, roll); var bend := side.cross(dir) * size * .12; var hw := size * .5; var pull := Vector3.DOWN * droop * size
	var rows := [[o - dir * size * .12, 0.0], [o + dir * size * .45 + bend + pull * .22, .5], [o + dir * size + pull, 1.0]]; var u0 := (tile % int(cols)) / cols; var v0 := int(tile / cols) * sheet.y
	var q := []; for x in rows: for s in [-1.0, 1.0]: q.append([x[0] + side * s * hw, Vector2(u0 + (.5 + s * .492) / cols, v0 + (1.0 - x[1] * .985) * sheet.y * .995), x[1]])
	for i in [0, 1, 3, 0, 3, 2, 2, 3, 5, 2, 5, 4]:
		var p: Vector3 = q[i][0]; var out := (p - mid) / r; var deep := clampf(Vector2(out.x, out.z).length_squared() + out.y * out.y, 0.0, 1.3); st.set_uv(q[i][1]); st.set_color(Color(clampf(.22 + deep * .50 + out.y * .22, .08, 1.0), q[i][2], green)); st.set_normal((out.normalized() + Vector3(0, .35, 0) + dir * .15).normalized()); st.add_vertex(p)
func _broad(i: int, lod: int, cards: Material, bark: Material) -> ArrayMesh:
	var K: Dictionary = KINDS[i]; var r := RandomNumberGenerator.new(); r.seed = 70 + i * 3; var h: float = K.h; var R: float = K.r; var base: float = h * K.y0; var mid := Vector3(0, lerpf(base, h, .5), 0); var hh := (h - base) * .5
	var wood := SurfaceTool.new(); wood.begin(Mesh.PRIMITIVE_TRIANGLES); var lv := SurfaceTool.new(); lv.begin(Mesh.PRIMITIVE_TRIANGLES); var T: float = K.trunk; var sides := 10 if lod == 0 else 5
	var trunk := [Vector3(0, -1.2, 0), Vector3(0, 0, 0), Vector3(r.randf_range(-.1, .1), .5, r.randf_range(-.1, .1))]; var tr := [T * 1.9, T * 1.55, T * 1.12]; var lean := Vector3(r.randf_range(-.05, .05), 0, r.randf_range(-.05, .05)); var top: float = h * (.93 if K.shape == 2 else .70)
	for s in 5: var k := (s + 1) / 5.0; var y := lerpf(.5, top, k); trunk.append(Vector3(0, y, 0) + lean * y + Vector3(r.randf_range(-.12, .12), 0, r.randf_range(-.12, .12)) * h * .03); tr.append(T * lerpf(1.0, .22, k))
	_tube(wood, trunk, tr, sides); var tips := []
	for l in K.limbs:
		var k: float = (l + .5) / K.limbs; var y := lerpf(base, top, pow(k, .8)); var a: float = l * 2.39996 + r.randf_range(-.35, .35); var o := Vector3(0, y, 0) + lean * y; var up := lerpf(.10, 1.15, k * k) + r.randf_range(-.1, .15); if K.shape == 1: up *= .72
		if K.shape == 2: up = 1.12
		var flat := Vector3(cos(a), 0, sin(a)); var dir := (flat * cos(up) + Vector3.UP * sin(up)).normalized()
		# as long as it takes to come near the outline of the crown
		var ln := 0.0
		for s in 40: ln += .06 * R; var p := (o + dir * ln - mid) / Vector3(R, hh, R); if p.length() > .84: break
		var p1 := o + dir * ln * .5 + Vector3(0, ln * .05, 0); var p2 := o + dir * ln + Vector3(0, ln * (.10 - K.droop * .15), 0); var br: float = T * lerpf(.42, .20, k); _tube(wood, [o, p1, p2], [br, br * .62, br * .22], 6 if lod == 0 else 3, .92); tips.append([p2, dir])
		for s in K.sub:
			var t := lerpf(.32, .96, (s + r.randf() * .6) / K.sub); var q := (o.lerp(p1, t * 2.0) if t < .5 else p1.lerp(p2, t * 2.0 - 1.0)); var d2 := (dir + Vector3(r.randf_range(-1, 1), r.randf_range(-.5, .75), r.randf_range(-1, 1)) * .95).normalized(); var l2 := ln * r.randf_range(.22, .46); var e := q + d2 * l2; tips.append([e, d2]); if lod == 0: _tube(wood, [q, e], [br * .34, br * .10], 4, .85); tips.append([q.lerp(e, .55), (d2 + dir).normalized()])
	if K.shape != 1: tips.append([Vector3(0, top, 0) + lean * top, Vector3.UP])
	# twigs all over the crown, in soft lumps, so it closes
	var many := 40 if K.shape == 2 else 105
	for f in many:
		var v := 1.0 - 2.0 * (f + .5) / many; var a := f * 2.39996; var d := Vector3(cos(a) * sqrt(1.0 - v * v), v, sin(a) * sqrt(1.0 - v * v)); if K.shape == 1 and v < -.35: continue
		var lump := .5 + .5 * sin(d.x * 5.1 + i) * sin(d.y * 4.3 + i * 2.0) * sin(d.z * 5.7 + i * 3.0); var q := mid + d * Vector3(R, hh, R) * (lerpf(.60, .92, lump) * (1.0 if v > -.5 else .8)) + lean * h * .5; tips.append([q, d])
	var n := 0
	for t in tips:
		n += 1
		for c in (2 if lod == 0 else 1):
			var d: Vector3 = (t[1] + (t[0] - mid).normalized() * .8 + Vector3(r.randf_range(-.6, .6), r.randf_range(-.25, .5), r.randf_range(-.6, .6))).normalized(); if K.droop > .8: d = (d + Vector3(0, .15, 0)).normalized()
			_card(lv, t[0] - d * K.card * .25, d, K.card * r.randf_range(.85, 1.25) * (1.0 if lod == 0 else 1.55), r.randf() * PI, K.tile[r.randi() % K.tile.size()], mid, maxf(R, hh), r.randf(), K.droop * .6, Vector2(.25, .5), 4.0)
	lv.set_material(cards); lv.index(); lv.generate_tangents(); var mesh := lv.commit(); wood.index(); wood.generate_tangents(); wood.set_material(bark); wood.commit(mesh); return mesh
func _fir(lod: int, cards: Material, bark: Material) -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = 41; var h: float = KINDS[3].h; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var whorls := 30 if lod == 0 else 16; var per := 8 if lod == 0 else 6
	for i in whorls:
		var k := (i + r.randf() * .5) / whorls; var y := h * lerpf(.10, .97, pow(k, .92)); var ln := h * .25 * pow(1.0 - k, .75) + h * .03; var cnt := maxi(3, int(round(per * lerpf(1.0, .55, k)))); var off := r.randf() * TAU
		for j in cnt:
			var a := off + TAU * j / cnt + r.randf_range(-.25, .25); var l := ln * r.randf_range(.78, 1.12); var dir := Vector3(cos(a), 0, sin(a)); var side := Vector3(-dir.z, 0, dir.x).rotated(dir, r.randf_range(-.45, .45)); var droop := lerpf(-.34, .55, k) + r.randf_range(-.1, .1); var o := Vector3(0, y, 0)
			var mid := o + (dir + Vector3(0, droop * .6, 0)) * l * .5; var end := o + (dir + Vector3(0, droop - .08, 0)) * l; var hw := l * .42; var cu := float(r.randi() % 3) / 3.0; var pts := [o - side * hw, o + side * hw, mid + side * hw, mid - side * hw, end + side * hw, end - side * hw]; var vv := [1.0, 1.0, .5, .5, 0.0, 0.0]; var uu := [0.0, 1.0, 1.0, 0.0, 1.0, 0.0]; var sh := [.12, .12, .62, .62, 1.0, 1.0]
			for t in [0, 1, 2, 0, 2, 3, 3, 2, 4, 3, 4, 5]: var p: Vector3 = pts[t]; st.set_uv(Vector2(cu + uu[t] / 3.0, vv[t] * .985)); st.set_color(Color(sh[t] * lerpf(.72, 1.0, k), (1.0 - vv[t]) * .4, 0)); st.set_normal((Vector3(p.x, 0, p.z).normalized() * .75 + Vector3(0, .75, 0) + dir * .1).normalized()); st.add_vertex(p)
	st.set_material(cards); st.index(); st.generate_tangents(); var mesh := st.commit(); st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); _tube(st, [Vector3(0, -1.6, 0), Vector3.ZERO, Vector3(0, .6, 0), Vector3(0, h * .3, 0), Vector3(0, h * .97, 0)], [.62, .50, .36, .24, .02], 9 if lod == 0 else 5); st.index(); st.generate_tangents(); st.set_material(bark); st.commit(mesh); return mesh
func _bush(sd: int, tile: int, cards: Material) -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = sd; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 30: var k := (i + .5) / 30.0; var a := i * 2.39996 + r.randf_range(-.3, .3); var rise := lerpf(.15, 1.4, pow(k, 1.1)); var f := Vector3(cos(a), 0, sin(a)); var d := f * cos(rise) + Vector3.UP * sin(rise); _card(st, f * r.randf_range(0.0, .3) + Vector3(0, .05, 0), d, r.randf_range(.8, 1.15), r.randf() * PI, tile, Vector3(0, .35, 0), 1.05, r.randf(), .05, Vector2(.25, .5), 4.0)
	st.set_material(cards); st.index(); st.generate_tangents(); return st.commit()
func _cross(i: int, mat: Material) -> ArrayMesh:
	var K: Dictionary = KINDS[i]; var s := span_of(i); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 3:
		var a := PI * j / 3.0; var d := Vector3(cos(a), 0, sin(a))
		for t in [[-1, 0], [1, 0], [1, 1], [-1, 0], [1, 1], [-1, 1]]: st.set_uv(Vector2((i % 4 + .5 + t[0] * .496) / 4.0, (i / 4 + 1.0 - t[1] * .992) / 2.0)); st.set_color(Color(.62 + t[1] * .38, 0, 0)); st.set_normal((d * t[0] * .7 + Vector3(0, .7, 0)).normalized()); st.add_vertex(d * t[0] * s * .5 + Vector3(0, t[1] * s - .1, 0))
	st.set_material(mat); return st.commit()
func span_of(i: int) -> float: return maxf(KINDS[i].h * 1.14, KINDS[i].get("r", KINDS[i].h * .3) * 2.6)
func cards(i: int, a := "leaves", flat := false) -> ShaderMaterial:
	var K: Dictionary = KINDS[i]; var m := ShaderMaterial.new(); m.shader = load("res://shaders/leaves.gdshader"); m.set_shader_parameter("card_a", load("res://assets/tex/%s_a.webp" % a)); if not flat: m.set_shader_parameter("card_n", load("res://assets/tex/%s_n.webp" % a))
	m.set_shader_parameter("flat_card", 1.0 if flat else 0.0)
	m.set_shader_parameter("height", K.h); m.set_shader_parameter("warm", K.get("warm", Color(.72, .95, .62))); m.set_shader_parameter("cool", K.get("cool", Color(.55, .82, .62))); m.set_shader_parameter("height_map", w.height_tex if w else null); return m
func bark(i: int) -> ShaderMaterial: var pale := i in [2, 7, 4]; var m := ShaderMaterial.new(); m.shader = load("res://shaders/bark.gdshader"); m.set_shader_parameter("height", KINDS[i].h); m.set_shader_parameter("bark_a", load("res://assets/tex/bark%s_a.jpg" % ("_pale" if pale else ""))); m.set_shader_parameter("bark_n", load("res://assets/tex/bark%s_n.jpg" % ("_pale" if pale else ""))); return m
func tree_mesh(i: int, lod: int) -> ArrayMesh:
	if lod == 2: return _cross(i, cards(i, "far", true))
	return _fir(lod, cards(3, "fir"), bark(3)) if i == 3 else _broad(i, lod, cards(i), bark(i))

## where trees were planted, before the wild ones: [x, z, kind, scale]
func _planted() -> Array:
	var out := []; var r := RandomNumberGenerator.new(); r.seed = 8; var L: Dictionary = w.land.lines
	var along := func(line: Array, gap: float, off: float, kind: int, from: float, to: float, s: float) -> void:
		var run := 0.0; var due := from
		for i in range(1, line.size()):
			var a := Vector2(line[i - 1][0], line[i - 1][1]); var b := Vector2(line[i][0], line[i][1]); run += a.distance_to(b)
			if run >= due and run <= to: due += gap; var nn := (b - a).normalized().orthogonal(); for sd in [-1.0, 1.0]: out.append([b.x + nn.x * off * sd, b.y + nn.y * off * sd, kind, s * r.randf_range(.9, 1.1)])
	along.call(L.drive, 13.0, 6.6, 2, 26.0, 185.0, .92); along.call(L.race_road, 11.0, 6.5, 7, 12.0, 70.0, .9); along.call(L.show_road, 15.0, 7.0, 1, 30.0, 270.0, .8); along.call(L.stud_road, 13.0, 6.5, 2, 20.0, 110.0, .85); along.call(L.road, 34.0, 9.5, 0, 120.0, 1600.0, .85)
	for i in 5: for j in 5: out.append([-102.0 + i * 10.5, 100.0 + j * 9.5, 4, r.randf_range(.85, 1.12)])      # the orchard
	for q in [[-24, 14, 0, 1.15], [-66, -30, 2, 1.05], [34, 18, 6, .8], [30, -52, 0, 1.0], [136, -66, 0, 1.0], [58, 108, 1, .9], [144, 172, 0, 1.0], [-140, 10, 0, 1.1], [-22, -56, 6, .85], [70, -70, 1, .8], [122, 96, 2, .9], [-338, 268, 1, .9], [-430, 300, 0, .9], [255, 372, 0, 1.0], [352, 300, 6, .9], [-352, -578, 5, 1.0], [-308, -588, 2, 1.1], [-346, -532, 4, 1.3], [-306, -536, 4, 1.2]]: out.append(q)
	var P: Array = w.land.pond; for i in 5: var a := i * 1.3 + .6; out.append([P[0] + cos(a) * (P[2] * 1.65), P[1] + sin(a) * (P[3] * 1.75), 5, r.randf_range(.75, 1.0)])
	var rv: Array = L.river; for i in range(20, rv.size() - 12, 6): if r.randf() < .75: var sd := 1.0 if r.randf() < .5 else -1.0; var d := Vector2(rv[i + 1][0] - rv[i][0], rv[i + 1][1] - rv[i][1]).normalized().orthogonal() * sd * r.randf_range(17, 23); out.append([rv[i][0] + d.x, rv[i][1] + d.y, 5, r.randf_range(.8, 1.15)])
	return out
var places := []                 # filled in by the builders before the trees: [x, z, half width, half depth] with nothing growing in them
func barred(x: float, z: float) -> bool:
	for q in places: if absf(x - q[0]) < q[2] and absf(z - q[1]) < q[3]: return true
	return false
var tree_nodes := []
var tree_mats := [[], [], []]
var bush_mats: Array[ShaderMaterial] = []
var bush_nodes := []
var wide := 48.0
func trees_all() -> void:
	rng.seed = 31; var meshes := []
	for l in (3 if ResourceLoader.exists("res://assets/tex/far_a.webp") else 2):
		meshes.append([]); for i in KINDS.size(): var m := tree_mesh(i, l); meshes[l].append(m); for s in m.get_surface_count(): tree_mats[l].append(m.surface_get_material(s))
	var cells := {}; var far := {}; var put := func(x: float, z: float, k: int, s: float) -> void:
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * rng.randf_range(.9, 1.1), s, s * rng.randf_range(.9, 1.1))); var t := Transform3D(b, Vector3(x, w.height(x, z), z)); trees.append([x, z, k, s]); w.solids.ring(x, z, KINDS[k].get("trunk", .34) * s * 1.05)
		var c := Vector3i(int(floor(x / CELL)), k, int(floor(z / CELL))); if not cells.has(c): cells[c] = []
		cells[c].append(t); c = Vector3i(int(floor(x / 256.0)), k, int(floor(z / 256.0))); if not far.has(c): far[c] = []
		far[c].append(t)
	for q in _planted(): if not barred(q[0], q[1]) and w.height(q[0], q[1]) > 4.7 and w.ground(q[0], q[1]).r < .35: put.call(float(q[0]), float(q[1]), int(q[2]), float(q[3]))
	var gl := FastNoiseLite.new(); gl.seed = 5; gl.frequency = .013; gl.fractal_octaves = 2; var kn := FastNoiseLite.new(); kn.seed = 9; kn.frequency = .0065; kn.fractal_octaves = 2; var sp := 7.4; var cnt := int(1500.0 / sp)
	for j in cnt: for i in cnt:
		var x := (i - cnt * .5 + rng.randf_range(-.46, .46)) * sp; var z := (j - cnt * .5 + rng.randf_range(-.46, .46)) * sp; var k := rng.randf(); var c := w.ground(x, z); var lone := .009 if c.r < .05 and c.a < .1 and c.g < .05 and Vector2(x, z).length() > 130.0 else 0.0
		if k > c.b * .78 * smoothstep(-.45, .05, gl.get_noise_2d(x, z)) + lone or c.r > .1 or barred(x, z): continue
		if w.height(x, z) < 5.0 or w.normal(x, z).y < .74: continue
		var f := kn.get_noise_2d(x, z) + clampf((-z - 260.0) / 500.0, -.25, .55) + rng.randf_range(-.12, .12); var kind := 3 if f > .22 else (0 if f > .02 else (1 if f > -.16 else 0)); if rng.randf() < .05 and c.b < .8: kind = 6
		if c.b < .1: kind = 0 if rng.randf() < .7 else 1
		put.call(x, z, kind, rng.randf_range(.62, 1.15))
	put.call(-10.0, 15.0, 2, .66)       # the one in the middle of the yard
	for c in cells: for l in 2: tree_nodes.append([_multi(meshes[l][c.y], cells[c], true), l])
	if meshes.size() > 2: for c in far: tree_nodes.append([_multi(meshes[2][c.y], far[c], false), 2])
	tree_reach(62.0, 165.0); print("trees ", trees.size(), " cells ", cells.size())
## near and far: where a tree of its own hands over to its coarser self, over some metres
func tree_reach(a: float, b: float) -> void:
	var bands := [Vector4(-2, -1, a - 10.0, a), Vector4(a - 10.0, a, b - 22.0, b), Vector4(b - 22.0, b, 1e7, 2e7)]; if tree_mats[2].is_empty(): bands[1].z = 1e7; bands[1].w = 2e7
	for l in 3: for m in tree_mats[l]: m.set_shader_parameter("band", bands[l])
	for t in tree_nodes:
		var m: MultiMeshInstance3D = t[0]; if t[1] == 0: m.visibility_range_end = a + wide
		elif t[1] == 1: m.visibility_range_begin = maxf(a - 10.0 - wide, 0.0); m.visibility_range_end = b + wide if tree_mats[2].size() else 0.0
	for m in bush_mats: m.set_shader_parameter("band", Vector4(-2, -1, b * .8, b))
	for m in bush_nodes: m.visibility_range_end = b + wide
func _multi(mesh: Mesh, list: Array, shadows: bool, mat: Material = null) -> MultiMeshInstance3D:
	var mid := Vector3.ZERO; for t in list: mid += t.origin
	mid /= list.size(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = list.size(); for i in list.size(): mm.set_instance_transform(i, Transform3D(list[i].basis, list[i].origin - mid))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.position = mid; if mat: mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); return mi

# --- bushes and stones --------------------------------------------------------------
func small_all() -> void:
	rng.seed = 77; var ms := []
	for i in 4: var m := cards(4 if i == 3 else [1, 0, 1][i]); m.set_shader_parameter("height", 3.0); bush_mats.append(m); ms.append(_bush(50 + i, [6, 0, 6, 4][i], m))
	var cells := {}; var sp := 6.4; var cnt := int(1440.0 / sp); var gl := FastNoiseLite.new(); gl.seed = 21; gl.frequency = .015
	for j in cnt: for i in cnt:
		var x := (i - cnt * .5 + rng.randf_range(-.5, .5)) * sp; var z := (j - cnt * .5 + rng.randf_range(-.5, .5)) * sp; var k := rng.randf(); if k > .5: continue
		var c := w.ground(x, z); var rim := 1.0 - absf(c.b - .45) * 2.0; if k > .42 * rim + .06 * smoothstep(.1, .4, gl.get_noise_2d(x, z)) or c.r > .06 or c.a > .08 or c.g > .06 or barred(x, z): continue
		var y := w.height(x, z); if y < 4.9: continue
		var key := Vector3i(int(floor(x / CELL)), rng.randi() % 3 if rng.randf() < .86 else 3, int(floor(z / CELL))); if not cells.has(key): cells[key] = []
		var s := rng.randf_range(.6, 1.7); cells[key].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(.75, 1.05), s)), Vector3(x, y - .05, z)))
	for c in cells: bush_nodes.append(_multi(ms[c.y], cells[c], true))
	tree_reach(62.0, 165.0)
## how thick the wood is over a place, 0 to 1
func canopy(x: float, z: float) -> float: return w.ground(x, z).b
