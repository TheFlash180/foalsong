class_name Make
extends RefCounted
## A carpenter's box: boards, beams, posts, roofs and cloth put together into one mesh with one material.
const BOARD := 0
const WOOD := 1
const STONE := 2
const TILE := 3
const IRON := 4
const PLASTER := 5
const COBBLE := 6
const BRICK := 7
const PAINT := 8
const LAMP := 9
const STRAW := 10
const METAL := 11
const CLOTH := 12
const GLASS := 13
var V := PackedVector3Array()
var N := PackedVector3Array()
var U := PackedVector2Array()
var U2 := PackedVector2Array()
var C := PackedColorArray()
var I := PackedInt32Array()
var T := Transform3D.IDENTITY
var stack := []
var count := 0
static var _mat: ShaderMaterial
static func mat() -> ShaderMaterial:
	if _mat == null: _mat = ShaderMaterial.new(); _mat.shader = load("res://shaders/build.gdshader"); _mat.set_shader_parameter("tex_a", load("res://assets/tex/build_a.webp")); _mat.set_shader_parameter("tex_n", load("res://assets/tex/build_n.webp")); _mat.set_shader_parameter("straw_a", load("res://assets/tex/straw_a.webp")); _mat.set_shader_parameter("straw_n", load("res://assets/tex/straw_n.webp"))
	return _mat
func push(p: Vector3, turn := 0.0, tilt := 0.0) -> Make: stack.append(T); T = T * Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, tilt), p); return self
func pop() -> Make: T = stack.pop_back(); return self
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, layer: int, col: Color, uv: Array, both := false) -> void:
	## seen from where a b c d go round against the clock
	var n := (b - a).cross(d - a).normalized(); if n == Vector3.ZERO: n = (c - b).cross(d - b).normalized()
	var o := V.size(); var j := fmod(count * .618, 1.0); var k := T.basis * n; for q in [a, b, c, d]: V.append(T * q); N.append(k)
	for q in uv: U.append(q)
	for q in 4: U2.append(Vector2(layer, j)); C.append(col)
	I.append_array([o, o + 2, o + 1, o, o + 3, o + 2])
	if both: quad(d, c, b, a, layer, col, [uv[3], uv[2], uv[1], uv[0]])
## a box about its middle; the grain of its boards runs along its longest side
func box(p: Vector3, s: Vector3, layer: int, col: Color, turn := 0.0, tilt := 0.0, skip := "") -> Make:
	count += 1; push(p, turn, tilt); var h := s * .5; var long := 0 if s.x >= s.y and s.x >= s.z else (1 if s.y >= s.z else 2)
	for f in [["+x", Vector3.RIGHT, 2, 1], ["-x", Vector3.LEFT, 2, 1], ["+y", Vector3.UP, 0, 2], ["-y", Vector3.DOWN, 0, 2], ["+z", Vector3.BACK, 0, 1], ["-z", Vector3.FORWARD, 0, 1]]:
		if skip.contains(f[0]): continue
		var n: Vector3 = f[1]; var a := Vector3.ZERO; a[f[2]] = h[f[2]]; var b := Vector3.ZERO; b[f[3]] = h[f[3]]; if a.cross(b).dot(n) < 0.0: a = -a
		var lu: float = s[f[2]]; var lv: float = s[f[3]]; var uv := [Vector2(0, lv), Vector2(lu, lv), Vector2(lu, 0), Vector2(0, 0)]; if long == f[3]: uv = [Vector2(lv, 0), Vector2(lv, lu), Vector2(0, lu), Vector2(0, 0)]
		var o := n * h.abs(); quad(o - a - b, o + a - b, o + a + b, o - a + b, layer, col, uv)
	return pop()
## a beam from a to b, w wide and h high
func beam(a: Vector3, b: Vector3, w: float, h: float, layer: int, col: Color) -> Make:
	var d := b - a; var l := d.length(); if l < .001: return self
	stack.append(T); var z := d / l; var x := (Vector3.UP if absf(z.y) < .95 else Vector3.RIGHT).cross(z).normalized(); T = T * Transform3D(Basis(x, z.cross(x), z), (a + b) * .5); box(Vector3.ZERO, Vector3(w, h, l), layer, col); return pop()
