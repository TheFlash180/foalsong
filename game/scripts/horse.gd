class_name Horse
extends Node3D
## One horse as you see it: body, coat, hair, eyes, tack, and how it moves. Where it goes is decided elsewhere (mount.gd, rivals, herd).

const SH := preload("res://shaders/coat.gdshader")
const HAIR := preload("res://shaders/hair.gdshader")
const EYE := preload("res://shaders/eye.gdshader")
static var _tex := {}
var look := {}
var made := {}
var J: PackedVector3Array
var H := 1.6                       # height of the withers
var sk: Skeleton3D
var parts := {}                    # name: MeshInstance3D
var coat := ShaderMaterial.new()
var mane := ShaderMaterial.new()
var tailm := ShaderMaterial.new()
var knots := ShaderMaterial.new()
var eye := ShaderMaterial.new()
var anim: HorseAnim
var horn: MeshInstance3D
var tack: Tack
var rider: Person

static func tex(n: String) -> Texture2D:
	if not _tex.has(n): _tex[n] = load("res://assets/horse/" + n)
	return _tex[n]

static func fresh() -> Dictionary: return {"breed": "larkmead", "coat": "bay", "patch": 0, "patch_k": .5, "face": "Star", "socks": ["none", "none", "none", "none"], "mane": 0, "mane_len": .85, "tail_len": 1.0, "eye": "brown", "seed": 1, "age": 1.0, "build": 0.0, "height": 1.0, "dye": "", "horn": false, "cross": ""}

## a horse nobody planned
static func random(r: RandomNumberGenerator, breed := "") -> Dictionary:
	var l := fresh(); var b: String = breed
	if b == "": var ks := Coats.BREEDS.keys(); ks.erase("unicorn"); b = ks[r.randi() % ks.size()]
	var B: Dictionary = Coats.BREEDS[b]; l.breed = b; l.coat = B.coats[r.randi() % B.coats.size()]; l.seed = r.randi() % 1000; l.patch = B.get("patch", 0) if r.randf() < .85 else 0
	if l.patch == 0 and r.randf() < .10 and b in ["thistle", "stock", "cob"]: l.patch = 1
	if l.patch == 3 and r.randf() < .35: l.patch = 4
	l.patch_k = r.randf_range(.3, .7); var fs := Coats.FACES.keys(); l.face = fs[r.randi() % (fs.size() - 1)]; var sk_ := Coats.SOCKS.keys(); for i in 4: l.socks[i] = sk_[r.randi() % 5] if r.randf() < .45 else "none"
	l.build = r.randf_range(-.6, .6); l.height = r.randf_range(.97, 1.03); l.horn = b == "unicorn"; return l

func setup(l: Dictionary) -> void:
	look = l; HorseMesh.lock.lock(); HorseMesh.load_all(); HorseMesh.lock.unlock(); var b: Dictionary = Coats.kind(l); var age: float = l.age; var mix := {}
	var grown: Dictionary = b.mix.duplicate(); var bd: float = l.build; if bd > 0.0: grown["draft"] = grown.get("draft", 0.0) + bd * .18
	elif bd < 0.0: grown["race"] = grown.get("race", 0.0) - bd * .22
	grown = HorseMesh.shares(grown); var a := smoothstep(0.0, 1.0, age)
	for t in grown: mix[t] = grown[t] * a
	mix["foal"] = mix.get("foal", 0.0) + 1.0 - a
	made = HorseMesh.build(mix); J = made.joints
	if sk == null: sk = Skeleton3D.new(); add_child(sk); for n in HorseMesh.names: sk.add_bone(n)
	var I := HorseMesh.idx; var skin := Skin.new()
	for i in J.size():
		var p := HorseMesh.parents[i]; if p >= 0: sk.set_bone_parent(i, p)
		sk.set_bone_rest(i, Transform3D(Basis.IDENTITY, J[i] - (J[p] if p >= 0 else Vector3.ZERO))); skin.add_bind(i, Transform3D(Basis.IDENTITY, -J[i]))
	sk.reset_bone_poses(); var s: float = b.size * lerpf(1.0, l.height, a); scale = Vector3.ONE * s; H = J[I.scapL].y * 1.11 * s
	coat.shader = SH; mane.shader = HAIR; tailm.shader = HAIR; knots.shader = HAIR; eye.shader = EYE
	for p in made.parts:
		if not parts.has(p):
			var mi := MeshInstance3D.new(); mi.name = p; sk.add_child(mi); mi.skeleton = NodePath(".."); parts[p] = mi
			mi.material_override = {"body": coat, "eye": eye, "tail": tailm, "plaits": knots, "feather": mane}.get(p, mane); if p in ["eye", "plaits"]: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parts[p].mesh = made.parts[p]; parts[p].skin = skin; parts[p].custom_aabb = AABB(Vector3(-1.4, -.6, -2.6), Vector3(2.8, 4.2, 5.2))
	paint(); _horn()
	if anim == null: anim = HorseAnim.new(self)
	else: anim.reset()
	if tack == null: tack = Tack.new(self)
	tack.wear(l.get("tack", Tack.bare()))

