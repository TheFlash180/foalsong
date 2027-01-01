class_name Pin
extends Node3D
## A rosette on the bridle, for the rest of the day.
var s: Steed
var day := 0
func _init(st: Steed, medal: int) -> void:
	s = st; process_priority = 200; day = Game.S.day; var c: Color = [Color.WHITE, Color(.72, .20, .22), Color(.16, .30, .66), Color(.80, .14, .30)][medal]; var c2: Color = [Color.WHITE, Color(.96, .90, .80), Color(.92, .94, 1.0), Color(1.0, .80, .30)][medal]; var f := SurfaceTool.new(); f.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in 2:
		var r1: float = [.066, .047][ring]; var z: float = [0.0, .006][ring]; var n := 36
		for i in n:
			var a := TAU * i / n; var b := TAU * (i + 1) / n; var za := z + (.007 if i % 2 == 0 else 0.0); var zb := z + (0.0 if i % 2 == 0 else .007); f.set_color(c if ring == 0 else c2)
			for v in [Vector3(0, 0, z + .003), Vector3(cos(b) * r1, sin(b) * r1, zb), Vector3(cos(a) * r1, sin(a) * r1, za)]: f.add_vertex(v)
	for i in 20: var a := TAU * i / 20; var b := TAU * (i + 1) / 20; f.set_color(Color(1, .97, .9)); for v in [Vector3(0, 0, .016), Vector3(cos(b), sin(b), 0) * .027 + Vector3(0, 0, .013), Vector3(cos(a), sin(a), 0) * .027 + Vector3(0, 0, .013)]: f.add_vertex(v)
	for q in [-1.0, 1.0]: f.set_color(c if q < 0 else c2); var a := Vector3(q * .004 - .016, -.03, -.003); var b := a + Vector3(.032, 0, 0); var d := Vector3(q * .030, -.15, .004); var e := [a, b, b + d, a, b + d, a + d]; for v in e: f.add_vertex(v)
	f.generate_normals(); var m := MeshInstance3D.new(); m.mesh = f.commit(); var t := StandardMaterial3D.new(); t.vertex_color_use_as_albedo = true; t.roughness = .38; t.cull_mode = BaseMaterial3D.CULL_DISABLED; m.material_override = t; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 60.0; add_child(m); top_level = true
static func give(st: Steed, medal: int) -> void:
	for q in st.get_children(): if q is Pin: q.queue_free()
	st.add_child(Pin.new(st, medal))
func _process(_dt: float) -> void:
	if day != int(Game.S.day): queue_free(); return
	var an := s.h.anim; var k := s.size(); var a := s.h.global_transform * an.at("head", spot(-1)); var b := s.h.global_transform * an.at("head", spot(-1) + Vector3(-.1, 0, 0)); var up := s.h.global_transform * an.at("head", spot(-1) + Vector3(0, .1, -.01)); var z := (b - a).normalized(); var y := (up - a).normalized(); var x := y.cross(z).normalized(); global_transform = Transform3D(Basis(x, z.cross(x), z).scaled(Vector3.ONE * k), a + z * .012)
func spot(sd: int) -> Vector3: var j: Vector3 = s.h.J[HorseMesh.idx.head]; return j + Vector3(sd * .105, -.035, -.045)
