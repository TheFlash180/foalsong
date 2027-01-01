class_name Tack
extends RefCounted
## What a horse wears: saddle and cloth, bridle or halter, leg wraps, and the parts that hang and swing: stirrups and reins.

const LEATHER := {"black": "17120f", "havana": "3a1f12", "chestnut": "6b3416", "tan": "9a5b2c", "oxblood": "4a1414", "white": "e8e0d4", "gold": "c8912e"}
var h: Horse
var on := {}
var mats := {}
var irons: Array[Node3D] = []
var straps: Array[MeshInstance3D] = []
var reins: MeshInstance3D
var rm := ArrayMesh.new()
var swing := Vector2.ZERO
var sv := Vector2.ZERO
var foot := [null, null]      # where a rider's foot holds the iron
var hands := []               # two places, or empty
var bar := [Vector3.ZERO, Vector3.ZERO]
var bit := [Vector3.ZERO, Vector3.ZERO]
var hang := [Vector3.ZERO, Vector3.ZERO]
static var _iron: ArrayMesh

static func fresh() -> Dictionary: return {"saddle": "english", "head": "bridle", "leather": "havana", "pad": "2f4a8c", "trim": "f4efe2", "wrap": "", "halter": "d8627e", "glitter": false}
static func bare() -> Dictionary: var f := fresh(); f.saddle = "none"; f.head = "none"; return f

func _init(x: Horse) -> void: h = x
func wear(o: Dictionary) -> void:
	on = o; var eng: bool = on.saddle == "english"; var wes: bool = on.saddle == "western"; var br: bool = on.head == "bridle"; var ha: bool = on.head == "halter"
	var vis := {"pad": eng, "blanket": wes, "seat": eng, "wseat": wes, "whorn": wes, "flap": eng, "skirt": wes, "girth": eng or wes, "nose": br or ha, "brow": br, "cheek": br or ha, "throat": br or ha, "bit": br, "wrap": on.wrap != ""}
	var le := Color(LEATHER[on.leather]); var tr := Color(on.trim); var pc := Color(on.pad)
	for p in vis:
		var m: MeshInstance3D = h.parts.get(p); if m == null: continue
		m.visible = vis[p]; if not vis[p]: continue
		var k := 0; var c := le; var t := le.lightened(.35)
		if p == "pad": k = 1; c = pc; t = tr
		elif p == "blanket": k = 2; c = pc; t = tr
		elif p == "bit": k = 3; c = Color(.78, .78, .80)
		elif p == "wrap": k = 4; c = Color(on.wrap); t = tr
		elif p == "girth": c = le.darkened(.3)
		elif p in ["seat", "wseat"]: c = le.lightened(.03)
		elif ha: k = 5; c = Color(on.halter); t = tr
		_mat(p, k, c, t, m)
	for i in 2: if irons.size() < 2: _make(i)
	for i in 2: irons[i].visible = eng or wes; straps[i].visible = eng or wes; straps[i].material_override = _mat("flap" if eng else "skirt", 0, le, le.lightened(.35), null)
	reins.visible = br or ha; reins.material_override = _mat("rein", 0 if br else 5, le.darkened(.15) if br else Color(on.halter), le if br else tr, null)
	_find()
func _mat(p: String, k: int, c: Color, t: Color, m: MeshInstance3D) -> ShaderMaterial:
	if not mats.has(p): mats[p] = ShaderMaterial.new(); mats[p].shader = preload("res://shaders/tack.gdshader"); mats[p].set_shader_parameter("pattern", Horse.tex("pattern.png"))
	var q: ShaderMaterial = mats[p]; q.set_shader_parameter("kind", k); q.set_shader_parameter("col", c); q.set_shader_parameter("trim", t); q.set_shader_parameter("glitter", 1.0 if on.glitter and k in [1, 2, 4] else 0.0)
	if m: m.material_override = q
	return q