func paint() -> void:
	var c := Coats.rough(look.coat); var x: Dictionary = c[6]; var young := 1.0 - smoothstep(0.0, .8, look.age); var cs: Array = range(6).map(func(i): return Color(c[i]))
	if young > 0.0 and not look.coat in ["white", "unicorn", "cremello"]:      # foals are born paler and duller, greys are born dark
		if look.coat in ["grey", "steel", "fleabitten"]: cs[0] = cs[0].lerp(Color("3a2a22"), young); cs[1] = cs[1].lerp(Color("6e5644"), young); cs[2] = cs[2].lerp(Color("251a15"), young)
		for i in 3: cs[i] = cs[i].lerp(Color("a5794f"), young * .22)
		cs[3] = cs[3].lerp(cs[1], young * .6)
	var set_ := func(k: String, v: Variant): coat.set_shader_parameter(k, v)
	for q in [["skin_m", "skin_m.png"], ["skin_n", "skin_n.png"], ["pattern", "pattern.png"]]: set_.call(q[0], tex(q[1]))
	for q in [["body", 0], ["light", 1], ["dark", 2], ["points", 3]]: set_.call(q[0], cs[q[1]])
	set_.call("fur_tip", cs[1].lerp(Color(1, .95, .9), .35)); for k in [["point_k", 1.0], ["point_up", .62], ["dapple", 0.0], ["roan", 0.0], ["fleck", 0.0], ["stripe", 0.0], ["mealy", .3], ["metal", 0.0], ["glitter", 0.0]]: set_.call(k[0], x.get(k[0], k[1]))
	set_.call("dapple", x.get("dapple", 0.0) * (1.0 - young)); set_.call("young", young); set_.call("patch_kind", int(look.patch)); set_.call("patch_k", look.patch_k); var sd := float(look.seed); set_.call("seed", Vector3(fmod(sd * .37, 3.0), fmod(sd * .61, 3.0), fmod(sd * .83, 3.0)))
	var so: Array = look.socks.map(func(k): return Coats.SOCKS[k]); if int(look.patch) == 1: so = so.map(func(v): return maxf(v, .5))
	set_.call("socks", Vector4(so[0], so[1], so[2], so[3])); var f: Array = Coats.FACES[look.face]; set_.call("face", Vector4(f[0], f[1], f[2], f[3]))
	var dye: String = look.dye; var h0 := Color(c[4]); var h1 := Color(c[5])
	if look.coat in ["grey", "steel", "fleabitten"]: h0 = h0.lerp(Color("1d1512"), young); h1 = h1.lerp(Color("3b2a22"), young)      # the mane is dark too, until it greys
	for m: ShaderMaterial in [mane, tailm, knots]:
		m.set_shader_parameter("hair", tex("hair.png")); m.set_shader_parameter("root", h0 if dye == "" else Color(dye).darkened(.3)); m.set_shader_parameter("tip", h1 if dye == "" else Color(dye)); m.set_shader_parameter("streak", h1.lightened(.12) if dye == "" else Color(dye).lightened(.3)); m.set_shader_parameter("glitter", x.get("glitter", 0.0))
	knots.set_shader_parameter("solid", 1.0); knots.set_shader_parameter("swing", 0.0)
	eye.set_shader_parameter("tex", tex("eye.png")); eye.set_shader_parameter("iris", Color(Coats.EYES[look.eye])); eye.set_shader_parameter("lid", cs[3].darkened(.2))
	hair_style()

func hair_style() -> void:
	var foal: bool = look.age < .45; var s: int = look.mane; var on := {"mane": not foal and s <= 2, "crop": foal or s == 3, "plaits": not foal and s == 4, "forelock": not foal and s != 3, "feather": not foal and Coats.BREEDS[look.breed].feather > .1}
	for k in on: parts[k].visible = on[k]
	mane.set_shader_parameter("len", {0: .85, 1: 1.0, 2: .45}.get(s, .85) * lerpf(.6, 1.0, look.mane_len)); tailm.set_shader_parameter("len", look.tail_len * lerpf(.45, 1.0, smoothstep(0.0, .8, look.age)))

