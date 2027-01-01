class_name Person
extends Node3D
## A person as you see them: any body and face, clothes that follow it, hair, hats. How they move is in person_anim.gd.

const DIR := "res://assets/rider/"
const SKINS := {"fair": "Fair", "freckles": "Rosy", "natural": "Warm", "bronze": "Sun-kissed", "east": "Golden", "deep": "Deep", "older": "Older", "man": "", "man_deep": "", "man_old": ""}
const HAIRS := {"braid": "Braid", "ponytail": "Ponytail", "long": "Long", "waves": "Loose waves", "bob": "Swept bob", "fringe": "Fringe", "wavy": "Curls", "afro": "Afro", "short": "Short", "none": "None"}
const TOPS := {"tshirt": "T-shirt", "polo": "Polo shirt", "shirt": "Shirt", "blouse": "Laced blouse", "sweater": "Fisherman's jumper", "knit": "Cable knit", "lusekofta": "Nordic cardigan", "hoodie": "Hoodie", "jacket": "Show jacket", "dungarees": "Dungarees"}
const BOTTOMS := {"breeches": "Breeches", "jeans": "Jeans", "bootcut": "Bootcut jeans"}
const BOOTS := {"tallboots": "Riding boots", "ankleboots": "Jodhpur boots", "trainers": "Trainers"}
const HATS := {"none": "None", "helmet": "Riding helmet", "velvet": "Velvet cap", "straw": "Straw hat", "stetson": "Western hat", "fedora": "Trilby", "beanie": "Woolly hat"}
const EYES := ["brown", "brownlight", "green", "bluegreen", "blue", "lightblue", "deepblue", "grey", "ice"]
const FACE := ["weight", "muscle", "face_width", "face_length", "roundness", "eye_size", "eye_tilt", "eye_apart", "brow_height", "nose_width", "nose_length", "nose_tip", "nose_bridge", "cheekbones", "cheeks", "mouth_width", "lips", "chin", "jaw", "ears", "asian", "african"]
## faces to begin with: everything can be changed afterwards
const READY := {
	"Clover": {"skin": "fair", "eye": "green", "hair": "braid", "hair_col": "a44a1e", "freckles": .7, "shapes": {"roundness": .4, "nose_tip": .4, "cheeks": .3, "eye_size": .3, "mouth_width": .2, "chin": -.2}},
	"Hazel": {"skin": "natural", "eye": "brownlight", "hair": "waves", "hair_col": "5a3018", "freckles": .0, "shapes": {"face_length": .1, "cheekbones": .4, "lips": .3, "eye_tilt": .2, "nose_width": -.3, "jaw": -.2}},
	"Ivy": {"skin": "natural", "eye": "lightblue", "hair": "long", "hair_col": "d8b070", "freckles": .0, "shapes": {"face_width": -.3, "eye_size": .2, "nose_length": -.2, "nose_width": -.3, "lips": .1, "chin": .2, "brow_height": .2}},
	"Juniper": {"skin": "bronze", "eye": "brown", "hair": "ponytail", "hair_col": "3a2114", "freckles": .2, "shapes": {"cheekbones": .5, "eye_tilt": .3, "mouth_width": .4, "lips": .3, "jaw": .1, "nose_bridge": .2}},
	"Mei": {"skin": "east", "eye": "brown", "hair": "fringe", "hair_col": "15100e", "freckles": .0, "shapes": {"asian": .8, "roundness": .2, "eye_size": .1, "nose_length": -.2, "chin": -.1, "lips": .2}},
	"Amara": {"skin": "deep", "eye": "brown", "hair": "afro", "hair_col": "15100e", "freckles": .0, "shapes": {"african": .7, "cheekbones": .4, "eye_size": .3, "lips": .1, "jaw": -.2, "face_width": -.1}},
	"Rosalind": {"skin": "freckles", "eye": "grey", "hair": "bob", "hair_col": "6e2418", "freckles": .3, "shapes": {"roundness": .5, "cheeks": .5, "nose_tip": .2, "eye_apart": .2, "mouth_width": -.2, "lips": .3}},
	"Wren": {"skin": "bronze", "eye": "bluegreen", "hair": "wavy", "hair_col": "7a4e2c", "freckles": .5, "shapes": {"african": .25, "eye_size": .4, "nose_width": .1, "lips": .3, "chin": -.2, "roundness": .2}},
}
const MIXES := ["_blink", "_smile", "_open", "_brow"]
static var info := {}
static var _all: PackedByteArray
static var _keep := {}
static var _tex := {}
static var names: Array[String] = []
static var parents: PackedInt32Array
static var idx := {}
static var lock := Mutex.new()
var look := {}
var J: PackedVector3Array
var tall := 1.0
var sk: Skeleton3D
var parts := {}
var mats := {}
var hat: MeshInstance3D
var anim: PersonAnim
var V: PackedVector3Array

