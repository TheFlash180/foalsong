extends Node
## --proof: the installed game shows, on a real computer, that it starts, is drawn, can be ridden, and stops. The build runs it on Windows.
var m: Node
func _init(main: Node) -> void: m = main
func say(t: String) -> void: print(t); var f := FileAccess.open("user://proof.txt", FileAccess.READ_WRITE if FileAccess.file_exists("user://proof.txt") else FileAccess.WRITE); if f: f.seek_end(); f.store_line(t); f.close()
func _ready() -> void:
	DirAccess.remove_absolute("user://proof.txt"); say("version " + str(ProjectSettings.get_setting("application/config/version"))); say("card " + RenderingServer.get_video_adapter_name() + " with " + RenderingServer.get_current_rendering_driver_name())
	await _s(3.0); await _pic("title"); Game.S.name = "Proof"; m.begin(); await _s(3.5); await _pic("yard"); var L: Life = m.life; var b: Steed = L.herd.values()[0]; b.put(Game.world.places.at(-4, 14), PI); L.tack_up(b); m.pl.put_down(); m.pl.sit(b); m.cam.snap(); m.ctl.fake = {"move": Vector2(0, -1), "go": .4}; await _s(4.0); await _pic("ride"); var d := b.position.distance_to(Game.world.places.at(-4, 14)); say("rode %d m" % int(d))
	m.ctl.fake.clear(); say("RESULT " + ("ok" if d > 3.0 else "did not move")); Game.save_game(); await _s(.5); get_tree().quit(0 if d > 3.0 else 1)
func _s(t: float) -> void: await get_tree().create_timer(t).timeout
func _pic(n: String) -> void:
	await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.save_jpg("user://proof_%s.jpg" % n, .85); var c := {}; for y in 9: for x in 16: c[im.get_pixel(int((x + .5) * im.get_width() / 16.0), int((y + .5) * im.get_height() / 9.0)).to_html()] = 1
	say("%s: %dx%d, %d colours" % [n, im.get_width(), im.get_height(), c.size()])
