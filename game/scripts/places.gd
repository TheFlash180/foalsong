class_name Places
extends Node3D
## Everything built: Larkmead's house, barn and paddocks, the showground, the racecourse, the stud, the bridge and the glade.
const WHITE := Color(.94, .92, .87)
const CREAM := Color(.93, .86, .72)
const RED := Color(.47, .115, .085)
const ROSE := Color(.86, .42, .50)
const TEAL := Color(.23, .50, .50)
const OAK := Color(.46, .32, .20)
const DARK := Color(.24, .17, .12)
const SLATE := Color(.32, .36, .42)
const GREEN := Color(.14, .30, .20)
var w: World
var stalls := {}                 # barn name -> [{at, turn, door, open}]
var lamps: Array[OmniLight3D] = []
var spots := []                  # [name, place, how near]
var crowd_seats := {}            # venue -> [[place, facing]]
var props := {}
var font: Font
func _init(world: World) -> void: w = world
func g(x: float, z: float) -> float: return w.height(x, z)
func at(x: float, z: float, up := 0.0) -> Vector3: return Vector3(x, g(x, z) + up, z)
func build() -> void:
	font = load("res://assets/fonts/title.woff2") if ResourceLoader.exists("res://assets/fonts/title.woff2") else ThemeDB.fallback_font
	for f: Callable in [farm, showground, racecourse, stud, glade, roads]: f.call(); await get_tree().process_frame

# --- helpers ------------------------------------------------------------------------
func prop(name_: String, p: Vector3, turn := 0.0, s := 1.0, solid := 0.0, tall := 1.0) -> Node3D:
	if not props.has(name_): props[name_] = load("res://assets/props/%s.glb" % name_)
	var n: Node3D = props[name_].instantiate(); add_child(n); n.position = p; n.rotation.y = turn; n.scale = Vector3.ONE * s; if solid > 0.0: w.solids.ring(p.x, p.z, solid, p.y - 1.0, p.y + tall)
	for m in n.find_children("*", "GeometryInstance3D", true, false): m.visibility_range_end = 60.0 * maxf(s, 1.0)
	return n
## a real surface for a stone, sharp from close by
func stone(n: Node3D, moss := .6) -> void:
	for q: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in q.mesh.get_surface_count():
			var was: BaseMaterial3D = q.mesh.surface_get_material(i) as BaseMaterial3D; var m := ShaderMaterial.new(); m.shader = load("res://shaders/rock.gdshader"); m.set_shader_parameter("tex_a", load("res://assets/tex/ground_a.webp")); m.set_shader_parameter("tex_n", load("res://assets/tex/ground_n.webp")); m.set_shader_parameter("moss", moss); if was: m.set_shader_parameter("own", was.albedo_texture)
			q.set_surface_override_material(i, m)
func words(t: String, p: Vector3, turn: float, size: float, col := Color(.98, .95, .88), back := false) -> void:
	for k in ([0.0, PI] if back else [0.0]): var l := Label3D.new(); l.text = t; l.font = font; l.font_size = 96; l.pixel_size = size / 96.0; l.modulate = col; l.outline_size = 0; l.shaded = true; l.position = p; l.rotation.y = turn + k; l.double_sided = false; l.visibility_range_end = 140.0; l.position += Vector3(sin(turn + k), 0, cos(turn + k)) * .045; add_child(l)
func lamp(p: Vector3, reach := 9.0, power := 1.6, col := Color(1.0, .76, .46)) -> void: var l := OmniLight3D.new(); l.position = p; l.omni_range = reach; l.light_energy = 0.0; l.light_color = col; l.omni_attenuation = 1.2; l.set_meta("power", power); l.distance_fade_enabled = true; l.distance_fade_begin = 60.0; l.distance_fade_length = 20.0; add_child(l); lamps.append(l)
func boards(m: Make) -> MeshInstance3D: var q := m.done(self); return q
## a fence that follows the ground. style: rail (three white rails), low (arena boards), race (one round white rail), wire
func fence(m: Make, pts: Array, closed := false, style := "rail", gates := [], col := WHITE) -> void:
	var n := pts.size() if closed else pts.size() - 1; var gap: float = {rail = 2.5, low = 3.0, race = 4.0, oak = 2.6}[style]
	for i in n:
		var a: Vector2 = pts[i]; var b: Vector2 = pts[(i + 1) % pts.size()]; var L := a.distance_to(b); var k := maxi(1, int(round(L / gap)))
		for j in k:
			var p := a.lerp(b, float(j) / k); var q := a.lerp(b, float(j + 1) / k); var mid := (p + q) * .5; var shut := true; for gt in gates: if mid.distance_to(Vector2(gt[0], gt[1])) < gt[2]: shut = false
			var P := at(p.x, p.y); var Q := at(q.x, q.y); var before := (a.lerp(b, (j - .5) / k)); var by_gate := false; for gt in gates: if before.distance_to(Vector2(gt[0], gt[1])) < gt[2]: by_gate = true
			if style == "race": m.pole(P - Vector3(0, .3, 0), P + Vector3(0, 1.08, 0), .035, .035, Make.PAINT, col, 6, false)
			elif style == "low": m.box(P + Vector3(0, .5, 0), Vector3(.10, 1.1, .10), Make.PAINT, col)
			elif shut or not by_gate: m.box(P + Vector3(0, .58, 0), Vector3(.13, 1.5, .13), Make.BOARD if style == "rail" else Make.WOOD, col); if style == "rail": m.box(P + Vector3(0, 1.36, 0), Vector3(.17, .05, .17), Make.PAINT, col)
			if not shut: continue
			if style == "race": m.pole(P + Vector3(0, 1.1, 0), Q + Vector3(0, 1.1, 0), .055, .055, Make.PAINT, col, 8, false)
			elif style == "low": m.beam(P + Vector3(0, .82, 0), Q + Vector3(0, .82, 0), .05, .22, Make.BOARD, col); m.beam(P + Vector3(0, .40, 0), Q + Vector3(0, .40, 0), .05, .22, Make.BOARD, col)
			else: for h in [.42, .82, 1.22]: m.beam(P + Vector3(0, h, 0), Q + Vector3(0, h, 0), .045, .14, Make.BOARD if style == "rail" else Make.WOOD, col)
			w.solids.wall(p, q, .07, minf(P.y, Q.y) - 1.0, maxf(P.y, Q.y) + (1.25 if style != "low" else .95))
func ringed(c: Vector2, hx: float, hz: float) -> Array: return [c + Vector2(-hx, -hz), c + Vector2(hx, -hz), c + Vector2(hx, hz), c + Vector2(-hx, hz)]
func gate_posts(m: Make, p: Vector3, across: Vector2, half: float, col := WHITE) -> void:
	for s in [-1.0, 1.0]: var q = p + Vector3(across.x, 0, across.y) * half * s; q.y = g(q.x, q.z); m.box(q + Vector3(0, .8, 0), Vector3(.26, 1.9, .26), Make.BOARD, col); m.box(q + Vector3(0, 1.8, 0), Vector3(.36, .08, .36), Make.PAINT, col); m.box(q + Vector3(0, 1.88, 0), Vector3(.2, .12, .2), Make.PAINT, col); w.solids.ring(q.x, q.z, .16)
func bale(m: Make, p: Vector3, turn: float) -> void:
	m.box(p + Vector3(0, .24, 0), Vector3(1.05, .46, .5), Make.STRAW, Color(.80, .64, .30), turn); m.push(p + Vector3(0, .24, 0), turn); for s in [-.28, .28]: m.box(Vector3(s, 0, 0), Vector3(.015, .475, .515), Make.PAINT, Color(.75, .35, .25))
	m.pop()
func bales(m: Make, p: Vector3, turn: float, wide: int, deep: int, high: int) -> void:
	m.push(p, turn); for y in high: for z in deep: for x in wide - y / 2: bale(m, Vector3((x - (wide - 1) * .5) * 1.08 + (y % 2) * .2, y * .47, (z - (deep - 1) * .5) * .53), 0.03 * ((x * 7 + y * 3 + z) % 3 - 1))
	m.pop(); w.solids.box(p.x, p.z, wide * .54, deep * .27, turn, p.y - 1.0, p.y + high * .47)
func flowers_in(p: Vector3, wide: float, deep: float, n: int, turn := 0.0, sd := 1, s := .75) -> void:
	var r := RandomNumberGenerator.new(); r.seed = sd; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var o := Vector3(r.randf_range(-.5, .5) * wide, 0, r.randf_range(-.5, .5) * deep); var a := r.randf() * PI; var k := r.randi() % 8; var h := r.randf_range(.45, .7) * s
		for c in 2: var d := Vector3(cos(a + c * PI * .5), 0, sin(a + c * PI * .5)) * h * .5; for t in [[-1, 0], [1, 0], [1, 1], [-1, 0], [1, 1], [-1, 1]]: st.set_uv(Vector2((k % 4 + .5 + t[0] * .496) / 4.0, (k / 4 + 1.0 - t[1] * .992) / 2.0)); st.set_normal(Vector3.UP); st.add_vertex(o + d * t[0] + Vector3(0, t[1] * h, 0))
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = card_mat(); mi.position = p; mi.rotation.y = turn; mi.visibility_range_end = 90.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
var _cards: StandardMaterial3D
func card_mat() -> Material:
	if _cards == null: _cards = StandardMaterial3D.new(); _cards.albedo_texture = load("res://assets/tex/flowers.webp"); _cards.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; _cards.alpha_scissor_threshold = .4; _cards.cull_mode = BaseMaterial3D.CULL_DISABLED; _cards.backlight_enabled = true; _cards.backlight = Color(.3, .3, .3); _cards.roughness = .9
	return _cards