func _horn() -> void:
	if horn: horn.queue_free(); horn = null
	if not look.horn: return
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var L := .42 * lerpf(.18, 1.0, look.age); var n := 40; var m := 16
	for i in n + 1:
		var t := i / float(n); var r := .021 * lerpf(.7, 1.0, look.age) * (1.0 - t * .93)
		for k in m + 1: var an := TAU * k / m; var gr := 1.0 - .20 * pow(.5 + .5 * cos(an * 1.0 - t * 34.0), 3.0); st.set_uv(Vector2(k / float(m), t)); st.add_vertex(Vector3(cos(an) * r * gr, t * L, sin(an) * r * gr))
	for i in n: for k in m: var q := i * (m + 1) + k; for o in [0, 1, m + 1, 1, m + 2, m + 1]: st.add_index(q + o)
	st.generate_normals(); horn = MeshInstance3D.new(); horn.mesh = st.commit(); var mt := StandardMaterial3D.new(); mt.albedo_color = Color("f6ead8"); mt.roughness = .22; mt.metallic = .25; mt.rim_enabled = true; mt.rim = .6; mt.clearcoat_enabled = true; mt.emission_enabled = true; mt.emission = Color("ffdca8"); mt.emission_energy_multiplier = .22; horn.material_override = mt
	var at := BoneAttachment3D.new(); at.bone_name = "head"; sk.add_child(at); at.add_child(horn); at.bone_idx = HorseMesh.idx.head
	# on the forehead, a hand under the poll
	var hd: Vector3 = J[HorseMesh.idx.head]; var best := Vector3.ZERO; var V: PackedVector3Array = made.parts.body.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]; var k2 := H / scale.x / 1.6; var goal := hd + Vector3(0, -.055, -.17) * k2
	for v in V: if absf(v.x) < .02 and v.distance_to(goal) < best.distance_to(goal): best = v
	horn.position = best - hd + Vector3(0, -.004, .01); horn.basis = Basis(Vector3.RIGHT, deg_to_rad(-52.0))

## height of the back above the ground in the standing pose, at z in the horse's own measure
func back_y(z: float) -> float:
	var b: PackedVector2Array = made.back
	for i in b.size() - 1: if z <= b[i + 1].x: return lerpf(b[i].y, b[i + 1].y, clampf(inverse_lerp(b[i].x, b[i + 1].x, z), 0, 1))
	return b[-1].y

## somebody sits on it, or gets off
func mount(p: Person) -> void:
	rider = p
	if p == null: tack.foot = [null, null]; tack.hands = []; return
	if p.get_parent() != self:
		if p.get_parent(): p.get_parent().remove_child(p)
		add_child(p)
	p.transform = Transform3D(Basis.from_scale(Vector3.ONE * p.tall / scale.x), Vector3.ZERO); p.anim.seated = 1.0

## moves horse, rider and tack together. `ride` = {fold, rise, hands (Vector2: forwards, apart)}
func update(dt: float, acc := Vector2.ZERO) -> void:
	anim.update(dt)
	if rider:
		var a := rider.anim; var inv := rider.transform.affine_inverse(); var bt: Basis = anim.gb[HorseMesh.idx.body]; var w := tack.seat(); a.seat = inv * w; a.tip = -anim.body_p; a.roll = anim.body_r
		for i in 2: tack.foot[i] = tack.iron_at(i) if tack.on.saddle != "none" else anim.at("body", tack.hang[i])
		a.stir_l = inv * (tack.foot[0] + bt * Vector3(0, .018, 0)); a.stir_r = inv * (tack.foot[1] + bt * Vector3(0, .018, 0))
		var nb := anim.at("neck1", Vector3(0, back_y(J[HorseMesh.idx.neck1].z) + .10, J[HorseMesh.idx.neck1].z)); var q := (inv * w).lerp(inv * nb, .52 + a.fold * .30) + Vector3(0, .13 - a.fold * .06, 0); a.rein_l = q + Vector3(-.075, 0, 0); a.rein_r = q + Vector3(.075, 0, 0); a.fine = anim.fine; a.update(dt)
		tack.hands = [rider.transform * (a.at("hand_l").origin + (a.at("middle_01_l").origin - a.at("hand_l").origin) * .8), rider.transform * (a.at("hand_r").origin + (a.at("middle_01_r").origin - a.at("hand_r").origin) * .8)]
		if a.cheer > 0.0 or a.pat > 0.0: tack.hands[1] = tack.hands[1].lerp(tack.hands[0] + rider.transform.basis.x * .02, clampf(maxf(a.cheer, a.pat) * 2.0, 0, 1))      # one hand is busy: the other takes both reins
	tack.update(dt, acc)
