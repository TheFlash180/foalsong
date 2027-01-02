class_name Talk
extends CanvasLayer
## People talking: a name, a few words, and sometimes a choice.
signal next(i: int)
var main: Node
var root: Control
var box: PanelContainer
var name_l: Label
var text_l: Label
var row: VBoxContainer
var on := false
var asking := false
var t := 0.0
var by: Folk
func _init(m: Node) -> void: main = m; layer = 6
func _ready() -> void:
	root = Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.theme = Ui.theme(); add_child(root); root.visible = false
	box = PanelContainer.new(); var st := Ui.box(Color(.17, .08, .15, .92), 28, 26); st.border_color = Color(Ui.AMBER, .55); st.set_border_width_all(2); box.add_theme_stylebox_override("panel", st); root.add_child(box); box.anchor_left = .5; box.anchor_right = .5; box.anchor_top = 1.0; box.anchor_bottom = 1.0; box.offset_left = -520; box.offset_right = 520; box.offset_bottom = -56; box.offset_top = -230; box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 6); box.add_child(v); name_l = Ui.label("", 30, Ui.AMBER, 1); v.add_child(name_l); text_l = Ui.label("", 29, Ui.PALE); text_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; text_l.custom_minimum_size.x = 960; v.add_child(text_l); row = VBoxContainer.new(); v.add_child(row)
## says these lines one after the other
func say(who: String, lines: Array, f: Folk = null) -> void:
	for l in lines: await _one(who, l, [], f)
	_close()
## says something and waits for a choice: the number of it
func ask(who: String, text: String, choices: Array, f: Folk = null) -> int: var i: int = await _one(who, text, choices, f); _close(); return i
func _one(who: String, text: String, choices: Array, f: Folk) -> int:
	on = true; asking = choices.size() > 0; by = f; t = 0.0; root.theme = Ui.theme(); root.visible = true; name_l.text = who; name_l.visible = who != ""; text_l.text = text.replace("{me}", Game.S.name).replace("{horse}", Game.horse().get("name", "your horse")); text_l.visible_characters = 0; if f: f.talk_t = text.length() / 34.0 + .3
	for c in row.get_children(): row.remove_child(c); c.queue_free()
	if choices.is_empty(): var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_END; h.add_child(Ui.Glyph.new("jump", main.ctl, 30)); row.add_child(h)
	else:
		row.add_child(Ui.gap(8))
		for i in choices.size(): var b := Ui.button(choices[i], func(): if t > .35: next.emit(i), 28); row.add_child(b); if i == 0: b.grab_focus.call_deferred()
		if not Game.testing and not main.ctl.pad: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sound.play("ui_talk", Vector3.INF, -14.0); if Game.testing and Game.has("chatter") == false: _auto.call_deferred(choices.size())
	var r: int = await next; if asking and not Game.testing: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	main.ctl.deafen(); return r
func _auto(n: int) -> void: await get_tree().process_frame; next.emit(auto_pick if n else 0)
var auto_pick := 0
func _close() -> void: on = false; asking = false; root.visible = false; by = null
## back out of a question: the last answer is always the way out
func _input(e: InputEvent) -> void:
	if on and asking and t > .35 and not main.menu.is_open() and e.is_action_pressed("ui_cancel"): get_viewport().set_input_as_handled(); Sound.play("ui_back"); next.emit(row.get_child_count() - 2)
func _process(dt: float) -> void:
	if not on: return
	t += dt; var n := text_l.text.length(); text_l.visible_characters = mini(n, int(t * 52.0)); root.visible = not main.menu.is_open()
	if not asking and not Game.testing and not main.menu.is_open() and main.ctl.hit("jump") and t > .12:
		if text_l.visible_characters < n: t = 99.0
		else: next.emit(0)