static func fresh() -> Dictionary:
	return {"shapes": {}, "height": 1.0, "skin": "natural", "tone": 1.0, "blush": .3, "freckles": .0, "lips": .15, "lip": "a83a3f", "lids": .0, "lid": "a87860", "hair": "braid", "hair_col": "5a3018", "ends": "", "eye": "green", "brow": "",
		"top": "shirt", "top_col": "b8344a", "top_col2": "f2e8d8", "top_kind": 1, "bottom": "jeans", "bottom_col": "e8dfcc", "boots": "ankleboots", "boots_col": "4a2a18", "gloves": false, "gloves_col": "2a1c16", "hat": "none", "hat_col": "2a2440"}

static func load_all() -> void:
	lock.lock()
	if info.is_empty():
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "people.json")); _all = FileAccess.get_file_as_bytes(DIR + "people.bin")
		for i in d.bones.size(): names.append(d.bones[i].n); parents.append(int(d.bones[i].p)); idx[d.bones[i].n] = i
		info = d
	lock.unlock()
static func fl(k: String) -> PackedFloat32Array:
	if not _keep.has(k): var o: Array = info.off[k]; _keep[k] = _all.slice(int(o[0]), int(o[0]) + int(o[1]) * 4).to_float32_array()
	return _keep[k]
static func il(k: String) -> PackedInt32Array:
	if not _keep.has(k): var o: Array = info.off[k]; _keep[k] = _all.slice(int(o[0]), int(o[0]) + int(o[1]) * 4).to_int32_array()
	return _keep[k]
static func v3(a: PackedFloat32Array) -> PackedVector3Array:
	var o := PackedVector3Array(); o.resize(a.size() / 3)
	for i in o.size(): o[i] = Vector3(a[i * 3], a[i * 3 + 1], a[i * 3 + 2])
	return o
static func tex(n: String) -> Texture2D:
	if not _tex.has(n): _tex[n] = load(DIR + n + ".webp") if ResourceLoader.exists(DIR + n + ".webp") else null
	return _tex[n]

func _shape(v: PackedVector3Array, k: String, x: float) -> void:
	if absf(x) < .004 or not info.shapes.has(k): return
	var j := 0 if x > 0.0 or int(info.shapes[k]) == 1 else 1; var i := il("s_%s_%di" % [k, j]); var d := fl("s_%s_%dd" % [k, j]); var a := absf(x)
	for q in i.size(): v[i[q]] += Vector3(d[q * 3], d[q * 3 + 1], d[q * 3 + 2]) * a