## a striped tent. Its front is +z
func tent(m: Make, p: Vector3, turn: float, wx: float, wz: float, a: Color, b: Color, wall_h := 2.4, open := true) -> void:
	m.push(p, turn); var n := int(wx / .7); var top := wall_h + minf(wx, wz) * .38
	for s in [[0.0, wx, wz], [PI, wx, wz], [PI * .5, wz, wx], [-PI * .5, wz, wx]]:
		m.push(Vector3.ZERO, s[0]); var half: float = s[1] * .5; var d: float = s[2] * .5; n = maxi(4, int(s[1] / .7))
		for i in n:
			var x0 = -half + s[1] * i / n; var x1 = -half + s[1] * (i + 1) / n; var c := a if i % 2 == 0 else b; var k0 := clampf(x0 / half, -1, 1) * maxf(half - d, 0.0) ; var k1 := clampf(x1 / half, -1, 1) * maxf(half - d, 0.0); m.count += 1
			m.quad(Vector3(x0, wall_h, d), Vector3(x1, wall_h, d), Vector3(k1, top, maxf(d - half, 0.0)), Vector3(k0, top, maxf(d - half, 0.0)), Make.CLOTH, c, [Vector2(0, 3), Vector2(.7, 3), Vector2(.7, 0), Vector2(0, 0)], true)
			m.quad(Vector3(x0, wall_h - .32, d + .02), Vector3(x1, wall_h - .32, d + .02), Vector3(x1, wall_h, d + .02), Vector3(x0, wall_h, d + .02), Make.CLOTH, b if i % 2 == 0 else a, [Vector2(0, .3), Vector2(.7, .3), Vector2(.7, 0), Vector2(0, 0)], true)
			if not (open and s[0] == 0.0 and absf(x0 + x1) < s[1] * .7): m.quad(Vector3(x0, 0, d), Vector3(x1, 0, d), Vector3(x1, wall_h, d), Vector3(x0, wall_h, d), Make.CLOTH, c, [Vector2(0, 2), Vector2(.7, 2), Vector2(.7, 0), Vector2(0, 0)], true)
		m.pop()
	for sx in [-1.0, 1.0]: for sz in [-1.0, 1.0]: m.pole(Vector3(sx * wx * .5, 0, sz * wz * .5), Vector3(sx * wx * .5, wall_h + .1, sz * wz * .5), .05, .05, Make.PAINT, WHITE)
	m.pole(Vector3(0, top - .1, 0), Vector3(0, top + .9, 0), .03, .03, Make.METAL, Color(.7, .7, .7)); m.pop(); flag(p + Vector3(0, top + .55, 0), a, .9)
	var c2 := cos(turn); var s2 := sin(turn); var f := func(x: float, z: float) -> Vector2: return Vector2(p.x + x * c2 + z * s2, p.z - x * s2 + z * c2)
	w.solids.wall(f.call(-wx * .5, -wz * .5), f.call(wx * .5, -wz * .5)); w.solids.wall(f.call(-wx * .5, -wz * .5), f.call(-wx * .5, wz * .5)); w.solids.wall(f.call(wx * .5, -wz * .5), f.call(wx * .5, wz * .5))
	if not open: w.solids.wall(f.call(-wx * .5, wz * .5), f.call(wx * .5, wz * .5))
var _flags: ShaderMaterial
func flag(p: Vector3, col: Color, size := 1.2, col2 := Color(.96, .95, .9)) -> void:
	if _flags == null: _flags = ShaderMaterial.new(); _flags.shader = load("res://shaders/flag.gdshader")
	var pm := PlaneMesh.new(); pm.size = Vector2(size, size * .62); pm.subdivide_width = 10; pm.orientation = PlaneMesh.FACE_Z; pm.center_offset = Vector3(size * .5, 0, 0); var mi := MeshInstance3D.new(); mi.mesh = pm; mi.material_override = _flags; mi.position = p; mi.rotation.y = -.5; mi.set_instance_shader_parameter("one", col); mi.set_instance_shader_parameter("two", col2); mi.set_instance_shader_parameter("size", size); mi.visibility_range_end = 260.0; add_child(mi)
func flagpole(m: Make, p: Vector3, h: float, col: Color) -> void: m.pole(p, p + Vector3(0, h, 0), .06, .035, Make.PAINT, WHITE); m.pole(p + Vector3(0, h, 0), p + Vector3(0, h + .12, 0), .07, .07, Make.METAL, Color(.9, .7, .3)); flag(p + Vector3(0, h - .5, 0), col, 1.7); w.solids.ring(p.x, p.z, .1)
func bunting(m: Make, a: Vector3, b: Vector3, cols: Array) -> void:
	var n := int(a.distance_to(b) / .42); var L := a.distance_to(b); var pr := a
	for i in range(1, n + 1):
		var k := float(i) / n; var q := a.lerp(b, k) - Vector3(0, sin(k * PI) * L * .05, 0); m.beam(pr, q, .012, .012, Make.PAINT, WHITE); if i % 1 == 0: var d := (q - pr); m.tri(pr + d * .1, pr + d * .5 + Vector3(0, -.30, 0), pr + d * .9, Make.CLOTH, cols[i % cols.size()], true)
		pr = q
const GAY := [Color(.88, .30, .42), Color(.97, .95, .88), Color(.96, .72, .24), Color(.24, .55, .62), Color(.55, .36, .68)]

