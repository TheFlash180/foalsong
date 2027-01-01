extends Node3D
## A plain stage to look at horses and riders: godot ... res://tests/stage.tscn -- --stage='[{...}]' --out=dir
## each view: look, set (properties of the animation), run (seconds), cam [x,y,z], at [x,y,z], fov, n (pictures through one stride)
func _ready() -> void:
	var a := {}; for q in OS.get_cmdline_user_args(): var kv := q.trim_prefix("--").split("=", true, 1); a[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var env := Environment.new(); env.background_mode = Environment.BG_SKY; env.sky = Sky.new(); var sm := ProceduralSkyMaterial.new(); sm.sky_top_color = Color(.3, .5, .8); sm.sky_horizon_color = Color(.75, .82, .9); sm.ground_bottom_color = Color(.25, .28, .15); sm.ground_horizon_color = Color(.6, .65, .6); env.sky.sky_material = sm; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.25; env.ssao_enabled = true
	var we := WorldEnvironment.new(); we.environment = env; add_child(we); var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-42, float(a.get("sun", "-130")), 0); sun.light_energy = 2.6; sun.light_color = Color(1, .95, .86); sun.shadow_enabled = true; sun.directional_shadow_max_distance = 25; add_child(sun)
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(60, 60); g.mesh = pm; var gm := StandardMaterial3D.new(); gm.albedo_color = Color(.36, .42, .22); g.material_override = gm; add_child(g)
	var cam := Camera3D.new(); add_child(cam); var i := 0
	RenderingServer.global_shader_parameter_set("g_wind", .12)
	for v: Dictionary in JSON.parse_string(a.stage):
		var hs: Array[Horse] = []; var many: Array = v.get("many", [] if v.has("people") or v.has("dogs") else [v]); var k := 0
		for m: Dictionary in many:
			var h := Horse.new(); add_child(h); var l := Horse.fresh(); l.merge(m.get("look", {}), true); if m.has("random"): var r := RandomNumberGenerator.new(); r.seed = int(m.random); l = Horse.random(r, m.get("breed", "")); l.merge(m.get("look", {}), true)
			h.setup(l); var s: Dictionary = {}; s.merge(v.get("set", {}), true); s.merge(m.get("set", {}), true)
			for q in s: h.anim.set(q, Vector2(s[q][0], s[q][1]) if s[q] is Array else type_convert(s[q], typeof(h.anim.get(q))))
			var p: Array = m.get("pos", [0, 0, 0]); h.position = Vector3(p[0], p[1], p[2]); h.rotation.y = deg_to_rad(m.get("yaw", 0.0)); 
			if v.has("ride") or m.has("ride"): _rider(h, m.get("ride", v.get("ride", {})))
			for f in int(v.get("run", 1.5) * 60.0): h.update(1.0 / 60.0)
			hs.append(h); k += 1
		var c: Array = v.get("cam", [4, 1.6, 0]); var t: Array = v.get("at", [0, 1, 0]); cam.fov = v.get("fov", 35); cam.look_at_from_position(Vector3(c[0], c[1], c[2]), Vector3(t[0], t[1], t[2]))
		var ps: Array[Person] = []; var ds := []
		for m: Dictionary in v.get("people", []):
			var q := Person.new(); add_child(q); var l := Person.fresh(); l.merge(m.get("look", {}), true); q.setup(l); var c2: Array = m.get("pos", [0, 0, 0]); q.position = Vector3(c2[0], c2[1], c2[2]); q.rotation.y = deg_to_rad(m.get("yaw", 0.0)); ps.append(q)
			for s in m.get("set", {}): q.anim.set(s, Vector3(m.set[s][0], m.set[s][1], m.set[s][2]) if m.set[s] is Array else m.set[s])
			for f in int(v.get("run", 1.0) * 60.0): q.anim.update(1.0 / 60.0)
		for m: Dictionary in v.get("dogs", []):
			var q := DogBody.new(); add_child(q); q.wear(m.get("coat", ""), "d8627e"); q.detail(3.0); var c3: Array = m.get("pos", [0, 0, 0]); q.position = Vector3(c3[0], c3[1], c3[2]); q.rotation.y = deg_to_rad(m.get("yaw", 0.0)); ds.append(q)
			for s in m.get("set", {}): q.set(s, Vector2(m.set[s][0], m.set[s][1]) if m.set[s] is Array else m.set[s])
			q.pose(0.0)
		for n in int(v.get("n", 1)):
			if v.has("ph"): for h in hs: h.anim.ph = v.ph[n]; h.update(.0001); h.anim.ph = v.ph[n]; h.update(.0001)
			for f in 3: await get_tree().process_frame
			await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [a.out, i]); i += 1
		for h in hs: h.queue_free()
		for h in ps: h.queue_free()
		for h in ds: h.queue_free()
	get_tree().quit()
func _rider(h: Horse, r: Dictionary) -> void:
	var p := Person.new(); var l := Person.fresh(); l.merge(r.get("look", {}), true); add_child(p); p.setup(l); h.mount(p)
	for s in r.get("set", {}): p.anim.set(s, r.set[s])