## a round post or pole
func pole(a: Vector3, b: Vector3, r0: float, r1: float, layer: int, col: Color, sides := 8, cap := true, col2 := Color(0, 0, 0, 0), bands := 1) -> Make:
	count += 1; var d := b - a; var l := d.length(); var z := d / l; var x := (Vector3.UP if absf(z.y) < .95 else Vector3.RIGHT).cross(z).normalized(); var y := z.cross(x); var j := fmod(count * .618, 1.0)
	for q in bands:
		var k0 := float(q) / bands; var k1 := float(q + 1) / bands; var c := col if q % 2 == 0 or col2.a == 0.0 else col2; var o := V.size()
		for i in sides + 1:
			var an := TAU * i / sides; var e := x * cos(an) + y * sin(an); for k in [k0, k1]: V.append(T * (a + d * k + e * lerpf(r0, r1, k))); N.append(T.basis * e); U.append(Vector2(an * maxf(r0, .05), l * k)); U2.append(Vector2(layer, j)); C.append(c)
		for i in sides: var p := o + i * 2; I.append_array([p, p + 1, p + 2, p + 2, p + 1, p + 3])
	if cap:
		for e in [[b, r1, z], [a, r0, -z]]:
			if e[1] < .012: continue
			var o := V.size(); V.append(T * e[0]); N.append(T.basis * e[2]); U.append(Vector2.ZERO); U2.append(Vector2(layer, j)); C.append(col)
			for i in sides + 1: var an := TAU * i / sides; V.append(T * (e[0] + (x * cos(an) + y * sin(an)) * e[1])); N.append(T.basis * e[2]); U.append(Vector2(cos(an), sin(an)) * e[1]); U2.append(Vector2(layer, j)); C.append(col)
			for i in sides: I.append_array([o, o + i + 2, o + i + 1] if e[2] == z else [o, o + i + 1, o + i + 2])
	return self
func tri(a: Vector3, b: Vector3, c: Vector3, layer: int, col: Color, both := false) -> Make:
	count += 1; var n := (b - a).cross(c - a).normalized()
	for s in ([1, -1] if both else [1]):
		var o := V.size(); for q in [a, b, c]: V.append(T * q); N.append(T.basis * n * s); U.append(Vector2(q.x + q.z, -q.y)); U2.append(Vector2(layer, .3)); C.append(col)
		I.append_array([o, o + 2, o + 1] if s == 1 else [o, o + 1, o + 2])
	return self
## one side of a roof: from the ridge down to the eaves, with a thickness; along x, falling towards +z (turn it for the other side)
func roof(len: float, run: float, rise: float, y_eaves: float, layer: int, col: Color, thick := .14, over := .5) -> Make:
	count += 1; var sl := Vector2(run, rise).length(); var dn := Vector3(0, -rise, run) / sl; var a := Vector3(0, y_eaves + rise, 0); var b := a + dn * (sl + over); var x := Vector3(len * .5, 0, 0); var t := Vector3(0, thick, 0); var L := sl + over
	quad(b - x + t, b + x + t, a + x + t, a - x + t, layer, col, [Vector2(0, L), Vector2(len, L), Vector2(len, 0), Vector2(0, 0)]); quad(a - x, a + x, b + x, b - x, WOOD, Color(.46, .36, .26), [Vector2(0, 0), Vector2(len, 0), Vector2(len, L), Vector2(0, L)])
	quad(b - x, b + x, b + x + t, b - x + t, PAINT, Color(.93, .91, .86), [Vector2(0, 0), Vector2(len, 0), Vector2(len, .1), Vector2(0, .1)])
	for s in [1.0, -1.0]:
		var e: Vector3 = x * s; if s > 0: quad(b + e, a + e, a + e + t, b + e + t, PAINT, Color(.93, .91, .86), [Vector2.ZERO, Vector2(L, 0), Vector2(L, .1), Vector2(0, .1)])
		else: quad(a + e, b + e, b + e + t, a + e + t, PAINT, Color(.93, .91, .86), [Vector2.ZERO, Vector2(L, 0), Vector2(L, .1), Vector2(0, .1)])
	return self
