class_name DogBody
extends Node3D
## The dog itself: its skin, fur and bones, and how it stands, trots, gallops, sits and lies. dog.gd decides what it wants.
const DIR := "res://assets/dog/"
## what it can look like: the dark, the pale, the marks over the eyes and on the legs, patches
const COATS := {
	"Black and white": ["0f0d0c", "e9e4da", "0f0d0c", "0f0d0c", 0.0],
	"Red and white": ["6b3216", "efe6d8", "6b3216", "6b3216", 0.0],
	"Blue merle": ["3d444c", "ece8e2", "a5683a", "121315", 1.0],
	"Tricolour": ["0f0d0c", "ece6da", "a3602f", "0f0d0c", 0.0],
	"Sable": ["8a5a2c", "efe6d6", "a87842", "35200f", 1.0],
	"Chocolate": ["3a2013", "e9dfd0", "3a2013", "3a2013", 0.0],
	"Golden": ["b98442", "f2e6cf", "c99a5c", "c99a5c", 0.0]}
static var info := {}
static var raw := {}
static var mesh_: ArrayMesh
var sk: Skeleton3D
var J: Array[Vector3] = []
var par: Array[int] = []
var I := {}
var gb: Array[Basis] = []
var gp: Array[Vector3] = []
var skins: Array[MeshInstance3D] = []
var mat: ShaderMaterial
var eyes: Array[MeshInstance3D] = []
var tongue: MeshInstance3D
var collar: MeshInstance3D
# what is wanted of it
var speed := 0.0
var sit := 0.0
var lie := 0.0
var wag := .3
var pant := 0.0
var look := Vector2.ZERO            # to the left, up
var sniff := 0.0
var bow := 0.0                      # front down, tail up: come and play
var turn := 0.0
var slope := 0.0
var ears := 0.0
var carry := 0.0                    # something in its mouth
var near := true
var ph := 0.0
var t := 0.0
var struck := false
func _init() -> void:
	if info.is_empty(): info = JSON.parse_string(FileAccess.get_file_as_string(DIR + "dog.json")); _load()
	sk = Skeleton3D.new(); add_child(sk); var sn := Skin.new()
	for i in info.bones.size():
		var q: Array = info.bones[i]; I[q[0]] = i; var j := Vector3(q[2][0], q[2][1], q[2][2]); J.append(j); par.append(int(q[1])); sk.add_bone(q[0]); if par[i] >= 0: sk.set_bone_parent(i, par[i])
		sk.set_bone_rest(i, Transform3D(Basis.IDENTITY, j - (J[par[i]] if par[i] >= 0 else Vector3.ZERO))); sn.add_bind(i, Transform3D(Basis.IDENTITY, -j)); gb.append(Basis.IDENTITY); gp.append(j)
	sk.reset_bone_poses(); mat = ShaderMaterial.new(); mat.shader = load("res://shaders/fur.gdshader")
	for i in 11:
		var m := MeshInstance3D.new(); m.mesh = mesh_; sk.add_child(m); m.skeleton = NodePath(".."); m.skin = sn; m.material_override = mat; m.set_instance_shader_parameter("layer", i / 10.0); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if i == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; skins.append(m); m.custom_aabb = AABB(Vector3(-.5, -.2, -.9), Vector3(1, 1.2, 1.8))
	var em := StandardMaterial3D.new(); em.albedo_color = Color(.055, .024, .010); em.roughness = .06; em.metallic_specular = .8; em.clearcoat_enabled = true
	for s in [-1.0, 1.0]: eyes.append(_ball(Vector3(.0128, .0122, .0116), em))
	var tm := StandardMaterial3D.new(); tm.albedo_color = Color(.80, .33, .36); tm.roughness = .35; tongue = _ball(Vector3(.0115, .0035, .040), tm)
	collar = MeshInstance3D.new(); var to := TorusMesh.new(); to.inner_radius = .084; to.outer_radius = .099; to.rings = 28; to.ring_segments = 8; collar.mesh = to; add_child(collar); wear("Black and white", "d8627e"); pose(0.0)