# --- a stable: a long building with boxes on both sides of an aisle; its front door looks to -x ------------------
func barn(name_: String, p: Vector3, turn: float, n: int, skin: int, col: Color, roof_layer: int, roof_col: Color, wood := Color(.56, .45, .33)) -> void:
	var m := Make.new(); m.push(p, turn); var L := 4.0 * n + 5.0; var hx := L * .5; var hz := 6.5; var e := 3.5; var rise := 3.7; var holes := []; for i in n: var x := -hx + 7.0 + 4.0 * i; holes.append([x - .55, x + .55, 1.45, 2.45])
	for s in [1.0, -1.0]:
		var hs := holes.map(func(q): return [-q[1], -q[0], q[2], q[3]]) if s < 0.0 else holes; m.push(Vector3(0, 0, s * hz), 0.0 if s > 0.0 else PI); m.wall(-hx, hx, -.8, e, skin, col, hs, false, skin == Make.BOARD); m.pop(); m.push(Vector3(0, 0, s * (hz - .16)), PI if s > 0.0 else 0.0); m.wall(-hx, hx, 0, e, Make.WOOD, wood, holes.map(func(q): return [-q[1], -q[0], q[2], q[3]]) if s > 0.0 else holes); m.pop()
		if skin != Make.STONE: m.box(Vector3(0, .1, s * (hz + .03)), Vector3(L + .1, .5, .1), Make.STONE, Color(.55, .52, .47))
		for q in holes:
			var c := Vector3((q[0] + q[1]) * .5, 1.95, s * (hz - .06)); for k in [-1.0, 1.0]: m.box(c + Vector3(k * .58, 0, 0), Vector3(.1, 1.1, .3), Make.PAINT, WHITE); m.box(c + Vector3(0, k * .53, 0), Vector3(1.26, .1, .3), Make.PAINT, WHITE)
			for k in [-1.0, 1.0]: m.box(c + Vector3(k * .92, 0, s * .12), Vector3(.56, 1.05, .05), Make.BOARD, WHITE if skin == Make.BOARD else TEAL)
	for s in [-1.0, 1.0]:      # the two ends
		var door := [[-1.8, 1.8, -.8, 3.1]]; m.push(Vector3(s * hx, 0, 0), PI * .5 * s); m.wall(-hz, hz, -.8, e, skin, col, door, false, skin == Make.BOARD); m.tri(Vector3(-hz, e, 0), Vector3(hz, e, 0), Vector3(0, e + rise, 0), skin, col); m.box(Vector3(0, 4.6, .04), Vector3(1.5, 1.5, .08), Make.BOARD, WHITE); m.box(Vector3(0, 4.6, .09), Vector3(1.9, .09, .05), Make.PAINT, col, 0.0, 0.0); m.push(Vector3(0, 4.6, .09)); m.beam(Vector3(-.7, -.7, 0), Vector3(.7, .7, 0), .05, .1, Make.PAINT, col); m.beam(Vector3(.7, -.7, 0), Vector3(-.7, .7, 0), .05, .1, Make.PAINT, col); m.pop()
		for k in [-1.0, 1.0]:
			m.box(Vector3(k * 1.88, 1.55, 0), Vector3(.16, 3.2, .3), Make.PAINT, WHITE); m.push(Vector3(k * 2.85, 1.5, .1)); m.box(Vector3.ZERO, Vector3(1.8, 3.1, .07), Make.BOARD, col.lightened(.08)); for y in [-1.4, 0.0, 1.4]: m.box(Vector3(0, y, .05), Vector3(1.8, .14, .04), Make.PAINT, WHITE)
			m.beam(Vector3(-.85, -1.4, .05), Vector3(.85, 0, .05), .04, .12, Make.PAINT, WHITE); m.beam(Vector3(.85, 0, .05), Vector3(-.85, 1.4, .05), .04, .12, Make.PAINT, WHITE); m.pop()
		m.box(Vector3(0, 3.2, 0), Vector3(3.95, .2, .32), Make.PAINT, WHITE); m.box(Vector3(0, 3.3, .22), Vector3(7.6, .08, .1), Make.METAL, Color(.25, .25, .27)); m.pop(); m.push(Vector3(s * (hx - .16), 0, 0), -PI * .5 * s); m.wall(-hz, hz, 0, e, Make.WOOD, wood, door); m.tri(Vector3(-hz, e, 0), Vector3(hz, e, 0), Vector3(0, e + rise, 0), Make.WOOD, wood); m.pop()
	m.roof(L + 1.2, hz, rise, e, roof_layer, roof_col); m.push(Vector3.ZERO, PI); m.roof(L + 1.2, hz, rise, e, roof_layer, roof_col); m.pop(); m.box(Vector3(0, e + rise + .16, 0), Vector3(L + 1.3, .14, .4), Make.PAINT, roof_col.darkened(.3))
	m.quad(Vector3(-hx, .04, hz), Vector3(hx, .04, hz), Vector3(hx, .04, -hz), Vector3(-hx, .04, -hz), Make.COBBLE, Color(.52, .48, .42), [Vector2(0, 13), Vector2(L, 13), Vector2(L, 0), Vector2(0, 0)])
	# a little tower for the air, with a weather vane
	m.push(Vector3(0, e + rise + .1, 0)); m.box(Vector3(0, .5, 0), Vector3(1.5, 1.3, 1.5), Make.BOARD, WHITE)
	for k in 4:
		m.push(Vector3.ZERO, k * PI * .5); for y in 4: m.box(Vector3(0, .35 + y * .18, .76), Vector3(1.0, .06, .05), Make.PAINT, TEAL, 0, .5)
		m.tri(Vector3(-.95, 1.1, .95), Vector3(.95, 1.1, .95), Vector3(0, 2.1, 0), roof_layer, roof_col); m.pop()
	m.pole(Vector3(0, 2.0, 0), Vector3(0, 3.2, 0), .025, .015, Make.METAL, Color(.8, .62, .28)); m.box(Vector3(0, 2.85, 0), Vector3(1.0, .05, .03), Make.METAL, Color(.8, .62, .28), .7); m.pop()
	var list := []; var f := func(x: float, z: float) -> Vector2: var q := m.T * Vector3(x, 0, z); return Vector2(q.x, q.z)
	for i in n + 1:      # frames that hold the roof
		var x := -hx + 5.0 + 4.0 * i; if i == n: x -= .16
		for s in [-1.0, 1.0]: m.box(Vector3(x, 1.75, s * 2.3), Vector3(.18, 3.5, .18), Make.WOOD, wood.darkened(.25)); m.beam(Vector3(x, e, s * hz), Vector3(x, e + rise - .1, 0), .14, .2, Make.WOOD, wood.darkened(.3)); m.beam(Vector3(x, 2.7, s * 2.3), Vector3(x, 3.45, s * 1.5), .1, .12, Make.WOOD, wood.darkened(.25)); w.solids.ring(f.call(x, s * 2.3).x, f.call(x, s * 2.3).y, .12)
		m.box(Vector3(x, 3.5, 0), Vector3(.18, .22, hz * 2.0), Make.WOOD, wood.darkened(.3)); m.box(Vector3(x, 3.5 + rise * .5, 0), Vector3(.14, rise, .14), Make.WOOD, wood.darkened(.3))
	for s in [-1.0, 1.0]:
		for i in n + 1:      # walls between the boxes
			var x := -hx + 5.0 + 4.0 * i - (.08 if i == n else 0.0); m.box(Vector3(x, .75, s * 4.4), Vector3(.09, 1.5, 4.0), Make.WOOD, wood); m.box(Vector3(x, 2.35, s * 4.4), Vector3(.07, .07, 4.0), Make.METAL, Color(.2, .2, .22)); for k in 24: m.pole(Vector3(x, 1.5, s * 2.5 + s * k * .165), Vector3(x, 2.32, s * 2.5 + s * k * .165), .011, .011, Make.METAL, Color(.2, .2, .22), 4, false)
			w.solids.wall(f.call(x, s * 2.3), f.call(x, s * 6.4), .08)
		for i in n:
			var x := -hx + 7.0 + 4.0 * i; var z: float = s * 2.3; var wx := x + .8; m.box(Vector3(wx, .66, z), Vector3(2.3, 1.32, .09), Make.WOOD, wood); m.box(Vector3(wx, 1.34, z), Vector3(2.3, .06, .12), Make.METAL, Color(.2, .2, .22)); m.box(Vector3(wx, 2.35, z), Vector3(2.3, .07, .1), Make.METAL, Color(.2, .2, .22)); for k in 15: m.pole(Vector3(wx - 1.08 + k * .155, 1.34, z), Vector3(wx - 1.08 + k * .155, 2.34, z), .011, .011, Make.METAL, Color(.2, .2, .22), 4, false)
			w.solids.wall(f.call(x - .35, z), f.call(x + 1.95, z), .08); m.box(Vector3(x - 1.86, 1.2, z), Vector3(.12, 2.4, .14), Make.WOOD, wood.darkened(.2))
			# straw, manger and a net of hay
			m.quad(Vector3(x - 1.9, .10, s * 4.4 + 1.95), Vector3(x + 1.9, .10, s * 4.4 + 1.95), Vector3(x + 1.9, .10, s * 4.4 - 1.95), Vector3(x - 1.9, .10, s * 4.4 - 1.95), Make.STRAW, Color(.80, .66, .34), [Vector2(i, 3.9), Vector2(3.8 + i, 3.9), Vector2(3.8 + i, 0), Vector2(i, 0)])
			for k in 9: var a := k * 2.4 + i; m.push(Vector3(x + cos(a) * (.4 + k * .16), .09, s * 4.4 + sin(a) * (.4 + k * .16)), a, 0.0); m.box(Vector3.ZERO, Vector3(.9, .09, .5), Make.STRAW, Color(.82, .68, .36), 0, .06, "-y"); m.pop()
			m.box(Vector3(x + 1.5, .85, s * 6.0), Vector3(.75, .35, .5), Make.WOOD, wood.darkened(.15)); m.box(Vector3(x + 1.5, 1.03, s * 6.0), Vector3(.6, .02, .36), Make.STRAW, Color(.70, .56, .28))
			var door := Node3D.new(); add_child(door); var dm := Make.new(); dm.box(Vector3(.72, .68, 0), Vector3(1.42, 1.22, .06), Make.WOOD, wood.lightened(.1)); for y in [.2, 1.18]: dm.box(Vector3(.72, y, 0), Vector3(1.44, .12, .10), Make.PAINT, TEAL if name_ == "home" else ROSE)
			dm.beam(Vector3(.1, .22, .045), Vector3(1.34, 1.14, .045), .03, .1, Make.PAINT, TEAL if name_ == "home" else ROSE); dm.beam(Vector3(.1, .22, -.045), Vector3(1.34, 1.14, -.045), .03, .1, Make.PAINT, TEAL if name_ == "home" else ROSE); dm.box(Vector3(1.32, 1.0, 0), Vector3(.12, .05, .16), Make.METAL, Color(.7, .6, .35)); dm.done(door)
			var o := m.T * Vector3(x - 1.8, 0, z); door.position = o; door.rotation.y = turn; var a2: Vector2 = f.call(x - 1.8, z); var b2: Vector2 = f.call(x - .36, z); var c3 := m.T * Vector3(x, .1, s * 4.5); list.append({at = c3, turn = turn + (PI if s > 0.0 else 0.0), door = door, side = s, a = a2, b = b2, solid = w.solids.wall(a2, b2, .06, p.y - 1.0, p.y + 1.3), open = 0.0, want = 0.0, front = m.T * Vector3(x - 1.1, 0, s * 1.2), sign = m.T * Vector3(x + .8, 1.05, z - s * .08), sign_turn = turn + (PI if s > 0.0 else 0.0)})
	stalls[name_] = list
	# the room at the front: saddles on one side, feed on the other
	for k in 3: for y in 2: m.pole(Vector3(-hx + 1.2 + k * 1.4, 1.2 + y * .85, -hz + .2), Vector3(-hx + 1.2 + k * 1.4, 1.25 + y * .85, -hz + .85), .09, .09, Make.WOOD, wood.lightened(.1))
	m.box(Vector3(-hx + 2.6, .45, hz - .6), Vector3(3.6, .9, .8), Make.WOOD, wood); m.box(Vector3(-hx + 2.6, .93, hz - .6), Vector3(3.7, .06, .9), Make.PAINT, TEAL)
	for s in [-1.0, 1.0]: w.solids.wall(f.call(-hx, s * hz), f.call(hx, s * hz), .12); w.solids.wall(f.call(s * hx, -hz), f.call(s * hx, -1.85), .12); w.solids.wall(f.call(s * hx, 1.85), f.call(s * hx, hz), .12)
	w.solids.wall(f.call(-hx + .8, hz - .6), f.call(-hx + 4.4, hz - .6), .45)
	for i in range(0, n + 1, 2): var x := -hx + 3.0 + 4.0 * i; m.pole(Vector3(x, 3.4, 0), Vector3(x, 2.95, 0), .01, .01, Make.METAL, Color(.2, .2, .2)); m.pole(Vector3(x, 2.7, 0), Vector3(x, 2.95, 0), .16, .05, Make.METAL, Color(.18, .22, .2)); m.pole(Vector3(x, 2.62, 0), Vector3(x, 2.72, 0), .07, .09, Make.LAMP, Color(1.0, .82, .55)); lamp(m.T * Vector3(x, 2.5, 0), 9.0, 1.5); lamps[-1].set_meta("low", .55)
	for s in [-1.0, 1.0]:      # a lantern over each door, so the red shows at night
		var y := 3.95; m.beam(Vector3(s * hx, y + .18, 0), Vector3(s * (hx + .62), y + .24, 0), .03, .03, Make.METAL, Color(.14, .15, .15)); m.pole(Vector3(s * (hx + .58), y - .02, 0), Vector3(s * (hx + .58), y + .22, 0), .20, .05, Make.METAL, Color(.14, .15, .15)); m.pole(Vector3(s * (hx + .58), y - .11, 0), Vector3(s * (hx + .58), y - .01, 0), .07, .09, Make.LAMP, Color(1.0, .82, .55)); lamp(m.T * Vector3(s * (hx + .95), y - .1, 0), 12.0, 2.4)
	insides.append([m.T.affine_inverse(), hx, hz]); w.flora_bar(p, L if absf(cos(turn)) > .7 else 13.0, 13.0 if absf(cos(turn)) > .7 else L); m.pop(); boards(m)
var insides := []
func inside(p: Vector3) -> bool:
	for q in insides: var l: Vector3 = q[0] * p; if absf(l.x) < q[1] and absf(l.z) < q[2] and l.y < 6.0 and l.y > -1.0: return true
	return false