func _make(_i: int) -> void:
	if _iron == null:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 0
		var pth: Array[Vector3] = []; for a in 25: var t := lerpf(-.78, PI + .78, a / 24.0); pth.append(Vector3(cos(t) * .066, .075 + sin(t) * .070, 0))
		for i in pth.size(): 
			var d := (pth[mini(i + 1, 24)] - pth[maxi(i - 1, 0)]).normalized(); var b := d.cross(Vector3.BACK)
			for k in 7: var a := TAU * k / 6.0; st.set_uv(Vector2(k / 6.0, i / 24.0)); st.add_vertex(pth[i] + (b * cos(a) + Vector3.BACK * sin(a) * 1.5) * .0055)
		for i in 24: for k in 6: var q := i * 7 + k; for o in [0, 1, 7, 1, 8, 7]: st.add_index(q + o)
		n = 175
		for q in [[Vector3(-.052, .018, -.026), Vector3(.052, .018, -.026), Vector3(.052, .018, .026), Vector3(-.052, .018, .026)], [Vector3(-.052, .010, -.026), Vector3(.052, .010, -.026), Vector3(.052, .010, .026), Vector3(-.052, .010, .026)], [Vector3(-.052, .010, -.026), Vector3(.052, .010, -.026), Vector3(.052, .018, -.026), Vector3(-.052, .018, -.026)], [Vector3(-.052, .010, .026), Vector3(.052, .010, .026), Vector3(.052, .018, .026), Vector3(-.052, .018, .026)]]:
			for v in 4: st.set_uv(Vector2(.5, .5)); st.add_vertex(q[v])
			for o in [0, 1, 2, 0, 2, 3]: st.add_index(n + o)
			n += 4
		st.generate_normals(); _iron = st.commit()
	var m := MeshInstance3D.new(); m.mesh = _iron; h.add_child(m); irons.append(m); m.material_override = _mat("iron", 3, Color(.80, .80, .82), Color.WHITE, null)
	var s := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = Vector3(.007, 1.0, .026); s.mesh = bx; h.add_child(s); straps.append(s)
	if reins == null: reins = MeshInstance3D.new(); reins.mesh = rm; h.add_child(reins); reins.custom_aabb = AABB(Vector3(-1, 0, -2.5), Vector3(2, 3, 3))
## places on this particular horse
func _find() -> void:
	var fl: PackedVector3Array = h.made.parts.flap.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]; var n := fl.size() / 2; var bt: PackedVector3Array = h.made.parts.bit.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]; var k := h.J[HorseMesh.idx.scapL].y / 1.5
	for i in 2:
		var sg := -1.0 if i == 0 else 1.0; var best := Vector3.ZERO; var out := 0.0; var low := Vector3.ZERO; var lo := INF
		for q in range(0, fl.size()): var v := fl[q]; if v.x * sg > 0.0: out = maxf(out, absf(v.x)); if v.y < lo: lo = v.y; low = v
		best = Vector3(sg * out * .62, h.back_y(low.z) - .07 * k, low.z + .02 * k); bar[i] = best; hang[i] = Vector3(sg * (out + .045), best.y - .60 * minf(1.1, k) , low.z + .035 * k)
		var c := Vector3.ZERO; var m := 0
		for v in bt: if v.x * sg > 0.0: c += v; m += 1
		bit[i] = c / maxi(1, m)
	bar[0].z = bar[1].z; hang[0].z = hang[1].z; hang[0].y = hang[1].y; bar[0].y = bar[1].y

## where the seat bones go: on the lowest part of the saddle
func seat() -> Vector3: var z: float = bar[1].z + .105 * h.J[HorseMesh.idx.scapL].y / 1.5; var y := h.back_y(z) + {"english": .058, "western": .066}.get(on.get("saddle", "none"), .004) as float; return h.anim.at("body", Vector3(0, y, z))
func iron_at(i: int) -> Vector3: return h.anim.at("body", hang[i])