static func _load() -> void:
	var f := FileAccess.open(DIR + "dog.bin", FileAccess.READ); var all := f.get_buffer(f.get_length()); var g := func(k: String) -> PackedByteArray: return all.slice(int(info[k][0]), int(info[k][0]) + int(info[k][1]))
	var v: PackedFloat32Array = g.call("v").to_float32_array(); var nn: PackedFloat32Array = g.call("nrm").to_float32_array(); var c: PackedFloat32Array = g.call("c").to_float32_array(); var n := int(info.n)
	var V := PackedVector3Array(); var N := PackedVector3Array(); var U := PackedVector2Array(); var U2 := PackedVector2Array(); var C := PackedColorArray(); V.resize(n); N.resize(n); U.resize(n); U2.resize(n); C.resize(n)
	for i in n: V[i] = Vector3(v[i * 3], v[i * 3 + 1], v[i * 3 + 2]); N[i] = Vector3(nn[i * 3], nn[i * 3 + 1], nn[i * 3 + 2]); U[i] = Vector2(V[i].x, V[i].z); U2[i] = Vector2(V[i].y, 0); C[i] = Color(c[i * 4], c[i * 4 + 1], c[i * 4 + 2], c[i * 4 + 3])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_TEX_UV2] = U2; a[Mesh.ARRAY_COLOR] = C; a[Mesh.ARRAY_BONES] = g.call("bi").to_int32_array(); a[Mesh.ARRAY_WEIGHTS] = g.call("bw").to_float32_array(); a[Mesh.ARRAY_INDEX] = g.call("idx").to_int32_array()
	mesh_ = ArrayMesh.new(); mesh_.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
func _ball(r: Vector3, m: Material) -> MeshInstance3D: var q := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 1.0; s.height = 2.0; s.radial_segments = 16; s.rings = 10; q.mesh = s; q.scale = r; q.set_meta("r", r); q.material_override = m; add_child(q); return q
func wear(coat: String, col: String) -> void:
	var c: Array = COATS.get(coat, COATS["Black and white"]); mat.set_shader_parameter("dark", Color(c[0])); mat.set_shader_parameter("pale", Color(c[1])); mat.set_shader_parameter("tan_", Color(c[2])); mat.set_shader_parameter("merle", Color(c[3])); mat.set_shader_parameter("patches", c[4])
	var m := StandardMaterial3D.new(); m.albedo_color = Color(col); m.roughness = .6; collar.material_override = m
## how many coats of fur are worth drawing from here
func detail(d: float) -> void:
	var n := 11 if d < 7.0 else 7 if d < 14.0 else 4 if d < 26.0 else 1; near = d < 30.0
	for i in skins.size(): skins[i].visible = i == 0 or n == 11 or (n == 7 and i % 2 == 0) or (n == 4 and i in [3, 6, 8])
	for e: MeshInstance3D in [eyes[0], eyes[1], tongue, collar]: e.visible = near

static func rx(a: float) -> Basis: return Basis(Vector3.RIGHT, a)
static func ry(a: float) -> Basis: return Basis(Vector3.UP, a)
func _child(n: String, b: Basis) -> void: var i: int = I[n]; var p := par[i]; gb[i] = gb[p] * b; gp[i] = gp[p] + gb[p] * (J[i] - J[p])
func update(dt: float) -> void:
	t += dt; var v := absf(speed); var len := .62 if v < 1.5 else lerpf(.80, 1.25, clampf((v - 1.5) / 2.5, 0, 1)) if v < 4.2 else lerpf(1.7, 2.9, clampf((v - 4.2) / 5.0, 0, 1)); var was := ph; ph = fposmod(ph + speed * dt / len, 1.0); struck = v > .2 and (fposmod(was + .5, 1.0) > fposmod(ph + .5, 1.0) or was > ph); pose(dt)
## where a foot is: along the way, and how high
func _foot(k: float, duty: float, reach: float, lift: float) -> Vector2:
	if k < duty: return Vector2(lerpf(-reach, reach, k / duty), 0.0)
	var u := (k - duty) / (1.0 - duty); return Vector2(lerpf(reach, -reach, smoothstep(0, 1, u)), sin(u * PI) * lift)