func farm() -> void:
	barn("home", at(20, -10), 0.0, 6, Make.BOARD, RED, Make.TILE, SLATE); house(at(-36, -18), PI * .5)
	var m := Make.new(); var h := g(0, 0)
	# paddocks. Their gates look to the yard
	fence(m, ringed(Vector2(96, -34), 37, 32), true, "rail", [[59, -10, 1.8]]); fence(m, ringed(Vector2(100, 140), 48, 37), true, "rail", [[52, 122, 1.8]]); fence(m, ringed(Vector2(-116, 30), 30, 30), true, "rail", [[-86, 24, 1.8]])
	fence(m, ringed(Vector2(42, 66), 31.6, 19.6), true, "low", [[42, 46.4, 2.2]]); gate_posts(m, at(42, 46.4), Vector2(1, 0), 2.2); var L := {"A": [73.2, 66, -90], "K": [62, 85.2, 180], "E": [42, 85.2, 180], "H": [22, 85.2, 180], "C": [10.8, 66, 90], "M": [22, 46.8, 0], "B": [36, 46.8, 0], "F": [62, 46.8, 0]}
	for k in L: var q: Array = L[k]; m.box(at(q[0], q[1], .5), Vector3(.42, .5, .42), Make.PAINT, WHITE); words(k, at(q[0], q[1], .52), deg_to_rad(q[2]), .34, DARK, true)
	var ring := []; for i in 28: ring.append(Vector2(100, 62) + Vector2.from_angle(TAU * i / 28) * 9.7)
	fence(m, ring, true, "oak", [[90.4, 61.0, 1.6]], OAK)
	fence(m, [Vector2(-14, 38), Vector2(-14, 26), Vector2(-24, 26), Vector2(-24, 4), Vector2(-64, 4), Vector2(-64, -46), Vector2(-20, -46), Vector2(-20, -28)], false, "rail", [[-24, -2, 3], [-14, 32, 2.0], [-20, -28, 4]])
	# the gate at the road
	gate_posts(m, at(-19, 205), Vector2(1, 0), 3.4); var a := at(-19, 205); for s in [-3.4, 3.4]: m.box(a + Vector3(s, 2.6, 0), Vector3(.2, 3.4, .2), Make.WOOD, DARK)
	m.box(a + Vector3(0, 4.25, 0), Vector3(7.6, .3, .24), Make.WOOD, DARK); m.box(a + Vector3(0, 3.65, 0), Vector3(3.9, .8, .08), Make.BOARD, TEAL); words("Larkmead", a + Vector3(0, 3.66, 0), 0.0, .72, Color(.99, .94, .82), true)
	# about the yard
	bales(m, at(10, -21), 0.0, 5, 2, 4); bales(m, at(15.5, -20.6), .1, 2, 1, 2); bales(m, at(41, 2), PI * .5, 3, 2, 3)
	m.push(at(2.5, 6)); m.box(Vector3(0, .35, 0), Vector3(2.4, .7, .9), Make.STONE, Color(.60, .57, .52)); m.box(Vector3(0, .71, 0), Vector3(2.1, .02, .62), Make.GLASS, Color(.16, .26, .30)); m.pole(Vector3(-1.05, 0, -.6), Vector3(-1.05, 1.25, -.6), .06, .05, Make.METAL, Color(.18, .34, .28)); m.beam(Vector3(-1.05, 1.15, -.6), Vector3(-1.05, 1.0, -.1), .06, .06, Make.METAL, Color(.18, .34, .28)); m.pop(); w.solids.box(2.5, 6, 1.25, .5, 0.0, h - 1, h + .75)
	_yard(m)
	hitch(m, at(-3, -7), 0.0); hitch(m, at(-3, -12), 0.0)
	# hens' house and garden
	m.push(at(-12, -38), .5); m.box(Vector3(0, 1.05, 0), Vector3(2.4, 1.3, 1.7), Make.BOARD, Color(.93, .78, .42), 0.0, 0.0); for x in [-1.05, 1.05]: for z in [-.7, .7]: m.box(Vector3(x, .25, z), Vector3(.12, .6, .12), Make.WOOD, OAK)
	m.push(Vector3(0, 0, 0)); m.roof(2.8, .85, .75, 1.7, Make.TILE, Color(.55, .28, .22), .06, .25); m.push(Vector3.ZERO, PI); m.roof(2.8, .85, .75, 1.7, Make.TILE, Color(.55, .28, .22), .06, .25); m.pop(); m.pop(); for s in [-1.0, 1.0]: m.push(Vector3(s * 1.2, 0, 0), s * PI * .5); m.tri(Vector3(-.85, 1.7, 0), Vector3(.85, 1.7, 0), Vector3(0, 2.45, 0), Make.BOARD, Color(.93, .78, .42)); m.pop()
	m.box(Vector3(0, .95, .86), Vector3(.5, .7, .04), Make.PAINT, DARK); m.beam(Vector3(0, .6, .9), Vector3(0, .02, 2.0), .4, .04, Make.WOOD, OAK); m.pop(); w.solids.ring(-12, -38, 1.4)
	for i in 4: m.box(at(-47 + i * 4.0, 1, .2), Vector3(2.8, .4, 1.4), Make.WOOD, OAK); m.box(at(-47 + i * 4.0, 1, .39), Vector3(2.6, .06, 1.2), Make.PLASTER, Color(.20, .14, .09)); flowers_in(at(-47 + i * 4.0, 1, .4), 2.4, 1.0, 26, 0.0, i + 3, .8); w.solids.box(-47 + i * 4.0, 1, 1.4, .7, 0.0, h - 1, h + .5)
	# a line for the washing
	for x in [-52.0, -46.0]: m.pole(at(x, -38), at(x, -38, 2.0), .05, .05, Make.WOOD, OAK); m.box(at(x, -38, 1.95), Vector3(.08, .08, 1.0), Make.WOOD, OAK)
	m.beam(at(-52, -37.6, 1.95), at(-46, -37.6, 1.95), .012, .012, Make.PAINT, WHITE); for q in [[-51.2, .8, 1.1, WHITE], [-50.2, .55, .7, ROSE], [-49.3, .9, 1.2, Color(.62, .74, .84)], [-48.0, .5, .6, Color(.96, .82, .42)], [-47.2, .8, .9, WHITE]]: m.count += 1; m.quad(at(q[0], -37.6, 1.95 - q[2]), at(q[0] + q[1], -37.6, 1.95 - q[2]), at(q[0] + q[1], -37.6, 1.95), at(q[0], -37.6, 1.95), Make.CLOTH, q[3], [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)], true)
	for q in [[-20.5, 8], [-9, 24], [6, 25], [36, -20], [-20, -24]]: m.pole(at(q[0], q[1], -.2), at(q[0], q[1], 3.0), .06, .045, Make.PAINT, GREEN); m.pole(at(q[0], q[1], 3.0), at(q[0], q[1], 3.35), .10, .17, Make.LAMP, Color(1.0, .80, .52)); m.pole(at(q[0], q[1], 3.35), at(q[0], q[1], 3.55), .22, .03, Make.PAINT, GREEN); lamp(at(q[0], q[1], 3.2), 13.0, 2.2); w.solids.ring(q[0], q[1], .1)
	shelter(m, at(122, -56), PI); shelter(m, at(136, 164), PI); shelter(m, at(-138, 8), 0.0); for q in [[70, -58], [60, 170], [-94, 52]]: m.push(at(q[0], q[1])); m.box(Vector3(0, .3, 0), Vector3(1.9, .6, .7), Make.METAL, Color(.55, .58, .60)); m.box(Vector3(0, .57, 0), Vector3(1.75, .04, .56), Make.GLASS, Color(.16, .26, .30)); m.pop(); w.solids.box(q[0], q[1], .95, .35, 0.0, g(q[0], q[1]) - 1, g(q[0], q[1]) + .6)
	trailer(m, at(30, 16), .3, ROSE); mounting(m, at(-1, 1)); mounting(m, at(38, 43)); boards(m)
	for q in [["wooden_bucket_01", 0.6, 7.2, 1.0, .22], ["wooden_bucket_02", 1.4, 7.4, 1.0, .22], ["wooden_barrels_01", 3.4, -20.2, 1.0, .7], ["wicker_basket_01", -13.4, -35.6, 1.0, .25], ["wooden_crate_01", 4.6, -19.2, 1.0, .4], ["watering_can_metal_01", -45, 2.4, 1.0, .2], ["wooden_picnic_table", -27, -34, 1.0, 1.1], ["wooden_broom", 4.7, -5.6, 1.0, 0.0], ["garden_gnome", -29.0, -7.6, 1.0, .15], ["rubber_boots", -30.4, -22.6, 1.0, 0.0], ["painted_wooden_bench", 4.0, -3.0, 1.0, .5], ["hand_truck", 5.0, -17.4, 1.0, .35], ["wine_barrel_01", -23.0, -12.0, 1.0, .4], ["ladder_sectioned_01", 36.4, -3.0, 1.0, .3], ["planter_pot_clay", -29.6, -13.0, 1.4, .25], ["planter_pot_clay", -29.6, -23.0, 1.4, .25]]: prop(q[0], at(q[1], q[2], .02), q[1] * 1.7, q[3], q[4])
	flowers_in(at(-29.6, -13, .4), .35, .35, 7, 0, 21); flowers_in(at(-29.6, -23, .4), .35, .35, 7, 0, 22); flowers_in(at(-29.2, -9.4), 1.0, 4.4, 40, 0, 23); flowers_in(at(-29.2, -26.6), 1.0, 4.4, 40, 0, 24)
	for q in [["wooden_bucket_01", 7.2, -14.8, .0], ["wooden_crate_02", 9.0, -15.2, .0], ["metal_jug", 9.6, -4.6, .95], ["wicker_basket_01", 8.2, -4.4, .95], ["wooden_barrels_01", 6.6, -15.6, .0]]: prop(q[0], at(q[1], q[2], q[3]), q[1], .9)
	spots.append_array([["feed", at(8, -5.4), 1.8], ["tack", at(8, -15.2), 1.9], ["home", at(-28.6, -18), 2.0], ["water", at(2.5, 6), 2.0], ["hens", at(-12, -38), 2.6], ["gate", at(-19, 205), 4.0]])