## the points of a garment (or of the skin itself) for this body
func _fit(n: String, v: PackedVector3Array) -> PackedVector3Array:
	var vi := il(n + "_vi"); var o := PackedVector3Array(); o.resize(vi.size())
	if not info.pieces[n].fit: for q in vi.size(): o[q] = v[vi[q]]
	else:
		var fi := il(n + "_fi"); var fw := fl(n + "_fw"); var fo := fl(n + "_fo"); var m := int(info.pieces[n].n); var p := PackedVector3Array(); p.resize(m)
		for q in m: var e := q * 3; p[q] = v[fi[e]] * fw[e] + v[fi[e + 1]] * fw[e + 1] + v[fi[e + 2]] * fw[e + 2] + Vector3(fo[e], fo[e + 1], fo[e + 2])
		for q in vi.size(): o[q] = p[vi[q]]
	return o

func setup(l: Dictionary) -> void:
	load_all(); look = l; V = v3(fl("V")).duplicate()
	for k in l.shapes: _shape(V, k, l.shapes[k])
	var low := INF; for i in range(0, 13380, 3): low = minf(low, V[i].y)
	J = PackedVector3Array(); J.resize(names.size())
	for i in V.size(): V[i].y -= low
	lift = -low
	for i in J.size():
		var c := int(info.bones[i].c); var s := Vector3.ZERO
		for q in 8: s += V[c + q] / 8.0
		J[i] = s
	J[0] = Vector3.ZERO
	if sk == null:
		sk = Skeleton3D.new(); add_child(sk); sk.name = "sk"
		for n in names: sk.add_bone(n)
	var skin := Skin.new()
	for i in J.size():
		var p := parents[i]; if p >= 0: sk.set_bone_parent(i, p)
		sk.set_bone_rest(i, Transform3D(Basis.IDENTITY, J[i] - (J[p] if p >= 0 else Vector3.ZERO))); skin.add_bind(i, Transform3D(Basis.IDENTITY, -J[i]))
	sk.reset_bone_poses(); tall = l.height; scale = Vector3.ONE * tall
	var wear := wearing(); var hide := {}
	for n in wear: if info.pieces[n].hide: for q in il(n + "_hide"): hide[q] = true
	for n in parts.keys(): if not n in wear and not n in ["skin", "head"]: parts[n].queue_free(); parts.erase(n)
	_mesh("skin", "body", skin, hide, 1); _mesh("head", "body", skin, hide, 2)
	for n in wear: _mesh(n, n, skin, {}, 0)
	paint(); _hat(); if anim == null: anim = PersonAnim.new(self)
	else: anim.reset()
var lift := 0.0

func wearing() -> Array:
	var w := ["eyes", "lashes", "brows", "teeth"]
	if look.hair != "none": w.append(look.hair)
	w.append(look.top); if look.top != "dungarees": w.append(look.bottom)
	w.append(look.boots); if look.gloves: w.append("gloves")
	if look.hat in ["fedora"]: w.append(look.hat)
	return w

