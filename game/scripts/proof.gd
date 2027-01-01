extends Node
## Foalsong.exe -- --proof=C:\some\folder   the finished game starts, plays a little by itself, writes what it saw and quits.
## Used to try the installed game on a computer nobody is sitting at.
var m: Node
func _init(main: Node) -> void: m = main; RenderingServer.viewport_set_scaling_3d_scale(m.get_viewport().get_viewport_rid(), .5); process_mode = Node.PROCESS_MODE_ALWAYS
func _ready() -> void:
	var dir := Game.opt("proof"); if dir in ["", "1", "true"]: dir = ProjectSettings.globalize_path("user://")
	var out := PackedStringArray(); out.append("version %s, ready after %.1f s, %s, %s, %s" % [ProjectSettings.get_setting("application/config/version"), Time.get_ticks_msec() / 1000.0, OS.get_name(), RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_name()])
	out.append("screen %s, window %s, quality %d" % [DisplayServer.screen_get_size(), DisplayServer.window_get_size(), m.gfx.level])
	if Game.has("update"): await _update(dir, out); return
	await _snap(dir, "title", 4.0); Game.S.name = "Proof"; m.begin(); await _s(4.0); await _snap(dir, "yard", .5)
	var L: Life = m.life; var b: Steed = L.herd.values()[0]; b.put(Game.world.places.at(-4, 14), PI); L.tack_up(b); m.pl.put_down(); m.pl.sit(b); m.cam.snap(); get_viewport().disable_3d = true
	var a := b.position; var f0 := Engine.get_frames_drawn(); var t1 := Time.get_ticks_msec(); m.ctl.fake = {"move": Vector2(0, -1), "go": .4}; await _s(6.0); m.ctl.fake.clear()
	var d := b.position.distance_to(a); out.append("rode %.1f m in 6 s, %.1f pictures a second without the 3D view" % [d, (Engine.get_frames_drawn() - f0) * 1000.0 / (Time.get_ticks_msec() - t1)]); get_viewport().disable_3d = false; await _snap(dir, "ride", 3.0)
	m.menu.open("pause"); await _snap(dir, "pause", 1.0); m.menu.close(); Game.dirty = true; Game.save_game()
	out.append("memory %d MB, video %d MB (textures %d, meshes %d), pads %s" % [OS.get_static_memory_usage() / 1048576, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576, Input.get_connected_joypads()])
	out.append("save written: %s" % FileAccess.file_exists(Game.SAVE)); if m.gauge: m.gauge.write(); out.append(m.gauge.text())
	out.append("RESULT " + ("ok" if d > 3.0 and FileAccess.file_exists(Game.SAVE) else "bad")); _put(dir.path_join("proof.txt"), "\n".join(out) + "\n"); get_tree().quit()
func _s(t: float) -> void: await get_tree().create_timer(t).timeout
func _put(p: String, t: String) -> void: print(t); var f := FileAccess.open(p, FileAccess.WRITE); if f: f.store_string(t); f.close()
func _snap(dir: String, n: String, after: float) -> void:
	Game.mark(n); await _s(after); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(dir.path_join(n + ".png"))

## --update=now or --update=close, with --feed= a pretend page on this computer: the installed game replaces itself
func _update(dir: String, out: PackedStringArray) -> void:
	var how := Game.opt("update"); var u := Updates; var t := Time.get_ticks_msec(); get_viewport().disable_3d = true      # this is about updating: a computer without a graphics card needs seconds for each picture
	while u.state != u.FOUND and Time.get_ticks_msec() - t < 240000: await get_tree().process_frame
	out.append("version %s, found %s, state %d" % [u.mine(), u.new_.get("version", "nothing"), u.state]); get_viewport().disable_3d = how != "close"; await _snap(dir, how + "_toast", 3.0); get_viewport().disable_3d = true
	m.menu.open("update"); await _snap(dir, how + "_page", 1.0); get_viewport().disable_3d = true; u.begin(how); t = Time.get_ticks_msec()      # without the picture: that machine needs seconds for each
	if how == "close":      # leave halfway: the rest has to come after the game is gone
		m.menu.back(); while u._have() == 0 and Time.get_ticks_msec() - t < 240000: await get_tree().process_frame
		out.append("closing with %d of %d MB here" % [u._have() / 1048576, u.new_.size / 1048576])
	_put(dir.path_join(how + ".txt"), "\n".join(out) + "\n")
	if how == "close": m.quit()
	else: await _s(400.0); _put(dir.path_join("now_late.txt"), "still here: state %d, %s" % [u.state, u.last_fail]); get_tree().quit()
