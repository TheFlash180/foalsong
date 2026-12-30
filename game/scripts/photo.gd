class_name Photo
extends CanvasLayer
## Stop the world, move the camera, take a picture.
var m: Node
var cam: Camera3D
var from: Camera3D
var row: HBoxContainer
var yaw := 0.0
var pitch := 0.0
var roll := 0.0
var saved: Label
func _init(main: Node) -> void: m = main; process_mode = Node.PROCESS_MODE_ALWAYS; layer = 20
func _ready() -> void:
	from = m.cam.cam; cam = Camera3D.new(); cam.far = from.far; cam.near = .05; cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; m.add_child(cam); cam.global_transform = from.global_transform; cam.fov = from.fov; cam.current = true; cam.process_mode = Node.PROCESS_MODE_ALWAYS
	var e := cam.global_basis.get_euler(); yaw = e.y; pitch = e.x; m.hud.visible = false; if not Game.testing: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	row = HBoxContainer.new(); row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); row.offset_top = -80; row.offset_left = 60; row.add_theme_constant_override("separation", 12); add_child(row)
	for k in [["move", "Move"], ["look", "Look"], ["jump", "Up"], ["recentre", "Down"], ["go", "Closer"], ["slow", "Wider"], ["tab_l", ""], ["tab_r", "Tilt"], ["map", "Blur"], ["use", "Take"], ["back_", "Done"]]: row.add_child(Ui.Glyph.new(k[0], m.ctl, 32)); if k[1] != "": row.add_child(Ui.label(k[1], 22, Ui.PALE))
	saved = Ui.label("", 24); saved.position = Vector2(60, 50); add_child(saved)
func _process(dt: float) -> void:
	var c: Controls = m.ctl; var l := c.look(); var ms := c.take_mouse() * .002; yaw -= l.x * 1.6 * dt + ms.x; pitch = clampf(pitch - l.y * 1.4 * dt - ms.y, -1.5, 1.5); roll += (Input.get_action_strength("tab_l") - Input.get_action_strength("tab_r")) * dt * .8
	cam.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, roll); var mv := c.move(); var o: Vector3 = m.pl.at()
	cam.position += cam.basis * Vector3(mv.x, (1.0 if c.held("jump") else 0.0) - (1.0 if c.held("recentre") else 0.0), mv.y) * dt * 7.0; cam.position = o + (cam.position - o).limit_length(40.0); cam.position.y = maxf(cam.position.y, Game.world.height(cam.position.x, cam.position.z) + .25)
	cam.fov = clampf(cam.fov + ((0.0 if Input.is_action_pressed("tab_l") else c.strength("slow")) - c.strength("go")) * dt * 30.0, 12, 100)
	if c.hit("map"): blur = (blur + 1) % 3; saved.text = ["Everything sharp", "A little blur", "Strong blur"][blur]; _focus(9.0)
	_focus(dt)
	if c.hit("use"): _take()
	elif c.hit("alt") or c.hit("pause") or c.hit("photo"): leave()
## what is in the middle of the picture stays sharp
var blur := 0
var far := 8.0
var lens := CameraAttributesPractical.new()
func _focus(dt: float) -> void:
	if blur == 0: cam.attributes = null; return
	var o := cam.global_position; var to := o - cam.global_basis.z * 900.0; var b: Vector3 = m.pl.at() + Vector3.UP * 1.3; var d := 900.0; for q in 60: var p := o - cam.global_basis.z * (q * q * .12 + .5); if p.y < Game.world.height(p.x, p.z): d = o.distance_to(p); break
	pass
	if (-cam.global_basis.z).angle_to(b - o) < .16: d = minf(d, o.distance_to(b))      # she wins when she is near the middle
	far = lerpf(far, d, 1.0 - exp(-7.0 * dt)); lens.dof_blur_amount = .05 if blur == 1 else .13; lens.dof_blur_far_enabled = true; lens.dof_blur_far_distance = far * 1.12 + .6; lens.dof_blur_far_transition = far * (2.2 if blur == 1 else 1.0) + 1.0
	lens.dof_blur_near_enabled = far > 2.0; lens.dof_blur_near_distance = far * .72; lens.dof_blur_near_transition = far * .5; cam.attributes = lens
func _take() -> void:
	row.visible = false; saved.text = ""; await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image()
	var dir := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES); if dir == "": dir = OS.get_user_data_dir()
	dir = dir.path_join("Foalsong"); DirAccess.make_dir_recursive_absolute(dir); var f := dir.path_join("foalsong %s.png" % Time.get_datetime_string_from_system().replace(":", "-")); var bad := im.save_png(f); if bad: f = OS.get_user_data_dir().path_join(f.get_file()); bad = im.save_png(f)
	Sound.play("shutter"); Game.S.photos += 1; saved.text = "Saved: " + f if not bad else "The picture could not be saved"; row.visible = true
func leave() -> void: m.ctl.deafen(); from.current = true; cam.queue_free(); m.hud.visible = true; Sound.muffle(false); m.photo(false); queue_free()