## a wall in the plane z=0 from x0 to x1, y0 to y1, looking to +z, with openings [x0, x1, y0, y1] left out
func wall(x0: float, x1: float, y0: float, y1: float, layer: int, col: Color, holes := [], both := false, up := false) -> Make:
	count += 1; var xs := [x0, x1]; var ys := [y0, y1]; for h in holes: xs.append_array([h[0], h[1]]); ys.append_array([h[2], h[3]])
	xs.sort(); ys.sort()
	for i in xs.size() - 1: for j in ys.size() - 1:
		var a: float = xs[i]; var b: float = xs[i + 1]; var c: float = ys[j]; var d: float = ys[j + 1]; if b - a < .001 or d - c < .001: continue
		var m := Vector2((a + b) * .5, (c + d) * .5); var open := false
		for h in holes: if m.x > h[0] and m.x < h[1] and m.y > h[2] and m.y < h[3]: open = true
		if open: continue
		var uv := [Vector2(a, -c), Vector2(b, -c), Vector2(b, -d), Vector2(a, -d)]; if up: uv = uv.map(func(q): return Vector2(q.y, q.x))
		quad(Vector3(a, c, 0), Vector3(b, c, 0), Vector3(b, d, 0), Vector3(a, d, 0), layer, col, uv, both)
	return self
## a window with frame, cross bars and, if wanted, shutters and a box of flowers
func window(x: float, y: float, w: float, h: float, frame: Color, shutter := Color(0, 0, 0, 0), glow := Color(1.0, .78, .46), flowers := false) -> Make:
	push(Vector3(x, y, 0)); quad(Vector3(-w * .5, -h * .5, -.09), Vector3(w * .5, -h * .5, -.09), Vector3(w * .5, h * .5, -.09), Vector3(-w * .5, h * .5, -.09), LAMP, glow, [Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)])
	for s in [-1.0, 1.0]: box(Vector3(s * w * .5, 0, 0), Vector3(.09, h + .09, .14), PAINT, frame); box(Vector3(0, s * h * .5, 0), Vector3(w + .09, .09, .14), PAINT, frame)
	box(Vector3(0, 0, -.05), Vector3(.045, h, .05), PAINT, frame); for k in ([-.17, .17] if h > 1.1 else [0.0]): box(Vector3(0, h * k, -.05), Vector3(w, .04, .05), PAINT, frame)
	box(Vector3(0, -h * .5 - .06, .06), Vector3(w + .26, .06, .22), PAINT, frame)
	if shutter.a > 0.0:
		for s in [-1.0, 1.0]:
			var c: float = s * (w * .5 + .26); box(Vector3(c, 0, .04), Vector3(.44, h + .06, .05), BOARD, shutter)
			for k in 3: box(Vector3(c, h * (.36 - k * .36), .08), Vector3(.40, .07, .03), PAINT, shutter.darkened(.12))
	if flowers: box(Vector3(0, -h * .5 - .16, .2), Vector3(w * .95, .2, .22), WOOD, Color(.42, .27, .16))
	return pop()
func done(parent: Node3D = null, smooth_shadow := true) -> MeshInstance3D:
	if V.is_empty():
		var no := MeshInstance3D.new(); if parent: parent.add_child(no)
		return no
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_TEX_UV2] = U2; a[Mesh.ARRAY_COLOR] = C; a[Mesh.ARRAY_INDEX] = I
	var tg := PackedFloat32Array(); tg.resize(V.size() * 4)      # which way the picture runs over each face
	for i in range(0, I.size(), 3):
		var p := I[i]; var q := I[i + 1]; var r := I[i + 2]; var e1 := V[q] - V[p]; var e2 := V[r] - V[p]; var u1 := U[q] - U[p]; var u2 := U[r] - U[p]; var det := u1.x * u2.y - u1.y * u2.x; if absf(det) < 1e-9: continue
		var t := (e1 * u2.y - e2 * u1.y) / det; var bt := (e2 * u1.x - e1 * u2.x) / det; t = t.normalized(); var s := 1.0 if N[p].cross(t).dot(bt) > 0.0 else -1.0
		for k in [p, q, r]: tg[k * 4] = t.x; tg[k * 4 + 1] = t.y; tg[k * 4 + 2] = t.z; tg[k * 4 + 3] = s
	for i in V.size(): if tg[i * 4 + 3] == 0.0: tg[i * 4] = 1.0; tg[i * 4 + 3] = 1.0
	a[Mesh.ARRAY_TANGENT] = tg; var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); mesh.surface_set_material(0, mat()); var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; if parent: parent.add_child(mi)
	return mi