## what makes a yard somebody's: a tree with a seat round it, flowers under the windows, a barrow left standing
func _yard(m: Make) -> void:
	var c := at(-10, 15); var h := c.y; var st := Color(.66, .62, .56)
	for i in 30: var a := TAU * i / 30.0; m.box(c + Vector3(cos(a) * 4.55, .10, sin(a) * 4.55), Vector3(.92, .42, .34), Make.STONE, st.darkened(.05 * (i % 3)), -a + PI * .5)
	for i in 6: var a := TAU * i / 6.0; var b := a + TAU / 6.0; var p := Vector3(cos(a), 0, sin(a)); var q := Vector3(cos(b), 0, sin(b)); m.beam(c + p * .95 + Vector3(0, .48, 0), c + q * .95 + Vector3(0, .48, 0), .46, .06, Make.WOOD, Color(.80, .74, .64)); m.pole(c + p * .95 + Vector3(0, -.1, 0), c + p * .95 + Vector3(0, .46, 0), .045, .045, Make.METAL, Color(.12, .13, .13))
	for i in 9: var a := TAU * i / 9.0 + .2; flowers_in(c + Vector3(cos(a) * 3.7, .02, sin(a) * 3.7), 2.3, .75, 22, -a + PI * .5, 60 + i, .72)
	w.solids.ring(-10, 15, 4.7, h - 1, h + .32); w.solids.ring(-10, 15, 1.2, h - 1, h + .5)
	# flowers along the sunny side of the barn, and a few barrels sawn in half
	for i in 5: flowers_in(at(9.2 + i * 5.4, -2.2, -.02), 5.0, 1.3, 52, 0.0, 80 + i, .82)
	for i in 28: m.box(at(6.8 + i * .98, -.85, .04), Vector3(.93, .26, .22), Make.STONE, st.darkened(.04 * (i % 4)), .02 * (i % 3 - 1))
	for q in [[4.2, -13.6], [4.2, -6.4], [36.0, -13.4], [36.0, -6.6], [-27.4, -14.6], [-27.4, -21.4]]:
		var b := at(q[0], q[1]); m.pole(b, b + Vector3(0, .24, 0), .30, .36, Make.WOOD, Color(.62, .44, .28), 14, false); m.pole(b + Vector3(0, .24, 0), b + Vector3(0, .5, 0), .36, .37, Make.WOOD, Color(.62, .44, .28), 14, false); m.pole(b + Vector3(0, .40, 0), b + Vector3(0, .44, 0), .35, .35, Make.PLASTER, Color(.20, .14, .09), 14)
		for y in [.10, .38]: m.pole(b + Vector3(0, y, 0), b + Vector3(0, y + .045, 0), .335 + y * .11, .34 + y * .11, Make.METAL, Color(.28, .27, .27), 14, false)
		flowers_in(b + Vector3(0, .42, 0), .5, .5, 13, 0.0, int(q[0] * 7 + q[1]) + 400, .72); w.solids.ring(q[0], q[1], .36, h - 1, h + .5)
	# stones laid before the doors
	m.box(at(3.0, -10, .0), Vector3(5.2, .06, 6.6), Make.COBBLE, Color(.58, .54, .48)); m.box(at(36.6, -10, .0), Vector3(4.2, .06, 6.6), Make.COBBLE, Color(.58, .54, .48))
	# a wheelbarrow of straw and a fork beside it
	m.push(at(6.5, -19.2), 2.3); m.beam(Vector3(0, .52, -.42), Vector3(0, .46, .46), .62, .05, Make.PAINT, TEAL); for s in [-1.0, 1.0]: m.beam(Vector3(s * .33, .62, -.46), Vector3(s * .30, .60, .48), .04, .28, Make.PAINT, TEAL); m.beam(Vector3(s * .24, .50, 1.35), Vector3(s * .12, .36, -.72), .045, .05, Make.WOOD, OAK); m.beam(Vector3(s * .24, .46, .55), Vector3(s * .30, 0, .66), .04, .04, Make.METAL, Color(.2, .2, .2))
	m.pole(Vector3(-.05, .22, -.76), Vector3(.05, .22, -.76), .22, .22, Make.PAINT, Color(.07, .07, .075), 14); m.box(Vector3(0, .68, 0), Vector3(.56, .22, .8), Make.STRAW, Color(.84, .70, .36), .1); m.box(Vector3(0, .82, .05), Vector3(.38, .16, .5), Make.STRAW, Color(.88, .74, .40), .5); m.pop(); w.solids.box(6.5, -19.2, .4, .8, 2.3, h - 1, h + .8)
	# a cart wheel against the wall, and flags over the big door
	m.push(at(4.95, -4.6, .62), PI * .5, -.16); for i in 16: var a := TAU * i / 16.0; var b := a + TAU / 16.0; m.beam(Vector3(cos(a), sin(a), 0) * .60, Vector3(cos(b), sin(b), 0) * .60, .07, .08, Make.WOOD, OAK); if i % 2: m.beam(Vector3.ZERO, Vector3(cos(a), sin(a), 0) * .58, .045, .045, Make.WOOD, OAK)
	m.pop(); bunting(m, at(4.9, -16.2, 4.0), at(4.9, -10, 5.4), [ROSE, WHITE, TEAL, Color(.96, .80, .34)]); bunting(m, at(4.9, -10, 5.4), at(4.9, -3.8, 4.0), [ROSE, WHITE, TEAL, Color(.96, .80, .34)])
func hitch(m: Make, p: Vector3, turn: float) -> void:
	m.push(p, turn); for x in [-1.3, 1.3]: m.pole(Vector3(x, -.2, 0), Vector3(x, 1.15, 0), .08, .07, Make.WOOD, OAK)
	m.pole(Vector3(-1.6, 1.05, 0), Vector3(1.6, 1.05, 0), .055, .055, Make.WOOD, OAK); m.pop(); w.solids.box(p.x, p.z, 1.5, .1, turn, p.y - 1, p.y + 1.2)
func mounting(m: Make, p: Vector3) -> void:
	for i in 3:      # three oak treads between painted sides
		var y := .22 * (i + 1); var z := -.24 + i * .26; m.box(p + Vector3(0, y, z), Vector3(.74, .045, .30), Make.WOOD, OAK); m.box(p + Vector3(0, y - .12, z - .12), Vector3(.60, .19, .03), Make.WOOD, DARK)
		for s in [-1.0, 1.0]: m.box(p + Vector3(s * .32, y * .5 - .05, z), Vector3(.05, y + .08, .27), Make.PAINT, TEAL)
	for y in [.18, .46]: m.box(p + Vector3(0, y, .40), Vector3(.60, .09, .03), Make.WOOD, OAK)
	w.solids.box(p.x, p.z + .2, .36, .45, 0.0, p.y - 1, p.y + .66)
func shelter(m: Make, p: Vector3, turn: float) -> void:
	m.push(p, turn); m.push(Vector3(0, 0, -1.8), 0.0); m.wall(-3, 3, -.3, 2.3, Make.WOOD, OAK, [], true); m.pop(); for s in [-1.0, 1.0]: m.push(Vector3(s * 3, 0, 0), PI * .5); m.wall(-1.8, 1.8, -.3, 2.3, Make.WOOD, OAK, [], true); m.pop(); m.box(Vector3(s * 3, 1.3, 1.8), Vector3(.16, 2.9, .16), Make.WOOD, DARK)
	m.beam(Vector3(0, 2.35, -2.1), Vector3(0, 2.85, 2.3), 6.6, .1, Make.IRON, Color(.42, .30, .26)); m.pop(); var c := Vector2.from_angle(-turn); var u := Vector2(-c.y, c.x); var o := Vector2(p.x, p.z); w.solids.wall(o - c * 3 - u * 1.8, o + c * 3 - u * 1.8); w.solids.wall(o - c * 3 - u * 1.8, o - c * 3 + u * 1.8); w.solids.wall(o + c * 3 - u * 1.8, o + c * 3 + u * 1.8)
func trailer(m: Make, p: Vector3, turn: float, col: Color) -> void:
	m.push(p, turn); m.box(Vector3(0, 1.35, 0), Vector3(1.9, 1.7, 3.2), Make.PAINT, WHITE); m.box(Vector3(0, .85, 0), Vector3(1.94, .5, 3.24), Make.PAINT, col); m.box(Vector3(0, 2.25, 0), Vector3(1.8, .12, 3.1), Make.PAINT, WHITE); m.box(Vector3(0, 1.8, -1.3), Vector3(1.6, .5, .8), Make.GLASS, Color(.12, .16, .20)); m.box(Vector3(0, .45, 0), Vector3(1.6, .14, 3.3), Make.METAL, Color(.3, .3, .32)); m.beam(Vector3(0, .45, -1.6), Vector3(0, .5, -2.9), .1, .1, Make.METAL, Color(.35, .35, .37)); m.pole(Vector3(0, 0, -2.7), Vector3(0, .5, -2.7), .04, .04, Make.METAL, Color(.3, .3, .3))
	for s in [-1.0, 1.0]: for z in [-.4, .45]: m.pole(Vector3(s * .86, .34, z), Vector3(s * 1.08, .34, z), .34, .34, Make.PAINT, Color(.05, .05, .055), 14); m.pole(Vector3(s * 1.07, .34, z), Vector3(s * 1.10, .34, z), .18, .16, Make.METAL, Color(.75, .75, .77), 10)
	m.box(Vector3(0, .62, 1.62), Vector3(1.5, .06, .04), Make.PAINT, Color(.8, .1, .08)); m.pop(); w.solids.box(p.x, p.z, 1.0, 1.7, turn, p.y - 1, p.y + 2.3)
