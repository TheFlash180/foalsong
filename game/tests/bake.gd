extends Node3D
## Pictures of every kind of tree from the side, for the far away ones -> assets/tex/far_a.webp
func _ready() -> void:
	var f := Flora.new(null); var vp := SubViewport.new(); vp.size = Vector2i(1024, 1024); vp.transparent_bg = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.debug_draw = Viewport.DEBUG_DRAW_UNSHADED; vp.own_world_3d = true; add_child(vp); var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; vp.add_child(cam); var sheet := Image.create(2048, 1024, false, Image.FORMAT_RGBA8)
	RenderingServer.global_shader_parameter_set("g_player", Vector4(0, -1000, 0, 1))
	for i in Flora.KINDS.size():
		var m := f.tree_mesh(i, 0); for s in m.get_surface_count(): (m.surface_get_material(s) as ShaderMaterial).set_shader_parameter("baking", 1.0)
		var mi := MeshInstance3D.new(); mi.mesh = m; vp.add_child(mi); var s := f.span_of(i); cam.size = s; cam.position = Vector3(0, s * .5 - .1, 60); cam.far = 120.0; for k in 4: await get_tree().process_frame
		await RenderingServer.frame_post_draw; var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGBA8); im.resize(512, 512, Image.INTERPOLATE_LANCZOS); sheet.blit_rect(im, Rect2i(0, 0, 512, 512), Vector2i(i % 4 * 512, i / 4 * 512)); mi.queue_free()
	sheet.save_png("/tmp/far.png"); get_tree().quit()