func update(dt: float, acc: Vector2) -> void:
	if not (irons.size() == 2 and h.anim.fine): return
	var bt: Basis = h.anim.gb[HorseMesh.idx.body]
	if irons[0].visible:
		sv += (-swing * 60.0 - sv * 3.0 + acc) * dt; swing += sv * dt; swing = swing.limit_length(.6)
		for i in 2:
			var a := h.anim.at("body", bar[i]); var b: Vector3 = foot[i] if foot[i] != null else h.anim.at("body", hang[i] + Vector3(absf(swing.x) * (-1.0 if i == 0 else 1.0) * .25, 0, swing.y * .3)); var top := b + bt * Vector3(0, .150, 0); var d := top - a; var y := d.normalized(); var z := bt.z; var x := y.cross(z).normalized(); straps[i].transform = Transform3D(Basis(x, d, x.cross(y)), (a + top) * .5); irons[i].transform = Transform3D(bt * Basis(Vector3.UP, (.18 if i == 0 else -.18)), b)
	if reins.visible: _reins()

func _reins() -> void:
	rv.clear(); rn.clear(); var a := h.anim.at("head", bit[0]); var b := h.anim.at("head", bit[1]); var k := h.J[HorseMesh.idx.scapL].y / 1.5; var L: Vector3; var R: Vector3
	if on.head == "halter":
		if not hands.is_empty(): var j := h.anim.at("head", (bit[0] + bit[1]) * .5 + Vector3(0, -.06, .02) * k); _rope(j, hands[0], .16, .010)
		_lay(); return
	if hands.is_empty(): L = h.anim.at("neck1", Vector3(-.115 * k, h.back_y(h.J[HorseMesh.idx.neck1].z) + .02, h.J[HorseMesh.idx.neck1].z - .10 * k)); R = L * Vector3(-1, 1, 1)
	else: L = hands[0]; R = hands[1]
	_rope(a, L, .030, .008, BOW * k * signf(a.x - b.x)); _rope(b, R, .030, .008, BOW * k * signf(b.x - a.x))
	if hands.is_empty(): _rope(L, (L + R) * .5 + Vector3(0, .05 * k, 0), -.02, .008); _rope(R, (L + R) * .5 + Vector3(0, .05 * k, 0), -.02, .008)
	else: var m := (L + R) * .5 + Vector3(.03, -.17, -.10); _rope(L, m, .03, .007); _rope(R, m, .03, .007)
	_lay()
## the straps of this picture. They are all alike, so which points make a triangle is worked out once for each number of straps
var rv := PackedVector3Array()
var rn := PackedVector3Array()
const RN := 10
const BOW := .112
static var webs := {}
func _lay() -> void:
	rm.clear_surfaces(); var ropes := rv.size() / (4 * (RN + 1)); if ropes == 0: return
	if not webs.has(ropes):
		var ix := PackedInt32Array(); var uv := PackedVector2Array()
		for o in ropes:
			var z := o * 4 * (RN + 1)
			for i in RN + 1: for e in 4: uv.append(Vector2(.3 + (e % 2) * .4, i / float(RN)))
			for i in RN:
				for e in 4: var q := z + i * 4 + e; var f := z + i * 4 + (e + 1) % 4; ix.append_array([q, q + 4, f, f, q + 4, f + 4])
		webs[ropes] = [ix, uv]
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = rv; a[Mesh.ARRAY_NORMAL] = rn; a[Mesh.ARRAY_TEX_UV] = webs[ropes][1]; a[Mesh.ARRAY_INDEX] = webs[ropes][0]; rm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
func _rope(a: Vector3, b: Vector3, sag: float, wd: float, bow := 0.0) -> void:
	var s := (b - a).normalized().cross(Vector3.UP).normalized(); var sw := s * wd * .35; var u := Vector3(0, wd, 0); var up := Vector3.UP
	var side: Vector3 = h.anim.gb[HorseMesh.idx.neck2].x      # the reins lie along the neck, not through it
	for i in RN + 1:
		var t := i / float(RN); var p := a.lerp(b, t); p.y -= sag * 4.0 * t * (1.0 - t)
		if bow != 0.0: p += side * bow * sin(PI * pow(t, .8))
		rv.append(p + u); rv.append(p + sw); rv.append(p - u); rv.append(p - sw); rn.append(up); rn.append(s); rn.append(-up); rn.append(-s)