func _mesh(n: String, src: String, skin: Skin, hide: Dictionary, half: int) -> void:
	if not parts.has(n): var m := MeshInstance3D.new(); m.name = n; sk.add_child(m); m.skeleton = NodePath(".."); parts[n] = m
	var A := []; A.resize(Mesh.ARRAY_MAX); var P := _fit(src, V); var N := v3(fl(src + "_n")); var vi := il(src + "_vi"); var ix := il(src + "_ix")
	if HAIRS.has(n):      # one normal for each point, whatever picture piece it belongs to: curls are round, not cut like glass
		var sm := {}
		for q in vi.size(): sm[vi[q]] = sm.get(vi[q], Vector3.ZERO) + N[q]
		for q in vi.size(): var e: Vector3 = sm[vi[q]]; if e.length() > .2: N[q] = e.normalized()
	if half > 0:
		var o := PackedInt32Array(); var line: float = V[int(info.bones[idx.neck_01].c)].y + .012
		for t in range(0, ix.size(), 3):
			var a := ix[t]; var b := ix[t + 1]; var c := ix[t + 2]; var up := P[a].y > line and P[b].y > line and P[c].y > line and absf(P[a].x) < .12
			if up != (half == 2): continue
			if hide.has(vi[a]) and hide.has(vi[b]) and hide.has(vi[c]): continue
			o.append(a); o.append(b); o.append(c)
		ix = o
	if ix.is_empty(): parts[n].mesh = null; return
	var hi := -9.0
	for q in range(0, P.size(), 3): hi = maxf(hi, P[q].y)
	parts[n].set_meta("top", hi)
	A[Mesh.ARRAY_VERTEX] = P; A[Mesh.ARRAY_NORMAL] = N; A[Mesh.ARRAY_TEX_UV] = HorseMesh._v2(fl(src + "_uv")); A[Mesh.ARRAY_TANGENT] = fl(src + "_t"); A[Mesh.ARRAY_BONES] = il(src + "_bi"); A[Mesh.ARRAY_WEIGHTS] = fl(src + "_bw"); A[Mesh.ARRAY_INDEX] = ix
	var r := PackedFloat32Array(); r.resize(P.size() * 3); for q in P.size(): r[q * 3] = P[q].x; r[q * 3 + 1] = P[q].y - lift; r[q * 3 + 2] = P[q].z
	A[Mesh.ARRAY_CUSTOM0] = r; var fl_ := Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT; var im := ImporterMesh.new(); var bs := []
	if half == 2 or n in ["lashes", "brows", "teeth"]:
		im.set_blend_shape_mode(Mesh.BLEND_SHAPE_MODE_RELATIVE)
		for k in MIXES:
			var w := V.duplicate(); _shape(w, k, 1.0); var q := _fit(src, w); for e in q.size(): q[e] -= P[e]
			var z := PackedVector3Array(); z.resize(q.size()); im.add_blend_shape(k); var ba := []; ba.resize(Mesh.ARRAY_MAX); ba[Mesh.ARRAY_VERTEX] = q; ba[Mesh.ARRAY_NORMAL] = z; bs.append(ba)
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, A, bs, {}, null, n, fl_)
	if ix.size() > 2500: im.generate_lods(60.0, 25.0, [])
	parts[n].mesh = im.get_mesh(); parts[n].skin = skin; parts[n].custom_aabb = AABB(Vector3(-1.2, -1, -1.2), Vector3(2.4, 3.2, 2.4))

func _mat(n: String, sh: String) -> ShaderMaterial:
	if not mats.has(n) or mats[n].shader.resource_path != sh: mats[n] = ShaderMaterial.new(); mats[n].shader = load(sh)
	if parts.has(n): parts[n].material_override = mats[n]
	return mats[n]

## a second, soft layer on hair and brows for the one that is looked at closely: hers
var close := false
func _soft(n: String) -> void:
	if not parts.has(n) or not mats.has(n): return
	var m: ShaderMaterial = mats[n]; if not close: m.next_pass = null; return
	var curls: bool = m.shader.resource_path.ends_with("curls.gdshader"); var q := ShaderMaterial.new(); q.shader = m.shader if curls else load("res://shaders/locks_soft.gdshader")
	for u in m.shader.get_shader_uniform_list(): var v: Variant = m.get_shader_parameter(u.name); if v != null: q.set_shader_parameter(u.name, v)
	if curls: q.set_shader_parameter("shell", 1.0)
	m.next_pass = q
