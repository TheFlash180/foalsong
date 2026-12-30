class_name Fx
extends Node3D
## Dust, turf, splashes, hearts, petals, fireflies and rain. One-shot bursts come from small pools.

static var it: Fx
var soft: Texture2D
var puff: Texture2D
var pools := {}
var rain: GPUParticles3D
var motes: GPUParticles3D
var rain_want := 0.0
var motes_want := 0.0
var density := 1.0

func _ready() -> void:
	it = self; soft = _tex(0); puff = _tex(1)
	_pool("dust", 8, func(): return _burst(14, 1.1, puff, Color(1, 1, 1, .34), Vector2(.4, 1.3), Vector2(.8, 2.4), 65.0, Vector3(0, .5, 0), 2.2, false))
	_pool("puff", 14, func(): return _burst(7, .8, puff, Color(1, 1, 1, .26), Vector2(.22, .75), Vector2(.4, 1.5), 60.0, Vector3(0, .5, 0), 2.4, false))
	_pool("turf", 8, func(): return _burst(6, .7, soft, Color(.7, .62, .4, 1.0), Vector2(.03, .09), Vector2(1.6, 4.0), 40.0, Vector3(0, -10, 0), .3, false))
	_pool("splash", 12, func(): return _burst(26, .8, soft, Color(.85, .93, .97, .6), Vector2(.05, .2), Vector2(1.6, 5.0), 40.0, Vector3(0, -12, 0), .3, false))
	_pool("shine", 6, func(): return _burst(26, 1.1, soft, Color(1.0, .8, .42, 1.0), Vector2(.05, .15), Vector2(1.0, 3.6), 180.0, Vector3(0, 1.6, 0), 2.0, true))
	_pool("heart", 4, func(): return _burst(6, 1.6, _heart(), Color(1.0, .48, .60, .95), Vector2(.10, .18), Vector2(.4, 1.0), 40.0, Vector3(0, .9, 0), 1.0, false, true))
	_pool("confetti", 4, func(): return _burst(150, 4.2, null, Color.WHITE, Vector2(.05, .10), Vector2(4.0, 10.0), 50.0, Vector3(0, -3.2, 0), 1.6, false, true))
	_pool("foam", 4, func(): return _burst(14, 1.0, soft, Color(.97, .98, 1.0, .9), Vector2(.03, .09), Vector2(.3, 1.1), 90.0, Vector3(0, -1.2, 0), 1.2, false))
	rain = _fall(2600, .9, Vector3(26, 1, 26), 15.0, Color(.72, .80, .88, .30), Vector2(.018, .85), Vector3(1.5, -24, .8), 0.0)
	motes = _fall(220, 9.0, Vector3(20, 4, 20), 2.5, Color(1.0, .95, .78, .55), Vector2(.035, .035), Vector3(.6, .06, .4), .9)
	glows = _fall(150, 7.0, Vector3(24, 1.6, 24), 1.0, Color(.9, 1.0, .45, 1.0), Vector2(.07, .07), Vector3(.25, .1, .2), 1.6); (glows.draw_pass_1 as QuadMesh).material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; (glows.draw_pass_1 as QuadMesh).material.albedo_color = Color(2.4, 2.4, 2.4)
	petals = _fall(160, 7.0, Vector3(18, 1, 18), 7.0, Color(.72, .52, .95, .95), Vector2(.05, .05), Vector3(.7, -1.1, .4), 1.6)
	for i in 10: var q := MeshInstance3D.new(); q.mesh = _ring(); q.visible = false; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(q); rings.append(q)
var glows: GPUParticles3D
var petals: GPUParticles3D
var glows_want := 0.0
var petals_want := 0.0
var rings := []
## a circle that widens on the water
func _ring() -> Mesh:
	var q := PlaneMesh.new(); q.size = Vector2(2, 2); var n := 64; var im := Image.create(n, n, true, Image.FORMAT_RGBA8); for y in n: for x in n: var d := Vector2(x - 31.5, y - 31.5).length() / 32.0; im.set_pixel(x, y, Color(1, 1, 1, smoothstep(.7, .86, d) * smoothstep(1.0, .88, d) + .5 * smoothstep(.3, .45, d) * smoothstep(.6, .48, d)))
	im.generate_mipmaps(); var m := StandardMaterial3D.new(); m.albedo_texture = ImageTexture.create_from_image(im); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(.9, .97, 1.0, .5); q.material = m; return q