func house(p: Vector3, turn: float) -> void:
	var m := Make.new(); m.push(p, turn); var hx := 6.2; var hz := 4.4; var e := 3.3; var sh := Color(.30, .52, .55); var fr := [[-4.4, -3.2, 1.1, 2.6], [-2.2, -1.0, 1.1, 2.6], [2.2, 3.4, 1.1, 2.6], [4.2, 5.4, 1.1, 2.6]]
	for q in [[Vector3(0, 0, hz), 0.0, hx, fr + [[-.5, .5, -.8, 2.4]]], [Vector3(0, 0, -hz), PI, hx, fr], [Vector3(hx, 0, 0), PI * .5, hz, [[-2.2, -1.0, 1.1, 2.6], [1.0, 2.2, 1.1, 2.6]]], [Vector3(-hx, 0, 0), -PI * .5, hz, [[-2.2, -1.0, 1.1, 2.6], [1.0, 2.2, 1.1, 2.6]]]]:
		m.push(q[0], q[1]); m.wall(-q[2], q[2], -.8, e, Make.BOARD, CREAM, q[3]); m.box(Vector3(0, .1, .05), Vector3(q[2] * 2.0 + .2, .7, .14), Make.STONE, Color(.58, .54, .49)); for c in q[3]: if c[2] > 0.0: m.window((c[0] + c[1]) * .5, (c[2] + c[3]) * .5, c[1] - c[0], c[3] - c[2], WHITE, sh, Color(1.0, .78, .46), true)
		for s in [-1.0, 1.0]: m.box(Vector3(s * (q[2] - .02), e * .5, .02), Vector3(.2, e, .12), Make.PAINT, WHITE)
		m.pop()
	for i in 4: for s in [0, 1]: var c: Array = fr[i]; flowers_in(m.T * Vector3((c[0] + c[1]) * .5 * (1 if s == 0 else -1), .98, (hz + .22) * (1 if s == 0 else -1)), 1.05, .16, 12, turn, 40 + i + s * 9, .55)
	m.box(Vector3(0, 1.2, hz - .02), Vector3(1.0, 2.3, .08), Make.BOARD, ROSE); m.box(Vector3(0, 1.85, hz + .03), Vector3(.5, .5, .03), Make.LAMP, Color(1.0, .8, .5)); m.pole(Vector3(.36, 1.1, hz + .03), Vector3(.36, 1.1, hz + .12), .035, .045, Make.METAL, Color(.85, .66, .30)); for s in [-1.0, 1.0]: m.box(Vector3(s * .56, 1.2, hz + .02), Vector3(.12, 2.5, .14), Make.PAINT, WHITE)
	for s in [-1.0, 1.0]:      # gables with a round window
		m.push(Vector3(s * hx, 0, 0), PI * .5 * s); m.tri(Vector3(-hz, e, 0), Vector3(hz, e, 0), Vector3(0, e + 3.4, 0), Make.BOARD, CREAM); m.window(0, e + 1.15, .9, 1.1, WHITE); m.pop()
	m.roof(hx * 2 + 1.0, hz, 3.4, e, Make.TILE, SLATE); m.push(Vector3.ZERO, PI); m.roof(hx * 2 + 1.0, hz, 3.4, e, Make.TILE, SLATE); m.pop(); m.box(Vector3(0, e + 3.55, 0), Vector3(hx * 2 + 1.1, .14, .34), Make.PAINT, SLATE.darkened(.35))
	for x in [-3.2, 3.2]:      # dormers
		m.push(Vector3(x, e + .55, 2.5)); m.push(Vector3(0, 0, .7)); m.wall(-.95, .95, 0, 1.5, Make.BOARD, CREAM, [[-.5, .5, .25, 1.35]]); m.window(0, .8, 1.0, 1.1, WHITE, Color(0, 0, 0, 0)); m.tri(Vector3(-.95, 1.5, 0), Vector3(.95, 1.5, 0), Vector3(0, 2.3, 0), Make.BOARD, CREAM); m.pop(); for s in [-1.0, 1.0]: m.box(Vector3(s * .93, .75, -.4), Vector3(.05, 1.5, 2.2), Make.BOARD, CREAM)
		m.push(Vector3(0, 0, -.45), PI * .5); m.roof(2.7, .95, .8, 1.5, Make.TILE, SLATE, .08, .22); m.pop(); m.push(Vector3(0, 0, -.45), -PI * .5); m.roof(2.7, .95, .8, 1.5, Make.TILE, SLATE, .08, .22); m.pop(); m.pop()
	m.box(Vector3(-4.0, e + 2.9, -1.6), Vector3(.9, 3.4, .8), Make.BRICK, Color(.52, .28, .21)); m.box(Vector3(-4.0, e + 4.65, -1.6), Vector3(1.05, .16, .95), Make.STONE, Color(.6, .57, .52)); for s in [-.2, .2]: m.pole(Vector3(-4.0 + s, e + 4.7, -1.6), Vector3(-4.0 + s, e + 5.05, -1.6), .11, .10, Make.BRICK, Color(.62, .34, .24))
	# the porch
	m.box(Vector3(0, .16, hz + 1.4), Vector3(9.4, .3, 2.7), Make.WOOD, Color(.55, .45, .34)); m.box(Vector3(0, .06, hz + 2.95), Vector3(1.8, .16, .5), Make.WOOD, Color(.55, .45, .34)); for x in [-4.5, -1.5, 1.5, 4.5]: m.box(Vector3(x, 1.5, hz + 2.6), Vector3(.15, 2.5, .15), Make.PAINT, WHITE); for s in [-1.0, 1.0]: m.beam(Vector3(x, 2.25, hz + 2.6), Vector3(x + s * .5, 2.68, hz + 2.6), .06, .08, Make.PAINT, WHITE)
	m.box(Vector3(0, 2.75, hz + 2.6), Vector3(9.4, .16, .16), Make.PAINT, WHITE); m.push(Vector3(0, 0, hz)); m.roof(9.8, 2.7, .75, 2.75, Make.TILE, SLATE, .1, .3); m.pop()
	for q in [[-3.0, 2.9], [3.0, 2.9]]: m.beam(Vector3(q[0] - q[1] * .5, .95, hz + 2.6), Vector3(q[0] + q[1] * .5, .95, hz + 2.6), .07, .07, Make.PAINT, WHITE); for k in 14: m.box(Vector3(q[0] - 1.35 + k * .207, .62, hz + 2.6), Vector3(.04, .62, .04), Make.PAINT, WHITE)
	m.box(Vector3(3.0, .72, hz + .9), Vector3(1.7, .08, .6), Make.WOOD, ROSE); m.box(Vector3(3.0, 1.05, hz + .62), Vector3(1.7, .6, .06), Make.WOOD, ROSE); for x in [2.25, 3.75]: m.pole(Vector3(x, .75, hz + .7), Vector3(x, 2.8, hz + .8), .012, .012, Make.METAL, Color(.4, .4, .4), 4)
	m.pole(Vector3(0, 2.3, hz + 1.3), Vector3(0, 2.5, hz + 1.3), .09, .12, Make.LAMP, Color(1.0, .80, .52)); lamp(m.T * Vector3(0, 2.2, hz + 1.5), 9.0, 2.0); m.pop(); boards(m); w.solids.box(p.x, p.z, hx + .1, hz + .1, turn); w.flora_bar(p + Vector3(.5, 0, 0), 14, 13); insides_house = p
var insides_house := Vector3.ZERO

# --- the showground -----------------------------------------------------------------------
func stand(m: Make, p: Vector3, turn: float, len: float, rows: int, col: Color, venue: String, covered := true) -> void:
	m.push(p, turn); if not crowd_seats.has(venue): crowd_seats[venue] = []
	for r in rows:
		var y := .5 + r * .42; var z := -r * .85; m.box(Vector3(0, y * .5 - .2, z), Vector3(len, y + .4, .85), Make.PLASTER, Color(.72, .70, .66)); m.box(Vector3(0, y + .22, z - .15), Vector3(len, .06, .36), Make.PAINT, col); m.box(Vector3(0, y + .1, z - .15), Vector3(len, .2, .05), Make.PAINT, WHITE)
		for i in int(len / .62): crowd_seats[venue].append([m.T * Vector3(-len * .5 + .35 + i * .62, y, z - .05), turn])
	m.box(Vector3(0, .75, .55), Vector3(len, 1.0, .06), Make.BOARD, col.darkened(.1)); m.box(Vector3(0, 1.28, .55), Vector3(len, .07, .12), Make.PAINT, WHITE)
	if covered:
		var back := -(rows - .3) * .85; var top := .5 + rows * .42; m.push(Vector3(0, 0, back), PI); m.wall(-len * .5, len * .5, -.4, top + 2.8, Make.BOARD, WHITE, [], true)
		# its back, which is what the road sees: painted panels, flower tubs and a name
		var np := int(len / 6.0); for i in np: var x := -len * .5 + (i + .5) * len / np; m.box(Vector3(x, .75, .07), Vector3(len / np - .35, 1.7, .06), Make.BOARD, GREEN if i % 2 else col.darkened(.12)); m.box(Vector3(x, top + 1.9, .07), Vector3(len / np - .35, .5, .06), Make.BOARD, col.darkened(.12) if i % 2 else GREEN)
		for i in np - 1: var x := -len * .5 + (i + 1.0) * len / np; m.box(Vector3(x, (top + 2.8) * .5, .10), Vector3(.22, top + 2.8, .16), Make.PAINT, GREEN)
		for i in range(0, np, 2): var x := -len * .5 + (i + .5) * len / np; m.box(Vector3(x, .22, .85), Vector3(2.6, .55, .7), Make.WOOD, OAK); flowers_in(m.T * Vector3(x, .46, .85), 2.4, .55, 26, turn + PI, 500 + i, .9)
		words("Thistlewick Show" if venue != "race" else "Larkmead Vale Races", m.T * Vector3(0, top * .5 + 1.55, .17), turn + PI, 1.15, GREEN.darkened(.15)); m.pop()
		for i in int(len / 6.0) + 1: var x := -len * .5 + .1 + i * (len - .2) / int(len / 6.0); m.box(Vector3(x, (top + 2.8) * .5, back + .15), Vector3(.2, top + 2.8, .2), Make.PAINT, GREEN); m.beam(Vector3(x, top + 2.7, back + .1), Vector3(x, top + 3.4, 1.6), .14, .24, Make.PAINT, GREEN)
		m.beam(Vector3(0, top + 2.95, back - .4), Vector3(0, top + 3.62, 2.0), len + .8, .1, Make.IRON, GREEN.lightened(.15)); m.count += 1; var n := int(len / 1.0); for i in n: var x0 := -len * .5 - .4 + (len + .8) * i / n; var x1 := x0 + (len + .8) / n; var ym := top + 3.55; m.quad(Vector3(x0, ym - .5, 2.02), Vector3(x1, ym - .5, 2.02), Vector3(x1, ym, 2.02), Vector3(x0, ym, 2.02), Make.CLOTH, col if i % 2 == 0 else WHITE, [Vector2(0, .5), Vector2(1, .5), Vector2(1, 0), Vector2(0, 0)], true)
	m.pop(); w.solids.box(p.x - sin(turn) * (rows * .425 - .6), p.z - cos(turn) * (rows * .425 - .6), len * .5, rows * .425 + .6, turn); w.flora_bar(p, len + 4.0, rows * 2.0 + 6.0)
