class_name AirLife
extends Node3D
## What flies: butterflies over the flowers by day, a flock of birds high up that turns about the valley.
const N := 26
const B := 16
var w: World
var fly: MultiMeshInstance3D
var flock: MultiMeshInstance3D
var P := PackedVector3Array()
var V := PackedVector3Array()
var ph := PackedFloat32Array()
var t := 0.0
func _init(world: World) -> void:
	w = world; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var r := RandomNumberGenerator.new(); r.seed = 77
	fly = _many(_wings([[0, -.4], [.55, -1.0], [1.0, -.75], [.80, -.1], [.62, .55], [.30, .75], [0, .35]], .034), N, 13.0, 1.15, 0.0); flock = _many(_wings([[0, -.28], [.45, -.34], [1.0, .02], [.42, .06], [.10, .22], [.12, .52], [0, .50]], .42), B, 7.0, .55, 1.0)
	var cols := [Color(.95, .62, .10), Color(.93, .90, .80), Color(.22, .40, .85), Color(.96, .82, .20), Color(.80, .22, .18), Color(.62, .36, .78)]
	for i in N: var c: Color = cols[i % 6]; fly.multimesh.set_instance_custom_data(i, Color(r.randf(), c.r, c.g, c.b)); P.append(Vector3(r.randf_range(-22, 22), 1, r.randf_range(-22, 22))); V.append(Vector3.ZERO); ph.append(r.randf() * TAU)
	for i in B: flock.multimesh.set_instance_custom_data(i, Color(r.randf(), .10, .09, .10))
	fly.visibility_range_end = 60.0; flock.custom_aabb = AABB(Vector3(-900, 0, -900), Vector3(1800, 300, 1800))
func _many(mesh: Mesh, n: int, beat: float, lift: float, glide: float) -> MultiMeshInstance3D:
	var q := MultiMeshInstance3D.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = mesh; mm.instance_count = n; q.multimesh = mm; var m := ShaderMaterial.new(); m.shader = load("res://shaders/wings.gdshader"); m.set_shader_parameter("beat", beat); m.set_shader_parameter("lift", lift); m.set_shader_parameter("glide", glide); q.material_override = m; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(q); return q
func _wings(o: Array, s: float) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sg in [-1.0, 1.0]:
		for i in range(1, o.size() - 1):
			for k in [0, i, i + 1]: var q: Array = o[k]; st.set_color(Color(1.0 - absf(q[0]) * .8, 0, 0, 0)); st.set_normal(Vector3.UP); st.add_vertex(Vector3(q[0] * sg, 0, q[1]) * s)
	return st.commit()
func _process(dt: float) -> void:
	t += dt; var cam := get_viewport().get_camera_3d(); if cam == null: return
	var c := cam.global_position; var day := w.dark() < .35 and w.rain < .3; fly.visible = day and w.indoors < .5; flock.visible = w.dark() < .5
	if fly.visible:
		for i in N:
			var p := P[i]; ph[i] += dt * (1.2 + sin(t * .9 + i) * 1.4); var v := Vector3(sin(ph[i]), 0, cos(ph[i])) * (.7 + .5 * sin(t * 1.7 + i * 2.0)); p += v * dt
			var d := Vector2(p.x - c.x, p.z - c.z)
			if absf(d.x) > 24.0: p.x -= signf(d.x) * 48.0
			if absf(d.y) > 24.0: p.z -= signf(d.y) * 48.0
			if absf(d.x) > 72.0 or absf(d.y) > 72.0: p.x = c.x + fposmod(d.x, 48.0) - 24.0; p.z = c.z + fposmod(d.y, 48.0) - 24.0
			p.y = w.height(p.x, p.z) + .75 + .45 * sin(t * 1.3 + i * 1.9) + .10 * sin(t * 5.0 + i); P[i] = p; var on: bool = w.ground(p.x, p.z).r < .25 and w.ground(p.x, p.z).g < .2 and w.depth(p.x, p.z) <= 0.0
			fly.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, atan2(-v.x, -v.z)).scaled(Vector3.ONE * (1.0 if on else .001)), p))
	if flock.visible:
		var a := t * .055; var m := Vector3(sin(a) * 170.0, 48.0 + 10.0 * sin(t * .11), cos(a * 1.31) * 150.0)
		var f := Vector3(cos(a) * 170.0 * .055, .0, -sin(a * 1.31) * 150.0 * .072).normalized(); var s := f.cross(Vector3.UP)
		for i in B:
			var row := (i + 1) / 2; var side := 1.0 if i % 2 else -1.0; var p := m - f * (row * 1.9 + .5 * sin(t * .5 + i * 1.7)) + s * side * (row * 1.6 + .4 * sin(t * .41 + i)) + Vector3(0, .5 * sin(t * .6 + i * 2.1), 0)
			flock.multimesh.set_instance_transform(i, Transform3D(Basis.looking_at(f + Vector3(0, .04 * sin(t + i), 0)), p))
