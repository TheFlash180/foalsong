class_name Crowd
extends MultiMeshInstance3D
## The people who came to watch: one drawing call for a whole stand.
static var _m: ArrayMesh
var cheer := 0.0
var want := 0.0
var full := 0

func _init(seats: Array, seed_: int) -> void:
	var r := RandomNumberGenerator.new(); r.seed = seed_; var l := seats.duplicate(); for i in range(l.size() - 1, 0, -1): var j := r.randi_range(0, i); var t = l[i]; l[i] = l[j]; l[j] = t
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = _mesh(); full = int(l.size() * .82); mm.instance_count = full
	for i in full: mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, l[i][1] + r.randf_range(-.25, .25)), l[i][0] + Vector3(0, .02, 0))); mm.set_instance_custom_data(i, Color(r.randf(), 0, 0, 0))
	multimesh = mm; var m := ShaderMaterial.new(); m.shader = load("res://shaders/crowd.gdshader"); material_override = m; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; visibility_range_end = 300.0; busy(false)
func busy(on: bool) -> void: multimesh.visible_instance_count = full if on else int(full * .16)
func _process(dt: float) -> void: want = maxf(0.0, want - dt * .22); cheer = lerpf(cheer, want, 1.0 - exp(-dt * 5.0)); (material_override as ShaderMaterial).set_shader_parameter("cheer", cheer)

## a sitting person, facing -z, the seat at y 0
static func _mesh() -> ArrayMesh:
	if _m: return _m
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_blob(st, 0, Vector3(0, .32, .02), Vector3(0, .62, .0), .155, .175, .72); _blob(st, 0, Vector3(0, .60, 0), Vector3(0, .82, .0), .175, .10, .66)      # body
	_blob(st, 1, Vector3(0, .82, 0), Vector3(0, .93, -.01), .052, .05, 1.0); _blob(st, 1, Vector3(0, .97, -.025), Vector3(0, 1.06, -.02), .075, .088, 1.08)      # neck, head
	_blob(st, 2, Vector3(0, 1.03, .025), Vector3(0, 1.10, .01), .094, .086, 1.05); _blob(st, 2, Vector3(0, .88, .06), Vector3(0, 1.02, .055), .06, .085, .7)
	_blob(st, 6, Vector3(0, 1.105, -.01), Vector3(0, 1.125, -.01), .19, .18, 1.1); _blob(st, 6, Vector3(0, 1.12, 0), Vector3(0, 1.19, 0), .10, .085, 1.0)
	for s in [-1.0, 1.0]:
		_blob(st, 3, Vector3(s * .09, .27, .02), Vector3(s * .11, .27, -.40), .088, .066, 1.0); _blob(st, 3, Vector3(s * .11, .26, -.41), Vector3(s * .11, -.12, -.36), .062, .048, 1.0); _blob(st, 3, Vector3(s * .11, -.14, -.36), Vector3(s * .115, -.15, -.50), .045, .04, 1.0)
		_blob(st, 4, Vector3(s * .19, .78, 0), Vector3(s * .235, .52, -.05), .056, .045, 1.0); _blob(st, 4, Vector3(s * .235, .52, -.05), Vector3(s * .13, .40, -.28), .045, .036, 1.0)
	st.index(); _m = st.commit(); return _m
static func _blob(st: SurfaceTool, part: int, a: Vector3, b: Vector3, ra: float, rb: float, flat: float) -> void:
	var y := (b - a).normalized(); var x := (Vector3.RIGHT if absf(y.x) < .8 else Vector3.UP).cross(y).normalized().cross(y) * -1.0; var z := x.cross(y); var P := []; var N := 8; var rows := [[-.8, .55], [-.2, .95], [.0, 1.0], [1.0, 1.0], [1.2, .9], [1.75, .5]]
	for q in rows:
		var k := clampf(q[0], 0.0, 1.0); var rr := lerpf(ra, rb, k); var o: float = (q[0] if q[0] < 0.0 else maxf(0.0, q[0] - 1.0)); var c := a.lerp(b, k) + y * o * rr * .9; var row := []
		for i in N: var g := TAU * i / N; row.append(c + (x * cos(g) + z * sin(g) * flat) * rr * q[1])
		P.append(row)
	var tri := func(p: Array, c: Vector3) -> void: for v: Vector3 in p: st.set_color(Color(part / 7.0, clampf(.55 + v.y * .5, 0, 1), 0)); st.set_normal((v - c).normalized()); st.add_vertex(v)
	for q in P.size() - 1: for i in N: var j := (i + 1) % N; var c := a.lerp(b, clampf(rows[q][0], 0, 1)); tri.call([P[q][i], P[q + 1][i], P[q][j]], c); tri.call([P[q][j], P[q + 1][i], P[q + 1][j]], c)
	var top := a.lerp(b, 1.0) + y * rb * .9; var bot := a - y * ra * .9; for i in N: var j := (i + 1) % N; tri.call([P[-1][i], top, P[-1][j]], b); tri.call([P[0][j], bot, P[0][i]], a)