func pose(_dt: float) -> void:
	var v := absf(speed); var go := clampf(v / .5, 0, 1) * (1.0 - sit) * (1.0 - lie); var tr := smoothstep(1.3, 1.9, v); var ga := smoothstep(3.8, 5.0, v); var a := TAU * ph; var still := 1.0 - go; var br := sin(t * (2.2 if pant < .3 else 9.0)) * (.006 + .008 * pant)
	var y := go * (.006 * cos(a * 2.0) * (1.0 - tr) + tr * (1.0 - ga) * .016 * cos(a * 2.0 + .8) + ga * .045 * sin(a + .6)) - ga * .03 - bow * .05; var pitch := ga * .11 * sin(a - .7) + slope - bow * .50; var flex := ga * .30 * sin(a + .5)
	y = lerpf(y, -.030, sit); y = lerpf(y, -.295, lie); pitch = lerpf(pitch, .70, sit); pitch = lerpf(pitch, .03, lie)
	var piv := J[I.chest].lerp(J[I.body], ga); gb[0] = Basis.IDENTITY; gp[0] = Vector3.ZERO; var b := Basis(Vector3.BACK, go * .03 * sin(a) * (1.0 - ga) - turn * .12 * ga) * rx(pitch); gb[I.body] = b; gp[I.body] = piv + Vector3(0, y + br * .4, 0) + b * (J[I.body] - piv)
	_child("hips", ry(-turn * .25 + sin(t * 11.0) * .07 * wag * still) * rx(-flex - sit * .28 + bow * .22)); _child("chest", ry(turn * .25) * rx(flex * .35 + br))
	var dip := sniff * 1.05 * (1.0 - sit); _child("neck", ry(clampf(look.x, -1.3, 1.3) * .5 + turn * .3) * rx(-pitch * .72 - dip * .95 - ga * .22 - tr * .10 + look.y * .35 - bow * .05 + sit * .12 - lie * .10)); _child("head", ry(clampf(look.x, -1.3, 1.3) * .5) * Basis(Vector3.BACK, sin(t * .6) * .05 * still) * rx(-pitch * .28 + dip * .55 + ga * .16 + look.y * .65 + sin(t * 13.0) * .03 * sniff)); _child("jaw", rx(-.06 - pant * (.20 + .05 * sin(t * 18.0)) - carry * .24 + sniff * .05))
	for s in [-1.0, 1.0]: _child("earL" if s < 0 else "earR", Basis(Vector3.BACK, -s * (.10 + ears * .25) + .05 * sin(t * 1.3 + s)) * rx(-ga * .5 - ears * .5 - absf(sin(a)) * tr * .12))
	var up := -.28 + wag * .55 + tr * .30 + ga * .25 + bow * 1.1 - sit * .55 - lie * .25; var wv := sin(t * lerpf(5.0, 13.0, wag)) * wag
	_child("tail1", ry(wv * .35) * rx(up * .8 - pitch * .6)); _child("tail2", ry(wv * .40 + sin(t * .9) * .05) * rx(up * .45)); _child("tail3", ry(wv * .40) * rx(up * .35))
	# legs
	var duty := lerpf(lerpf(.64, .50, tr), .34, ga); var len := .62 if v < 1.5 else lerpf(.80, 1.25, clampf((v - 1.5) / 2.5, 0, 1)) if v < 4.2 else lerpf(1.7, 2.9, clampf((v - 4.2) / 5.0, 0, 1)); var reach := minf(len * duty * .5, .27) * go * signf(speed if speed != 0.0 else 1.0); var lift := lerpf(.045, .085, tr) * go
	for s in ["L", "R"]:
		var sg := -1.0 if s == "L" else 1.0; var r := 0 if s == "L" else 1
		var kf := fposmod(ph + lerpf(lerpf([.0, .5][r], [.0, .5][r], tr), [.0, .14][r], ga), 1.0); var kh := fposmod(ph + lerpf(lerpf([.75, .25][r], [.5, .0][r], tr), [.52, .62][r], ga), 1.0)
		# front: shoulder, elbow, wrist
		var f := _foot(kf, duty, reach, lift); _child("uarm" + s, Basis.IDENTITY); var w := J[I["fpaw" + s]] + Vector3(0, f.y, f.x - .02 * ga) + Vector3(0, slope * .2, 0); w = w.lerp(Vector3(sg * .066, .085, -.235), sit * .85); w = w.lerp(Vector3(sg * .085, .030, -.400), lie); w = w.lerp(Vector3(sg * .085, .045, -.35), bow * .9)
		var bend := f.y / .085; _reach("uarm" + s, "farm" + s, "fpaw" + s, w, Vector3(0, -.15, 1)); gb[I["fpaw" + s]] = rx(-bend * 1.0 - lie * 1.25 - bow * 1.0 + sit * .05)
		# behind: hip, knee, hock
		var h := _foot(kh, duty, reach, lift); _child("thigh" + s, Basis.IDENTITY); var hp := J[I["hpaw" + s]] + Vector3(0, h.y, h.x); var tilt := clampf(h.x * 1.1, -.35, .5) + h.y * 5.0; var hk := hp + rx(-tilt) * (J[I["hock" + s]] - J[I["hpaw" + s]])
		hk = hk.lerp(Vector3(sg * .095, .030, .285), sit); hk = hk.lerp(Vector3(sg * .125, .030, .235), lie); _reach("thigh" + s, "shin" + s, "hock" + s, hk, Vector3(sg * .15, .2, -1)); gb[I["hock" + s]] = rx(-tilt * (1.0 - sit) * (1.0 - lie) - maxf(sit, lie) * 1.45); _child("hpaw" + s, Basis.IDENTITY); gb[I["hpaw" + s]] = rx(-h.y * 9.0)
	for i in J.size():
		var p := par[i]
		if p < 0: continue
		var q := gb[p].inverse(); sk.set_bone_pose_position(i, q * (gp[i] - gp[p])); sk.set_bone_pose_rotation(i, (q * gb[i]).get_rotation_quaternion())
	var hb := gb[I.head]; var hd := gp[I.head] - hb * J[I.head]
	for q in 2: var e := eyes[q]; e.transform = Transform3D(hb * Basis.from_scale(e.get_meta("r") * Vector3(1, 1.0 - .9 * float(fposmod(t, 3.7) < .11), 1)), hd + hb * Vector3((-1.0 if q == 0 else 1.0) * float(info.eye[0]), info.eye[1], info.eye[2]))
	var jb := gb[I.jaw]; tongue.scale = Vector3.ONE; tongue.transform = Transform3D(jb * rx(.10 - pant * .25) * Basis.from_scale(tongue.get_meta("r") * Vector3(1, 1, lerpf(.45, 1.05, pant))), gp[I.jaw] + jb * (Vector3(info.mouth[0], info.mouth[1], info.mouth[2]) - J[I.jaw] + Vector3(0, .0, -pant * .022)))
	var nb := gb[I.neck]; collar.transform = Transform3D(nb * rx(-.72), gp[I.neck] + nb * Vector3(0, .034, -.026))
func at_mouth() -> Vector3: return global_transform * (gp[I.jaw] + gb[I.jaw] * Vector3(0, .004, -.115))
func _reach(a: String, b: String, c: String, to: Vector3, pole: Vector3) -> void:
	var i: int = I[a]; var j: int = I[b]; var k: int = I[c]; var A := gp[i]; var l1 := J[i].distance_to(J[j]); var l2 := J[j].distance_to(J[k]); var d := to - A; var L := clampf(d.length(), absf(l1 - l2) + .01, (l1 + l2) * .997); d = d.normalized(); var n := (pole - d * pole.dot(d)).normalized(); var ca := clampf((l1 * l1 + L * L - l2 * l2) / (2.0 * l1 * L), -1, 1)
	var el := A + d * l1 * ca + n * l1 * sqrt(1.0 - ca * ca); var en := A + d * L; gb[i] = Basis(Quaternion((J[j] - J[i]).normalized(), (el - A).normalized())); gb[j] = Basis(Quaternion((J[k] - J[j]).normalized(), (en - el).normalized())); gp[j] = el; gp[k] = en