func paint() -> void:
	var pat := Horse.tex("pattern.png")
	for n in ["skin", "head"]:
		var m := _mat(n, "res://shaders/skin.gdshader"); m.set_shader_parameter("tex", tex("skin_" + look.skin)); m.set_shader_parameter("pattern", pat); m.set_shader_parameter("tone", Color(1, 1, 1) * float(look.tone)); m.set_shader_parameter("makeup", tex("makeup")); m.set_shader_parameter("lid_col", Color(look.get("lid", "8a6a9a"))); for k in ["blush", "freckles", "lips", "lids"]: m.set_shader_parameter(k, look.get(k, 0.0))
		m.set_shader_parameter("lip_col", Color(look.lip))
	var hc := Color(look.hair_col)
	if parts.has(look.hair): var m := _mat(look.hair, "res://shaders/curls.gdshader" if look.hair == "afro" else "res://shaders/locks.gdshader"); m.set_shader_parameter("tex", tex("hair_" + look.hair)); m.set_shader_parameter("dye", hc); m.set_shader_parameter("ends", Color(look.ends) if look.ends != "" else hc); m.set_shader_parameter("ends_k", 1.0 if look.ends != "" else 0.0); m.set_shader_parameter("hat", 0.0 if look.hat == "none" else 1.0)
	var b := _mat("brows", "res://shaders/locks.gdshader"); b.set_shader_parameter("tex", tex("brows")); b.set_shader_parameter("dye", Color(look.brow) if look.brow != "" else hc.darkened(.35)); b.set_shader_parameter("hat", 0.0)
	var la := _mat("lashes", "res://shaders/locks.gdshader"); la.set_shader_parameter("tex", tex("lashes")); la.set_shader_parameter("dye", Color(.03, .02, .02)); la.set_shader_parameter("hat", 0.0)
	var e := StandardMaterial3D.new(); e.albedo_texture = tex("eye_" + look.eye); e.roughness = .08; e.metallic_specular = .5; e.albedo_color = Color(.92, .9, .9); parts["eyes"].material_override = e; parts["eyes"].cast_shadow = 0
	var t := StandardMaterial3D.new(); t.albedo_texture = tex("teeth"); t.roughness = .3; parts["teeth"].material_override = t; parts["teeth"].cast_shadow = 0
	for n in [look.hair, "brows", "lashes"]: _soft(n)
	_wear(look.top, look.top_col, look.top_col2, look.top_kind, 0.0)
	if parts.has(look.bottom): _wear(look.bottom, look.bottom_col, look.bottom_col, 0, 0.0)
	# breeches and jeans go inside tall boots
	for n in [look.bottom, "dungarees"]:
		if parts.has(n): mats[n].set_shader_parameter("cut", (_top_of("tallboots") - lift - .035) if look.boots == "tallboots" else -9.0)
	_wear(look.boots, look.boots_col, look.boots_col, 0, 1.0); if look.gloves: _wear("gloves", look.gloves_col, look.gloves_col, 0, .8)
	if parts.has("fedora"): _wear("fedora", look.hat_col, look.hat_col, 0, 0.0)

func _top_of(n: String) -> float: return parts[n].get_meta("top", 0.0)
func _wear(n: String, a: String, b: String, kind: int, leather: float) -> void:
	if not parts.has(n): return
	var q: Dictionary = info.pieces[n]; var m := _mat(n, "res://shaders/cloth.gdshader"); m.set_shader_parameter("tex", tex("wear_" + n)); m.set_shader_parameter("pattern", Horse.tex("pattern.png")); m.set_shader_parameter("dye", Color(a) if q.get("tex", true) else Color(a) * .65); m.set_shader_parameter("dye2", Color(b)); m.set_shader_parameter("dyed", float(q.get("dye", 0))); m.set_shader_parameter("kind", kind); m.set_shader_parameter("leather", leather if n != "trainers" else .3)
	m.set_shader_parameter("has_n", 1.0 if q.get("nm", false) else 0.0); if q.get("nm", false): m.set_shader_parameter("nrm", tex("wear_" + n + "_n"))