static func ripple(at: Vector3, size: float) -> void:
	if it == null: return
	var q: MeshInstance3D = it.rings.pop_front(); it.rings.append(q); if q.has_meta("tw") and q.get_meta("tw").is_valid(): q.get_meta("tw").kill()
	q.visible = true; q.position = at; q.scale = Vector3.ONE * .15; q.transparency = .2; var tw := q.create_tween().set_parallel(); q.set_meta("tw", tw); tw.tween_property(q, "scale", Vector3.ONE * size, 1.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD); tw.tween_property(q, "transparency", 1.0, 1.3); tw.chain().tween_callback(q.hide)
func _heart() -> Texture2D:
	var n := 64; var im := Image.create(n, n, true, Image.FORMAT_RGBA8); for y in n: for x in n: var p := Vector2((x - 31.5) / 26.0, (28.0 - y) / 26.0 + .1); var v := pow(p.x * p.x + p.y * p.y - .55, 3.0) - p.x * p.x * p.y * p.y * p.y; im.set_pixel(x, y, Color(1, 1, 1, smoothstep(.03, -.02, v)))
	im.generate_mipmaps(); return ImageTexture.create_from_image(im)

func _tex(kind: int) -> Texture2D:
	var n := 96; var im := Image.create(n, n, true, Image.FORMAT_RGBA8); var fn := FastNoiseLite.new(); fn.frequency = .045; fn.fractal_octaves = 4; fn.seed = 5
	for y in n: for x in n:
		var d := Vector2(x - n * .5 + .5, y - n * .5 + .5).length() / (n * .5); var a := clampf(1.0 - d, 0, 1)
		a = pow(a, 2.2) if kind == 0 else clampf(smoothstep(0.0, .75, a) * (.35 + fn.get_noise_2d(x, y) * 1.5 + .3), 0, 1)
		im.set_pixel(x, y, Color(1, 1, 1, a))
	im.generate_mipmaps(); return ImageTexture.create_from_image(im)