func hut(m: Make, p: Vector3, turn: float, col: Color, text: String) -> void:
	m.push(p, turn); m.box(Vector3(0, .5, 0), Vector3(4.4, 1.2, 3.2), Make.STONE, Color(.6, .57, .52)); for q in [[1.6, 0.0, 2.2], [1.6, PI, 2.2], [2.2, PI * .5, 1.6], [2.2, -PI * .5, 1.6]]: m.push(Vector3(sin(q[1]) * q[0], 0, cos(q[1]) * q[0]), q[1]); var hl := [[-q[2] + .4, q[2] - .4, 2.0, 3.1]]; m.wall(-q[2], q[2], 1.0, 3.5, Make.BOARD, WHITE, hl); m.quad(Vector3(-q[2] + .4, 2.0, -.06), Vector3(q[2] - .4, 2.0, -.06), Vector3(q[2] - .4, 3.1, -.06), Vector3(-q[2] + .4, 3.1, -.06), Make.GLASS, Color(.20, .28, .33), [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]); m.box(Vector3(0, 1.98, .02), Vector3(q[2] * 2.0 - .6, .08, .14), Make.PAINT, col); m.pop()
	for k in 4: m.push(Vector3.ZERO, k * PI * .5); var a := 2.7 if k % 2 == 0 else 2.1; var b := 2.1 if k % 2 == 0 else 2.7; m.tri(Vector3(-a, 3.45, b), Vector3(a, 3.45, b), Vector3(0, 5.0, 0), Make.TILE, col); m.pop()
	m.box(Vector3(0, 1.35, 1.66), Vector3(2.6, .5, .05), Make.PAINT, col); m.pop(); words(text, p + Vector3(sin(turn) * 1.72, 1.36, cos(turn) * 1.72), turn, .34); w.solids.box(p.x, p.z, 2.3, 1.7, turn); flag(p + Vector3(0, 5.4, 0), col, 1.2)
func board(m: Make, p: Vector3, turn: float, text: String, col: Color, wide := 3.0) -> void: m.push(p, turn); m.box(Vector3(0, .45, 0), Vector3(wide, .8, .08), Make.PAINT, col); m.box(Vector3(0, .87, 0), Vector3(wide + .06, .05, .12), Make.PAINT, WHITE); m.pop(); words(text, p + Vector3(0, .46, 0), turn, .46)
func showground() -> void:
	var m := Make.new(); fence(m, ringed(Vector2(420, -180), 47.4, 32.4), true, "low", [[374, -160, 2.6], [372.6, -160, 2.6]]); gate_posts(m, at(372.6, -160), Vector2(0, 1), 2.6)
	fence(m, ringed(Vector2(338, -160), 26.4, 20.4), true, "low", [[364.4, -160, 2.6], [325, -139.6, 2.6]])
	stand(m, at(420, -142), PI, 78, 7, ROSE, "show"); stand(m, at(420, -52), PI, 60, 5, TEAL, "dressage"); hut(m, at(420, -217), 0.0, TEAL, "Judges"); hut(m, at(374, -82), PI * .5, ROSE, "C")
	var ads := ["Larkmead Oats", "Thistlewick Show", "Willowmere Stud", "Gran's Pies", "Hoof & Halter", "Meadow Gold"]; for i in 6: board(m, at(385 + i * 14.0, -214.2), 0.0, ads[i], [ROSE, TEAL, Color(.90, .64, .22), GREEN, Color(.46, .32, .58), Color(.30, .44, .66)][i], 4.6)
	for q in [[505, -166, 0], [505, -146, 1], [505, -126, 2]]: tent(m, at(q[0], q[1]), -PI * .5, 16, 9, [ROSE, TEAL, Color(.92, .70, .28)][q[2]], WHITE, 2.8)
	for q in [[352, -88, 6, 5, 0, 0.0], [342, -100, 5, 5, 1, PI * .5], [356, -112, 6, 5, 2, 0.0], [318, -84, 7, 6, 3, PI * .5], [316, -104, 5, 5, 4, PI * .5]]: tent(m, at(q[0], q[1]), q[5], q[2], q[3], [ROSE, TEAL, Color(.92, .70, .28), Color(.52, .38, .64), Color(.34, .50, .72)][q[4]], WHITE)
	for q in [["Tack & Boots", 352, -85.2, 0.0], ["Rosettes", 356, -109.2, 0.0], ["Cake & Tea", 321.4, -84, PI * .5]]: board(m, at(q[1], q[2] + .6, .1), q[3], q[0], TEAL, 3.0)
	for i in 8: flagpole(m, at(372 + i * 14.0, -221), 7.5, GAY[i % 5]); if i < 4: flagpole(m, at(368, -200 + i * 14.0), 6.0, GAY[(i + 2) % 5])
	bunting(m, at(330, -62, 4.2), at(342, -78, 4.2), GAY); for q in [[330, -62], [342, -78], [322, -70]]: m.pole(at(q[0], q[1]), at(q[0], q[1], 4.4), .05, .04, Make.PAINT, WHITE); w.solids.ring(q[0], q[1], .1)
	w.flora_bar(at(328, -40), 14, 20)
	bunting(m, at(330, -62, 4.2), at(322, -70, 4.2), GAY); var a := at(328, -40); for s in [-4.0, 4.0]: m.box(a + Vector3(s, 2.4, 0), Vector3(.35, 5.0, .35), Make.PAINT, TEAL); w.solids.ring(a.x + s, a.z, .25)
	m.box(a + Vector3(0, 4.7, 0), Vector3(9.4, 1.1, .2), Make.BOARD, ROSE); words("Thistlewick Showground", a + Vector3(0, 4.7, 0), 0.0, .82, Color(1, .96, .86), true); bunting(m, a + Vector3(-4, 4.1, .15), a + Vector3(4, 4.1, .15), GAY)
	for i in 6: trailer(m, at(296 + i * 5.0, -30.0), .15 * (i % 3 - 1), GAY[i % 5]); if i % 2 == 0: bales(m, at(344 + i * 6.0, -72), .3 * i, 2, 1, 2)
	for x in [392.0, 420.0, 448.0]: lamp(at(x, -200, 9.0), 40.0, 4.2, Color(1, .93, .82)); m.pole(at(x, -223), at(x, -223, 11), .12, .08, Make.METAL, Color(.6, .62, .64)); m.box(at(x, -222.6, 11), Vector3(2.2, .8, .3), Make.LAMP, Color(1.0, .97, .90)); lamp(at(x, -160, 9.0), 40.0, 4.2, Color(1, .93, .82))
	mounting(m, at(331, -136)); boards(m); for q in [[352, -80], [330, -92], [346, -94]]: prop("wooden_picnic_table", at(q[0], q[1]), q[0], 1.0, 1.0)
	for i in 12: var x := 376.0 + i * 8.0; flowers_in(at(x, -146.2), 3.0, .5, 20, 0, 60 + i, .7)
	spots.append(["show", at(336, -84), 5.0])
	# the dressage court: low white boards, twenty by sixty
	m = Make.new(); for q in [[Vector2(390, -92), Vector2(450, -92)], [Vector2(450, -92), Vector2(450, -84)], [Vector2(450, -80), Vector2(450, -72)], [Vector2(450, -72), Vector2(390, -72)], [Vector2(390, -72), Vector2(390, -92)]]: var n := int(q[0].distance_to(q[1]) / 2.0); for i in n: var c: Vector2 = q[0].lerp(q[1], (i + .5) / n); var d: Vector2 = q[1] - q[0]; var d1 := d.normalized() * .92; m.beam(at(c.x - d1.x, c.y - d1.y, .22), at(c.x + d1.x, c.y + d1.y, .22), .04, .28, Make.PAINT, WHITE); m.box(at(c.x, c.y, .12), Vector3(.1, .3, .1), Make.PAINT, WHITE)
	for q in [["A", 451.6, -82, PI * .5], ["C", 388.4, -82, -PI * .5], ["K", 444, -93.4, PI], ["E", 420, -93.4, PI], ["H", 396, -93.4, PI], ["F", 444, -70.6, 0.0], ["B", 420, -70.6, 0.0], ["M", 396, -70.6, 0.0], ["V", 432, -93.4, PI], ["S", 408, -93.4, PI], ["P", 432, -70.6, 0.0], ["R", 408, -70.6, 0.0]]: m.box(at(q[1], q[2], .42), Vector3(.5, .84, .5), Make.PAINT, WHITE); for k in 4: words(q[0], at(q[1], q[2], .5) + Vector3(sin(k * PI * .5), 0, cos(k * PI * .5)) * .22, k * PI * .5, .4, DARK)
	for q in [["A", 451.6, -82], ["C", 388.4, -82], ["E", 420, -93.4], ["B", 420, -70.6]]: flowers_in(at(q[1] + .5, q[2] + .5), .9, .9, 9, 0, int(q[1]), .6)
	boards(m)
# --- the racecourse ---------------------------------------------------------------------
static func oval(c: Vector2, half: float, r: float, n := 26) -> Array:
	var o := []; for i in n + 1: o.append(c + Vector2(half, 0) + Vector2.from_angle(-PI * .5 + PI * i / n) * r)
	for i in n + 1: o.append(c + Vector2(-half, 0) + Vector2.from_angle(PI * .5 + PI * i / n) * r)
	return o
