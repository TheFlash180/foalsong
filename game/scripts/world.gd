class_name World
extends Node3D
## Larkmead and the country about it: ground, sky, light, water and everything that grows.
const DIR := "res://assets/world/"
var n := 1025
var step := 1.5
var half := 768.0
var water_y := 4.0
var land := {}
var heights: PackedFloat32Array
var cover: PackedByteArray
var height_tex: ImageTexture
var cover_tex: ImageTexture
var env: Environment
var sun: DirectionalLight3D
var sky_mat: ShaderMaterial
var mats: Array[ShaderMaterial] = []
var clock := 0.0
var solids := Solids.new()
var flora: Flora
var water: MeshInstance3D
var water_mat: ShaderMaterial
var eye: Node3D
var low := 0.0
var high := 0.0
signal progress(k: float)

var places: Places
func build(bare := false) -> void:
	var k := 0.0; if not bare: flora = Flora.new(self); add_child(flora)
	places = Places.new(self); add_child(places)
	for f: Callable in [_load_maps, _make_sky, _make_terrain, _make_water, places.build] + ([] if bare else [flora.grass_all, flora.trees_all, flora.small_all]): await f.call(); Game.mark("built: %s" % f.get_method()); k += 1.0 / 8.0; progress.emit(k); await get_tree().process_frame

func _load_maps() -> void:
	land = JSON.parse_string(FileAccess.get_file_as_string(DIR + "land.json")); n = int(land.size); step = land.step; half = (n - 1) * step * .5; water_y = land.water; low = land.low; high = land.high
	var raw := FileAccess.get_file_as_bytes(DIR + "height.bin"); heights = raw.to_float32_array(); height_tex = ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_RF, raw))
	cover = FileAccess.get_file_as_bytes(DIR + "cover.bin"); var c := Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, cover); c.generate_mipmaps(); cover_tex = ImageTexture.create_from_image(c)

func height(x: float, z: float) -> float:
	var u := clampf((x + half) / step, 0.0, n - 1.001); var v := clampf((z + half) / step, 0.0, n - 1.001); var i := int(u); var j := int(v); var fu := u - i; var fv := v - j; var o := j * n + i
	return lerpf(lerpf(heights[o], heights[o + 1], fu), lerpf(heights[o + n], heights[o + n + 1], fu), fv)
var decks := []                  # bridges: [middle, direction, half its length, half its width, height at one end, at the other, arch]
## what one stands on
func level(x: float, z: float) -> float:
	var y := height(x, z)
	for d in decks: var v: Vector2 = Vector2(x, z) - d[0]; var u: float = v.dot(d[1]); if absf(u) < d[2] and absf(v.cross(d[1])) < d[3]: var k: float = u / d[2] * .5 + .5; y = maxf(y, lerpf(d[4], d[5], k) + sin(k * PI) * d[6])
	return y
func flora_bar(p: Vector3, wide: float, deep: float) -> void: if flora: flora.places.append([p.x, p.z, wide * .5 + 2.5, deep * .5 + 2.5])
func normal(x: float, z: float, e := 1.5) -> Vector3: return Vector3(height(x - e, z) - height(x + e, z), 2.0 * e, height(x, z - e) - height(x, z + e)).normalized()
## r trodden earth, g sand, b wood, a kept short
func ground(x: float, z: float) -> Color: var o := (clampi(int((z + half) / step + .5), 0, n - 1) * n + clampi(int((x + half) / step + .5), 0, n - 1)) * 4; return Color8(cover[o], cover[o + 1], cover[o + 2], cover[o + 3])
## how deep the water is here; below zero when dry
func depth(x: float, z: float) -> float: return water_y - height(x, z)

func ground_mat(path: String) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = load(path); m.set_shader_parameter("height_map", height_tex); m.set_shader_parameter("cover_map", cover_tex); mats.append(m); return m

func _make_terrain() -> void:
	var m := ground_mat("res://shaders/terrain.gdshader"); m.set_shader_parameter("tex_a", load("res://assets/tex/ground_a.webp")); m.set_shader_parameter("tex_n", load("res://assets/tex/ground_n.webp"))
	# rings of ever larger squares about the eye, each in twelve pieces; the shader puts the corners in their place
	eye = Node3D.new(); eye.name = "Eye"; eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(eye); _make_spans(); ground_detail(96)