func _mat(t: Texture2D, bright: bool, stretch: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_texture = t; m.vertex_color_use_as_albedo = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA; m.distance_fade_min_distance = .4; m.distance_fade_max_distance = 2.2      # nothing swells up right before the eye
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES if not stretch else BaseMaterial3D.BILLBOARD_FIXED_Y; m.billboard_keep_scale = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if bright: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(3.0, 3.0, 3.0)
	else: m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX; m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED; m.proximity_fade_enabled = not stretch; m.proximity_fade_distance = .8
	m.disable_receive_shadows = true
	return m

func _burst(n: int, life: float, t: Texture2D, c: Color, size: Vector2, sp: Vector2, spread: float, g: Vector3, damp: float, bright: bool, plain := false) -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.amount = n; p.lifetime = life; p.one_shot = true; p.explosiveness = .92; p.emitting = false; p.randomness = .5; p.fixed_fps = 0; p.local_coords = false; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var m := ParticleProcessMaterial.new(); m.direction = Vector3.UP; m.spread = spread; m.initial_velocity_min = sp.x; m.initial_velocity_max = sp.y; m.gravity = g; m.damping_min = damp * .6; m.damping_max = damp * 1.4
	m.scale_min = size.x; m.scale_max = size.y; m.angle_min = 0; m.angle_max = 360; m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; m.emission_sphere_radius = size.y * .3; m.color = c
	var cv := Curve.new(); cv.add_point(Vector2(0, .35 if not bright else 1.0)); cv.add_point(Vector2(1, 1.0 if not bright else .1)); var ct := CurveTexture.new(); ct.curve = cv; m.scale_curve = ct
	var gr := Gradient.new(); gr.set_color(0, Color(1, 1, 1, 1)); gr.set_color(1, Color(1, 1, 1, 0)); gr.add_point(.12, Color(1, 1, 1, 1)); var gt := GradientTexture1D.new(); gt.gradient = gr; m.color_ramp = gt
	if t == null: var cg := Gradient.new(); cg.offsets = PackedFloat32Array([0, .2, .4, .6, .8]); cg.colors = PackedColorArray([Color(1, .42, .56), Color(1, .84, .36), Color(.36, .78, .78), Color(.98, .96, .9), Color(.62, .44, .84)]); cg.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT; var ci := GradientTexture1D.new(); ci.gradient = cg; m.color_initial_ramp = ci; m.turbulence_enabled = true; m.turbulence_noise_strength = 1.2
	p.process_material = m; var q := QuadMesh.new(); q.material = _mat(t, bright, false)
	if plain: q.material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	p.draw_pass_1 = q; p.visibility_aabb = AABB(Vector3.ONE * -40, Vector3.ONE * 80); return p

func _fall(n: int, life: float, box: Vector3, above: float, c: Color, size: Vector2, v: Vector3, turb: float) -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.amount = n; p.lifetime = life; p.emitting = false; p.local_coords = false; p.fixed_fps = 0; p.preprocess = 0.0; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = box; m.direction = v.normalized(); m.spread = 2.0 if turb == 0.0 else 12.0; m.initial_velocity_min = v.length() * .85; m.initial_velocity_max = v.length() * 1.1; m.gravity = Vector3.ZERO; m.color = c
	m.scale_min = .7; m.scale_max = 1.3
	if turb > 0.0: m.turbulence_enabled = true; m.turbulence_noise_strength = turb; m.turbulence_noise_scale = 3.0; m.turbulence_influence_min = .04; m.turbulence_influence_max = .12
	var q := QuadMesh.new(); q.size = size; q.material = _mat(soft, false, size.y > size.x * 3.0); q.material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; q.material.proximity_fade_enabled = false; p.process_material = m; p.draw_pass_1 = q
	p.set_meta("above", above); p.visibility_aabb = AABB(Vector3(-40, -40, -40), Vector3(80, 80, 80)); add_child(p); return p

func _pool(n: String, cnt: int, f: Callable) -> void:
	var l := []
	for i in cnt: var p: GPUParticles3D = f.call(); add_child(p); l.append(p)
	for p in l: var c: Color = p.process_material.color; p.set_meta("own", c); p.set_meta("alpha", c.a)
	pools[n] = [l, 0]

static func burst(n: String, at: Vector3, dir := Vector3.UP, size := 1.0, tint := Color.WHITE) -> void:
	if it == null: return
	var q: Array = it.pools[n]; var p: GPUParticles3D = q[0][q[1]]; q[1] = (q[1] + 1) % q[0].size()
	p.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, dir.normalized())) if dir.normalized().dot(Vector3.UP) > -.999 else Basis(Vector3.RIGHT, PI), at); p.scale = Vector3.ONE * size
	(p.process_material as ParticleProcessMaterial).color = Color(tint, p.get_meta("alpha")) if n in ["dust", "puff", "turf"] else p.get_meta("own")
	p.restart(); p.emitting = true
var now_ := {}
func _process(dt: float) -> void:
	var c := get_viewport().get_camera_3d()
	if c == null: return
	var o := c.global_position; var f := -c.global_basis.z
	for k in [["rain", rain, rain_want], ["motes", motes, motes_want], ["glows", glows, glows_want], ["petals", petals, petals_want]]:
		var v: float = move_toward(now_.get(k[0], 0.0), k[2] * density, dt * .3); now_[k[0]] = v
		var p: GPUParticles3D = k[1]; p.emitting = v > .02; p.amount_ratio = clampf(v, .01, 1.0); p.global_position = o + Vector3(f.x * 9, p.get_meta("above"), f.z * 9)