func racecourse() -> void:
	var m := Make.new(); var c := Vector2(-380, 400); fence(m, _fine(oval(c, 125, 57.6), 14.0), true, "race"); fence(m, _fine(oval(c, 125, 82.4), 14.0), true, "race", [[-378, 317.6, 4.5]])
	stand(m, at(-340, 304), 0.0, 60, 9, ROSE, "race"); stand(m, at(-425, 305), 0.0, 40, 6, TEAL, "race"); hut(m, at(-296, 306), 0.0, GREEN, "Stewards")
	for z in [316.6, 343.6]: m.pole(at(-340, z), at(-340, z, 5.2), .10, .09, Make.PAINT, WHITE, 12, true, Color(.80, .16, .20), 9); m.pole(at(-340, z, 5.2), at(-340, z, 5.75), .42, .42, Make.PAINT, Color(.85, .18, .22), 16); w.solids.ring(-340, z, .15)
	for i in 10: flagpole(m, at(-470 + i * 20.0, 300.5), 8.0, GAY[i % 5]); if i < 7: board(m, at(-440 + i * 20.0, 346.0), PI, ["Thistlewick Races", "Larkmead Oats", "Gran's Pies", "Willowmere Stud", "Hoof & Halter", "Meadow Gold", "Thistlewick Races"][i], GAY[(i * 2) % 5] if i % 5 != 1 else GREEN, 5.0)
	var a := at(-378, 330 - 32); for s in [-4.0, 4.0]: m.box(at(-378 + s, 290, 2.4), Vector3(.35, 5.0, .35), Make.PAINT, GREEN); w.solids.ring(-378 + s, 290, .25)
	m.box(at(-378, 290, 4.7), Vector3(9.4, 1.1, .2), Make.BOARD, GREEN); words("Thistlewick Racecourse", at(-378, 290, 4.7), 0.0, .82, Color(1, .95, .82), true); fence(m, ringed(Vector2(-378, 306), 6.0, 9.0), false, "low", [[-378, 297, 3.0], [-378, 315, 3.0]])
	for q in [[-398, 296, 0], [-460, 292, 1], [-300, 292, 2]]: tent(m, at(q[0], q[1]), PI, 7, 6, GAY[q[2]], WHITE)
	# the board in the middle
	m.box(at(-352, 352, 2.6), Vector3(12, 4.0, .4), Make.PAINT, Color(.08, .10, .10)); for s in [-5.0, 5.0]: m.box(at(-352 + s, 352, .6), Vector3(.4, 2.6, .4), Make.METAL, Color(.4, .4, .42))
	for i in 5: words(["1  Bramble", "2  Sea Holly", "3  Mr Toast", "4  Hazelnut", "5  Tumbleweed"][i], at(-352, 352, 4.1 - i * .7) - Vector3(0, 0, .2), PI, .5, Color(1.0, .82, .35))
	boards(m); for i in 14: flowers_in(at(-420 + i * 11.0, 344.6), 3.0, .6, 18, 0, 90 + i, .7)
	spots.append(["race", at(-378, 306), 5.0])
func _fine(pts: Array, gap: float) -> Array:
	var o := []; for i in pts.size(): var a: Vector2 = pts[i]; var b: Vector2 = pts[(i + 1) % pts.size()]; var n := maxi(1, int(a.distance_to(b) / gap)); for k in n: o.append(a.lerp(b, float(k) / n))
	return o
# --- the stud, the glade, the bridge ---------------------------------------------------------
func stud() -> void:
	barn("stud", at(300, 332), 0.0, 5, Make.STONE, Color(.62, .56, .48), Make.TILE, Color(.56, .30, .22), Color(.56, .42, .28)); var m := Make.new()
	fence(m, ringed(Vector2(300, 378), 34, 18), true, "rail", [[300, 360, 2.0]]); fence(m, ringed(Vector2(346, 332), 12, 26), true, "rail", [[334, 332, 2.0]]); gate_posts(m, at(262, 322), Vector2(0, 1), 3.0); var a := at(262, 322); for s in [-3.0, 3.0]: m.box(a + Vector3(0, 2.4, s), Vector3(.22, 3.4, .22), Make.WOOD, DARK)
	m.box(a + Vector3(0, 4.1, 0), Vector3(.2, .9, 6.6), Make.BOARD, Color(.56, .30, .22)); words("Willowmere Stud", a + Vector3(0, 4.1, 0), PI * .5, .66, Color(1, .95, .84), true); bales(m, at(284, 346), .1, 3, 2, 3); hitch(m, at(276, 340), PI * .5); mounting(m, at(274, 334))
	hut(m, at(272, 352), PI * .5, Color(.56, .30, .22), "Office"); for q in [[268, 330], [280, 350], [322, 350]]: m.pole(at(q[0], q[1], -.2), at(q[0], q[1], 3.0), .06, .045, Make.PAINT, GREEN); m.pole(at(q[0], q[1], 3.0), at(q[0], q[1], 3.35), .10, .17, Make.LAMP, Color(1.0, .80, .52)); lamp(at(q[0], q[1], 3.2), 13.0, 2.2)
	boards(m); for q in [["wooden_barrels_01", 283.5, 340.6, 1.0, .6], ["planter_pot_clay", 285.9, 335.2, 1.5, .25], ["planter_pot_clay", 285.9, 328.8, 1.5, .25], ["wooden_bucket_01", 278, 336, 1.0, .2]]: prop(q[0], at(q[1], q[2]), q[1], q[3], q[4])
	flowers_in(at(285.9, 335.2, .42), .35, .35, 7, 0, 31); flowers_in(at(285.9, 328.8, .42), .35, .35, 7, 0, 32); spots.append(["stud", at(281, 332), 4.0])
func glade() -> void:
	var c := Vector2(-330, -560); for i in 9: var p := c + Vector2.from_angle(TAU * i / 9.0) * 11.0; var n := prop("namaqualand_boulder_02", at(p.x, p.y, -.4), i * 1.3, 1.0, .7, 3.0); n.scale = Vector3(.8, 2.1 + .5 * sin(i * 2.0), .8); stone(n, .45); for q in n.find_children("*", "GeometryInstance3D", true, false): q.visibility_range_end = 200.0
	for i in 5: var p := c + Vector2.from_angle(TAU * i / 5.0 + .4) * 19.0; stone(prop("rock_moss_set_01", at(p.x, p.y), i, 1.6), .8)
	flowers_in(at(c.x, c.y), 15, 15, 420, 0, 12, .8); spots.append(["glade", at(c.x, c.y), 9.0]); glow = OmniLight3D.new(); glow.position = at(c.x, c.y, 2.5); glow.omni_range = 26.0; glow.light_color = Color(.70, .62, 1.0); glow.light_energy = 0.0; add_child(glow)
var glow: OmniLight3D
func roads() -> void:
	# the bridge: where the road meets the river
	var best := 1e9; var at_ := Vector2.ZERO; var dir := Vector2.RIGHT; var R: Array = w.land.lines.road; var V: Array = w.land.lines.river
	for i in R.size() - 1: for q in V: var d := Vector2(R[i][0] - q[0], R[i][1] - q[1]).length(); if d < best: best = d; at_ = Vector2(R[i][0], R[i][1]); dir = Vector2(R[i + 1][0] - R[i][0], R[i + 1][1] - R[i][1]).normalized()
	var a := at_ - dir * 21.0; var b := at_ + dir * 21.0; var ya := g(a.x, a.y); var yb := g(b.x, b.y); w.decks.append([at_, dir, 21.0, 3.6, ya, yb, 1.1]); var m := Make.new(); var n := 21; var o := dir.orthogonal()
	var pt := func(k: float, s: float, up: float) -> Vector3: var q := a.lerp(b, k) + o * s; return Vector3(q.x, lerpf(ya, yb, k) + sin(k * PI) * 1.1 + up, q.y)
	for i in n: for j in 2: m.beam(pt.call((i + j * .5) / n, -3.6, -.08), pt.call((i + j * .5) / n, 3.6, -.08), .96, .14, Make.WOOD, Color(.50, .40, .30))
	for s in [-3.5, 3.5]: for i in n: var p: Vector3 = pt.call(float(i) / n, s, 0.0); var q: Vector3 = pt.call(float(i + 1) / n, s, 0.0); m.beam(p + Vector3(0, -.4, 0), q + Vector3(0, -.4, 0), .3, .5, Make.WOOD, DARK); m.box(p + Vector3(0, .55, 0), Vector3(.15, 1.2, .15), Make.BOARD, WHITE); for h in [.5, 1.05]: m.beam(p + Vector3(0, h, 0), q + Vector3(0, h, 0), .07, .13, Make.BOARD, WHITE)
	for s in [-3.5, 3.5]: w.solids.wall(a + o * s, b + o * s, .1)
	for k in [.3, .5, .7]: for s in [-2.6, 2.6]: var p: Vector3 = pt.call(k, s, -.5); m.box(Vector3(p.x, (p.y + 1.0) * .5, p.z), Vector3(.9, p.y - 1.0, .9), Make.STONE, Color(.55, .52, .47))
	# finger posts
	for q in [[-12, 209, [["Thistlewick", 0.0], ["Racecourse", PI]]], [153, 201, [["Willowmere", -.9], ["Larkmead", PI]]], [294, 208, [["Showground", 1.5]]], [-6, -30, [["Forest ride", 1.5]]]]:
		m.box(at(q[0], q[1], 1.3), Vector3(.14, 2.8, .14), Make.BOARD, WHITE); w.solids.ring(q[0], q[1], .1); var y := 2.45; for t in q[2]: m.push(at(q[0], q[1], y), t[1]); m.box(Vector3(.85, 0, 0), Vector3(1.6, .3, .06), Make.BOARD, WHITE); m.pop(); words(t[0], at(q[0], q[1], y) + Vector3(cos(t[1]), 0, -sin(t[1])) * .86, t[1] if cos(t[1]) > -.2 else t[1] + PI, .24, DARK, true); y -= .36
	boards(m)

## doors swing, lamps come on in the dark
func tick(dt: float) -> void:
	var k := w.dark()
	if absf(k - _k) > .01:
		_k = k; for l in lamps: l.light_energy = l.get_meta("power") * maxf(k, l.get_meta("low", 0.0)); l.visible = l.light_energy > .02
	for n in stalls:
		for s in stalls[n]:
			if s.open != s.want:
				s.open = move_toward(s.open, s.want, dt * 1.6); s.door.rotation.y = s.door.get_meta("base", s.sign_turn - (PI if s.side > 0.0 else 0.0)) + smoothstep(0.0, 1.0, s.open) * 1.9 * -s.side * -1.0
var _k := -1.0
func door(s: Dictionary, open: bool) -> void:
	s.want = 1.0 if open else 0.0
	if open and s.solid: w.solids.remove(s.solid); s.solid = 0
	elif not open and not s.solid: s.solid = w.solids.wall(s.a, s.b, .06, s.at.y - 1.0, s.at.y + 1.3)