var fine := 0
var nets := {}
var rings := []
var ring_at := [Vector2.INF, Vector2.INF, Vector2.INF, Vector2.INF]
func ground_detail(k: int) -> void:
	if k == fine: return
	fine = k; for c in eye.get_children(): eye.remove_child(c); c.free()
	var cuts := [-k, 2 - k / 2, 0, k / 2 - 2, k]; if not nets.has(k): nets[k] = _net(cuts)
	rings = [[], [], [], []]; ring_at.fill(Vector2.INF); mats[0].set_shader_parameter("net", float(k))
	for level in 6:
		var cell := pow(2.0, level); if level == 5 and k > 150: break
		for pz in 4: for px in 4:
			if level > 0 and px in [1, 2] and pz in [1, 2]: continue
			var x0: int = cuts[px]; var z0: int = cuts[pz]; var w: int = cuts[px + 1] - x0 + 1; var h: int = cuts[pz + 1] - z0 + 1; var mi := MeshInstance3D.new(); mi.mesh = nets[k][pz * 4 + px]; mi.material_override = mats[0]; mi.set_instance_shader_parameter("cell", cell)
			mi.custom_aabb = AABB(Vector3(x0 - 3, 0, z0 - 3) * cell + Vector3.UP * low, Vector3((w + 5) * cell, high - low, (h + 5) * cell)); mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if level > 3 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON; eye.add_child(mi); if level < 4: rings[level].append([mi, mi.custom_aabb])
func _net(cuts: Array) -> Array:
	var out := []; var known := {}
	for pz in 4: for px in 4:
		var x0: int = cuts[px]; var z0: int = cuts[pz]; var w: int = cuts[px + 1] - x0 + 1; var h: int = cuts[pz + 1] - z0 + 1; var key := Vector2i(w, h); var vs := PackedVector3Array(); vs.resize(w * h); var i := 0
		for z in h: for x in w: vs[i] = Vector3(x + x0, 0, z + z0); i += 1
		if not known.has(key):
			var ids := PackedInt32Array(); ids.resize((w - 1) * (h - 1) * 6); var o := 0
			for z in h - 1: for x in w - 1:
				i = z * w + x; ids[o] = i; ids[o + 1] = i + 1
				if (x + z) % 2 == 0: ids[o + 2] = i + w + 1; ids[o + 3] = i; ids[o + 4] = i + w + 1; ids[o + 5] = i + w
				else: ids[o + 2] = i + w; ids[o + 3] = i + 1; ids[o + 4] = i + w + 1; ids[o + 5] = i + w
				o += 6
			known[key] = ids
		var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = vs; arr[Mesh.ARRAY_INDEX] = known[key]; var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); out.append(mesh)
	return out
var lows: PackedFloat32Array = []
var highs: PackedFloat32Array = []
func _make_spans() -> void:
	lows.resize(4096); highs.resize(4096)
	for cz in 64: for cx in 64:
		var a := 1e9; var b := -1e9
		for j in 5:
			var i := (cz * 16 + j * 4) * n + cx * 16
			for k in 5: a = minf(a, heights[i]); b = maxf(b, heights[i]); i += 4
		lows[cz * 64 + cx] = a - 4.0; highs[cz * 64 + cx] = b + 4.0
func span(x0: float, x1: float, z0: float, z1: float) -> Vector2:
	if x0 < -half or z0 < -half or x1 > half - 1.0 or z1 > half - 1.0: return Vector2(low, high)
	var o := Vector2(1e9, -1e9)
	for cz in range(int((z0 + half) / 24.0), int((z1 + half) / 24.0) + 1): for cx in range(int((x0 + half) / 24.0), int((x1 + half) / 24.0) + 1): var i := mini(cz, 63) * 64 + mini(cx, 63); o = Vector2(minf(o.x, lows[i]), maxf(o.y, highs[i]))
	return o
func _fit(at: Vector3) -> void:
	for l in rings.size():
		var far := 4.0 * pow(2.0, l); if absf(at.x - ring_at[l].x) < far and absf(at.z - ring_at[l].y) < far: continue
		ring_at[l] = Vector2(at.x, at.z)
		for q in rings[l]: var b: AABB = q[1]; var s := span(at.x + b.position.x - far, at.x + b.end.x + far, at.z + b.position.z - far, at.z + b.end.z + far); b.position.y = s.x; b.size.y = s.y - s.x; q[0].custom_aabb = b