## hats are turned on a lathe to the size of this head
func _hat() -> void:
	if hat: hat.get_parent().queue_free(); hat = null
	if look.hat in ["none", "fedora"]: return
	var h: int = idx.head; var top := 0.0; var wide := 0.0; var fr := 1.0; var ba := -1.0; var brow := V[int(info.bones[h].c)].y + .064
	for i in 13380:
		if V[i].y < brow or V[i].y > brow + .16: continue
		top = maxf(top, V[i].y); wide = maxf(wide, absf(V[i].x)); fr = minf(fr, V[i].z); ba = maxf(ba, V[i].z)
	var c := Vector3(0, brow + .004, (fr + ba) * .5 + .004); var R := Vector3(wide + .014, top - brow + .020, (ba - fr) * .5 + .012); var ms := ArrayMesh.new(); var col := Color(look.hat_col); var at := BoneAttachment3D.new(); sk.add_child(at); at.bone_name = "head"; at.bone_idx = h; hat = MeshInstance3D.new(); at.add_child(hat); hat.position = -J[h]
	match look.hat:
		"helmet", "velvet":
			_dome(ms, c, R * Vector3(1.05, 1.06, 1.05), -.22, 0.0); _brim(ms, c + Vector3(0, .006, 0), R * 1.05, func(a: float) -> float: return .056 * pow(maxf(0.0, cos(a)), .8), .010, .006); _straps(ms, c, R)
			var m := _hm(col, .42 if look.hat == "helmet" else .95); ms.surface_set_material(0, m); ms.surface_set_material(1, m if look.hat == "velvet" else _hm(col.darkened(.45), .5)); ms.surface_set_material(2, _hm(Color(.05, .045, .045), .7))
			if look.hat == "helmet": _band(ms, c, R * 1.062); ms.surface_set_material(3, _hm(col.lightened(.55), .3, .5))
		"straw": _dome(ms, c + Vector3(0, .004, 0), R * Vector3(1.04, 1.02, 1.04), -.02, .5); _brim(ms, c + Vector3(0, .004, 0), R * 1.04, func(a: float) -> float: return .115 + .012 * cos(a * 2.0), .018, .014); _ring(ms, c, R * 1.055, .026); var s := _hm(Color("d9b978"), .85); s.normal_enabled = true; s.normal_texture = _weave(); s.uv1_scale = Vector3(26, 26, 26); s.uv1_triplanar = true; ms.surface_set_material(0, s); ms.surface_set_material(1, s); ms.surface_set_material(2, _hm(col, .7))
		"stetson": _dome(ms, c + Vector3(0, .004, 0), R * Vector3(1.03, 1.22, 1.04), -.02, 1.0); _brim(ms, c + Vector3(0, .004, 0), R * 1.04, func(_a: float) -> float: return .092, -.0, -.052); _ring(ms, c, R * 1.05, .018); var s := _hm(col, .92); ms.surface_set_material(0, s); ms.surface_set_material(1, s); ms.surface_set_material(2, _hm(col.darkened(.6), .5))
		"beanie": _dome(ms, c + Vector3(0, -.012, 0), R * Vector3(1.05, 1.16, 1.07), -.05, 0.0); _ring(ms, c + Vector3(0, -.014, 0), R * 1.10, .036); _bobble(ms, c + Vector3(0, R.y * 1.14, .01)); var s := _hm(col, 1.0); ms.surface_set_material(0, s); ms.surface_set_material(1, _hm(col.lightened(.25), 1.0)); ms.surface_set_material(2, _hm(col.lightened(.5), 1.0))
	hat.mesh = ms
	var lm: ShaderMaterial = mats.get(look.hair); if lm: var k := Vector3(0, lift, 0); lm.set_shader_parameter("hat_at", c - k + Vector3(0, -.005 if look.hat != "beanie" else -.02, 0)); lm.set_shader_parameter("hat_r", R * Vector3(1.02, 1.6, 1.0) if look.hat != "beanie" else R * Vector3(1.03, 1.6, 1.03))
static var _wv: Texture2D
static func _weave() -> Texture2D:
	if _wv == null:
		var im := Image.create(64, 64, false, Image.FORMAT_RGB8)
		for y in 64:
			for x in 64: im.set_pixel(x, y, Color(.5 + sin(x * TAU / 16.0) * (.28 if (y / 8) % 2 == 0 else -.28), .5 + cos(y * TAU / 8.0) * .28, .9))
		im.generate_mipmaps(); _wv = ImageTexture.create_from_image(im)
	return _wv
