extends Node3D
## Pictures of the world: --look='[{"cam":[x,up,z],"at":[x,up,z],"hour":10,"rain":0,"fov":60}]' --out=dir ; heights are above the ground
func _ready() -> void:
	var a := {}; for q in OS.get_cmdline_user_args(): var kv := q.trim_prefix("--").split("=", true, 1); a[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var w := World.new(); add_child(w); var t0 := Time.get_ticks_msec(); await w.build(a.has("bare")); print("built in ", Time.get_ticks_msec() - t0, " ms"); if ResourceLoader.exists("res://scripts/places.gd"): var p = load("res://scripts/places.gd").new(w); add_child(p); p.build()
	var cam := Camera3D.new(); add_child(cam); cam.near = .1; cam.far = 3000.0; cam.make_current(); var i := 0; RenderingServer.global_shader_parameter_set("g_wind", .15)
	for v: Dictionary in JSON.parse_string(a.look):
		var c: Array = v.cam; var t: Array = v.at; cam.fov = v.get("fov", 60); cam.look_at_from_position(Vector3(c[0], w.height(c[0], c[2]) + c[1], c[2]), Vector3(t[0], w.height(t[0], t[2]) + t[1], t[2])); w.set_time(v.get("hour", 10.0), v.get("rain", 0.0)); if w.flora: w.flora.seen_from = Vector3.INF
		for f in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [a.out, i]); print(i, " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)); i += 1
	get_tree().quit()