func _make_sky() -> void:
	env = Environment.new(); var sky := Sky.new(); sky_mat = ShaderMaterial.new(); sky_mat.shader = load("res://shaders/sky.gdshader"); var nt := NoiseTexture2D.new(); nt.width = 512; nt.height = 512; nt.seamless = true; nt.generate_mipmaps = true
	var fn := FastNoiseLite.new(); fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; fn.frequency = .012; fn.fractal_octaves = 6; fn.fractal_gain = .55; nt.noise = fn; nt.normalize = true; sky_mat.set_shader_parameter("noise_tex", nt)
	sky.sky_material = sky_mat; sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL; sky.radiance_size = Sky.RADIANCE_SIZE_128; env.background_mode = Environment.BG_SKY; env.sky = sky; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.ssao_enabled = true; env.ssao_radius = 1.4; env.ssao_intensity = 1.6; env.glow_enabled = true; env.glow_intensity = .5; env.glow_bloom = .03; env.glow_hdr_threshold = 1.15; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_EXPONENTIAL; env.fog_aerial_perspective = .3; env.fog_sky_affect = 0.0; env.volumetric_fog_length = 160.0; env.volumetric_fog_anisotropy = .5; env.volumetric_fog_ambient_inject = .4; env.volumetric_fog_sky_affect = 0.0; env.adjustment_enabled = true; env.adjustment_contrast = 1.08
	var we := WorldEnvironment.new(); we.environment = env; add_child(we); sun = DirectionalLight3D.new(); sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS; sun.directional_shadow_max_distance = 260.0; sun.directional_shadow_split_1 = .045; sun.directional_shadow_split_2 = .14; sun.directional_shadow_split_3 = .42
	sun.directional_shadow_blend_splits = true; sun.shadow_bias = .04; sun.shadow_normal_bias = 1.2; sun.light_angular_distance = .5; sun.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(sun); set_time(10.0)

const AIR := .8
## what the sky does through one day; the hours between are mixed
const MOODS := {
	"day": {energy = 2.05, color = Color(1.0, .95, .86), zenith = Color(.105, .27, .60), horizon = Color(.58, .73, .86), glow = Color(1.0, .85, .62), lit = Color(1.0, .98, .95), dark = Color(.50, .57, .67), cover = .50, fog = .00060, fogc = Color(.55, .67, .78), vol = .0004, stars = 0.0, moon = 0.0, amb = 1.22, exp = 1.10, sat = 1.12},
	"gold": {energy = 2.1, color = Color(1.0, .72, .42), zenith = Color(.17, .28, .52), horizon = Color(.98, .72, .48), glow = Color(1.0, .60, .28), lit = Color(1.0, .82, .62), dark = Color(.46, .40, .50), cover = .50, fog = .00075, fogc = Color(.74, .55, .43), vol = .0012, stars = 0.0, moon = 0.0, amb = 1.95, exp = 1.24, sat = 1.12},
	"dusk": {energy = .22, color = Color(.95, .60, .55), zenith = Color(.085, .12, .30), horizon = Color(.66, .42, .46), glow = Color(.9, .42, .38), lit = Color(.78, .52, .58), dark = Color(.20, .19, .32), cover = .48, fog = .0008, fogc = Color(.38, .30, .38), vol = .0012, stars = .25, moon = 0.0, amb = 1.35, exp = 1.35, sat = 1.1},
	"night": {energy = .85, color = Color(.62, .76, 1.0), zenith = Color(.012, .024, .066), horizon = Color(.055, .095, .17), glow = Color(.10, .15, .25), lit = Color(.19, .26, .38), dark = Color(.04, .055, .10), cover = .33, fog = .0007, fogc = Color(.05, .085, .13), vol = .0009, stars = 1.0, moon = 1.0, amb = 5.2, exp = 1.85, sat = .80},
	"rain": {energy = .75, color = Color(.84, .91, 1.0), zenith = Color(.34, .41, .50), horizon = Color(.55, .61, .67), glow = Color(.4, .45, .5), lit = Color(.62, .67, .73), dark = Color(.27, .31, .37), cover = .95, fog = .0017, fogc = Color(.32, .37, .42), vol = .003, stars = 0.0, moon = 0.0, amb = 1.35, exp = 1.30, sat = 1.0}}
const HOURS := [[0.0, "night"], [4.6, "night"], [5.6, "dusk"], [6.1, "gold"], [7.5, "day"], [15.8, "day"], [17.7, "gold"], [18.8, "dusk"], [19.9, "night"], [24.0, "night"]]
var mood := {}
var hour := 10.0
var rain := 0.0
func set_time(h: float, wet := -1.0) -> void:
	hour = fposmod(h, 24.0); if wet >= 0.0: rain = wet
	var m := {}; for i in HOURS.size() - 1: if hour >= HOURS[i][0] and hour <= HOURS[i + 1][0]: m = mix_mood(MOODS[HOURS[i][1]], MOODS[HOURS[i + 1][1]], (hour - HOURS[i][0]) / (HOURS[i + 1][0] - HOURS[i][0])); break
	if rain > 0.0:
		var w: Dictionary = MOODS.rain.duplicate(); var dk := clampf(1.0 - absf(hour - 12.2) / 7.6, 0.0, 1.0); dk = smoothstep(0.0, .3, dk); w = mix_mood(MOODS.night, w, dk); w.cover = .92; w.stars = 0.0; w.moon = m.moon
		m = mix_mood(m, w, rain)
	var night := hour < 5.1 or hour > 19.35; var a: float; var e: float
	if night: a = deg_to_rad(150.0); e = deg_to_rad(42.0); m.energy *= smoothstep(0.0, .5, minf(absf(hour - 5.1), absf(hour - 19.35)))
	else: var t := (hour - 5.1) / 14.25; a = deg_to_rad(lerpf(82.0, 278.0, t)); e = maxf(sin(t * PI) * deg_to_rad(56.0), .035); m.energy *= smoothstep(0.0, .06, minf(t, 1.0 - t))
	set_mood(m, Vector3(sin(a) * cos(e), sin(e), cos(a) * cos(e)))