static func _hm(c: Color, ro: float, me := 0.0) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = ro; m.metallic = me; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.rim_enabled = ro > .8; m.rim = .35; return m
static func _grid(ms: ArrayMesh, n: int, m: int, f: Callable) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n + 1: for k in m + 1: st.set_uv(Vector2(k / float(m), i / float(n))); st.add_vertex(f.call(i / float(n), k / float(m)))
	for i in n: for k in m: var q := i * (m + 1) + k; for o in [0, 1, m + 1, 1, m + 2, m + 1]: st.add_index(q + o)
	st.generate_normals(); st.commit(ms)
## a: round the head, 0 in front
static func _dome(ms: ArrayMesh, c: Vector3, R: Vector3, low: float, dent: float) -> void:
	_grid(ms, 18, 36, func(u: float, w: float) -> Vector3:
		var a := w * TAU; var e := lerpf(PI * .5, low, u); var ce := cos(e); var se := sin(e); if dent > 0.0: var sq := .62 if dent > .8 else .8; ce = signf(ce) * pow(absf(ce), sq); se = signf(se) * pow(absf(se), sq)
		var p := Vector3(-sin(a) * ce * R.x, se * R.y, -cos(a) * ce * R.z); if dent > .8: p.y -= .030 * exp(-pow(p.x / .020, 2.0)) * smoothstep(R.y * .5, R.y, p.y); p.x *= lerpf(1.0, .80, smoothstep(.02, R.y, p.y) * smoothstep(.0, -.08, p.z))
		return c + p)
static func _brim(ms: ArrayMesh, c: Vector3, R: Vector3, wide: Callable, drop: float, side_up: float) -> void:
	_grid(ms, 6, 48, func(u: float, w: float) -> Vector3:
		var a := w * TAU; var d := Vector3(-sin(a), 0, -cos(a)); var o: float = wide.call(a) * u; var r := Vector3(d.x * R.x, 0, d.z * R.z); return c + r + d * o + Vector3(0, -drop * u * u - side_up * absf(d.x) * u * u, 0))
static func _ring(ms: ArrayMesh, c: Vector3, R: Vector3, h: float) -> void: _grid(ms, 3, 40, func(u: float, w: float) -> Vector3: var a := w * TAU; var b := 1.0 + .02 * sin(u * PI); return c + Vector3(-sin(a) * R.x * b, lerpf(h, -.004, u), -cos(a) * R.z * b))
static func _band(ms: ArrayMesh, c: Vector3, R: Vector3) -> void: _grid(ms, 24, 2, func(u: float, w: float) -> Vector3: var e := lerpf(.12, PI - .35, u); var x := (w - .5) * .034; return c + Vector3(x, sin(e) * R.y * 1.004, -cos(e) * R.z * 1.004))
static func _bobble(ms: ArrayMesh, c: Vector3) -> void: _grid(ms, 10, 14, func(u: float, w: float) -> Vector3: var a := w * TAU; var e := u * PI; var r := .032 * (1.0 + .08 * sin(a * 7.0) * sin(e * 9.0)); return c + Vector3(sin(a) * sin(e), cos(e), cos(a) * sin(e)) * r)
static func _straps(ms: ArrayMesh, c: Vector3, R: Vector3) -> void: _grid(ms, 24, 1, func(u: float, w: float) -> Vector3: var a := (u - .5) * 2.0; var x := R.x * .93 * clampf(a * 1.35, -1.0, 1.0); var y := -.155 * (1.0 - pow(absf(a), 2.4)); return c + Vector3(x, y, -.030 * (1.0 - absf(a)) - .012 + (w - .5) * .014))