func dark() -> float: return clampf(maxf(smoothstep(6.2, 5.0, hour) if hour < 12.0 else smoothstep(18.2, 19.4, hour), rain * .25), 0.0, 1.0)
func set_mood(m: Dictionary, to_sun: Vector3) -> void:
	mood = m; sun.look_at_from_position(Vector3.ZERO, -to_sun, Vector3.UP); sun.light_energy = m.energy; sun.light_color = m.color
	for k in [["zenith", "zenith"], ["horizon", "horizon"], ["sun_glow", "glow"], ["cloud_lit", "lit"], ["cloud_dark", "dark"], ["cover", "cover"], ["stars", "stars"], ["moon", "moon"]]: sky_mat.set_shader_parameter(k[0], m[k[1]])
	sky_mat.set_shader_parameter("moon_dir", to_sun); sky_mat.set_shader_parameter("ground", Color(m.horizon).darkened(.5)); env.fog_density = m.fog * .05; env.fog_light_color = m.fogc
	var thick := smoothstep(.002, .010, m.fog); var hzn := Color(m.horizon); var blue := hzn.lerp(m.zenith, .62).lerp(Color(.36, .50, .70) * hzn.get_luminance() * 1.5, .5); for k in [["g_air_low", hzn.lerp(blue, .45 * (1.0 - thick)) * lerpf(.80, .92, thick)], ["g_air_blue", blue.lerp(hzn, thick) * lerpf(.62, .88, thick)], ["g_air_sun", Color(m.glow)]]: RenderingServer.global_shader_parameter_set(k[0], _lin(k[1]))
	RenderingServer.global_shader_parameter_set("g_air_k", m.fog * AIR); RenderingServer.global_shader_parameter_set("g_sun", to_sun); RenderingServer.global_shader_parameter_set("g_night", dark()); env.volumetric_fog_density = m.vol * .2; env.volumetric_fog_albedo = Color(.9, .92, .95)
	# shade is lit by the open sky and a little by the ground, straight from the mood, so it never lags behind or differs between computers
	var am := Color(m.horizon).lerp(m.zenith, .4); var gy := am.get_luminance(); am = am.lerp(Color(gy, gy, gy), lerpf(.4, .62, float(m.stars))).lerp(Color(m.color) * gy, .25); amb = am; env.ambient_light_sky_contribution = .3;  env.adjustment_saturation = m.sat; _expose()
var shade := 0.0                # how much roof or wood is over the eye: it opens slowly
var shade_to := 0.0
var amb := Color.WHITE
var indoors := 0.0
func _expose() -> void: env.tonemap_exposure = mood.exp * (1.0 + shade * .45); var gy := amb.get_luminance(); env.ambient_light_color = amb.lerp(Color(1.0, .80, .58) * gy, indoors * .55); env.ambient_light_energy = mood.amb * 1.75 * (1.0 - indoors * .45); env.ambient_light_sky_contribution = .3 * (1.0 - indoors)
static func _lin(c: Color) -> Vector3: var l := c.srgb_to_linear(); return Vector3(l.r, l.g, l.b)
static func mix_mood(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var r := {}; for k in a: r[k] = lerp(a[k], b[k], t)
	return r

func _process(dt: float) -> void:
	clock += dt; if water == null: return
	var cam := get_viewport().get_camera_3d()
	places.tick(dt)
	if cam:
		var at := cam.get_global_transform_interpolated().origin; RenderingServer.global_shader_parameter_set("g_cam", at); eye.position = Vector3(at.x, 0, at.z); _fit(at)
		if flora: flora.follow(at)
		var in_ := 1.0 if places.inside(at) else 0.0; shade_to = in_
		if in_ != indoors: indoors = move_toward(indoors, in_, dt * 1.6); _expose()
		if shade != shade_to: shade = move_toward(shade, shade_to, dt * .6); _expose()
	sky_mat.set_shader_parameter("t", clock); sky_mat.set_shader_parameter("drift", Vector2(.86, .5) * clock * .012)

func _make_water() -> void:
	var p := PlaneMesh.new(); p.size = Vector2(1540, 1540); p.subdivide_width = 40; p.subdivide_depth = 40; water = MeshInstance3D.new(); water.mesh = p; water.position.y = water_y; water_mat = ShaderMaterial.new(); water_mat.shader = load("res://shaders/water.gdshader"); water.material_override = water_mat; water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(water)
