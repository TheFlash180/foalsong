class_name Menu
extends CanvasLayer
## Title, pause, map, journal, paint, options, credits. Every page works with a controller, keys or a mouse.

var main: Node
var ctl: Controls
var root: Control
var shade: ColorRect
var body: Control
var foot: HBoxContainer
var page := ""
var stack: Array[String] = []
var tab := 0
var remember := {}
var tw: Tween
var tip: Label                 # what the chosen option does
var keys_: Array[String] = []  # the options on this page
var rep := 0.0
const LIVE := ["you", "tack", "dog", "foals", "name", "result", "class", "classes", "horse"]
var close_up := 0.0
var naming := {}
const TABS := {"options": ["Picture", "Sound", "Play", "Comfort", "Controls"], "you": ["Her", "Face", "Make-up", "Hair", "Clothes", "Colours"], "tack": ["Tack", "Colours", "Mane and tail"], "shop": ["For the horse", "For you", "Feed", "The farm"], "book": ["Horses", "Rosettes", "Records"]}

func _init(m: Node) -> void: main = m; ctl = m.ctl; layer = 10; process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	root = Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); root.theme = Ui.theme(); add_child(root); root.visible = false
	shade = ColorRect.new(); shade.set_anchors_preset(Control.PRESET_FULL_RECT); shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new(); sh.code = "shader_type canvas_item; uniform float full = 0.0; void fragment(){ float a = mix(smoothstep(.64, .22, UV.x) * .84, .86, full); COLOR = vec4(.105, .038, .085, a * .97 + .04); }"
	var m := ShaderMaterial.new(); m.shader = sh; shade.material = m; root.add_child(shade)
	body = Control.new(); body.set_anchors_preset(Control.PRESET_FULL_RECT); body.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(body)
	foot = HBoxContainer.new(); foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); foot.offset_top = -92; foot.offset_left = 110; foot.add_theme_constant_override("separation", 12); root.add_child(foot)
	tip = Ui.label("", 24, Ui.DIM); tip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); tip.offset_left = 132; tip.offset_top = -142; tip.offset_bottom = -108; root.add_child(tip)
	ctl.device_changed.connect(func(): if page != "": _foot(); _mouse(); if page == "options" and tab == 4 and ctl.catching == "": _again.call_deferred())
	ctl.caught.connect(func(_c, _p): if page == "options": _build())
	Updates.turned.connect(func(): if page in ["title", "pause", "update"]: _again.call_deferred())
	root.resized.connect(func(): if page != "": _again.call_deferred())

func _again() -> void: if page != "": _keep(); _build()

func is_open() -> bool: return page != ""

## away from the game: stop it, and be quiet if that is wanted
func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_FOCUS_OUT and not Game.testing and main:
		if not Game.set_.back_sound: AudioServer.set_bus_mute(0, true)
	elif w == NOTIFICATION_APPLICATION_FOCUS_IN: AudioServer.set_bus_mute(0, false)

## a held stick or cross keeps going, as a held key does
func _process(dt: float) -> void:
	if page == "" or not ctl.pad or ctl.catching != "" or main.photo_on: return
	for a in ["ui_down", "ui_up", "ui_left", "ui_right"]:
		if Input.is_action_pressed(a):
			rep += dt
			if rep > .45: rep -= .09; var e := InputEventAction.new(); e.action = a; e.pressed = true; get_viewport().push_input(e)
			return
	rep = 0.0

func _mouse() -> void:
	if Game.testing: return
	Input.mouse_mode = (Input.MOUSE_MODE_HIDDEN if ctl.pad else Input.MOUSE_MODE_VISIBLE) if page != "" else Input.MOUSE_MODE_CAPTURED

func open(p: String, forget := false) -> void:
	if page != "": _keep()
	if page == "" or forget: stack.clear()      # (as one line with an else it cleared the way back from every third page)
	if page != "" and not forget: stack.append(page)
	if page == "" and p != "title": Sound.play("ui_open"); Sound.muffle(true)
	page = p; tab = remember.get(p + "_tab", 0); main.pause_world(main.phase != "title" and not p in LIVE); show_page(p); main.hud.root.visible = main.phase == "title"; root.visible = true; _build(); _mouse()

func _keep() -> void:
	var f := get_viewport().gui_get_focus_owner(); if f and body.is_ancestor_of(f): remember[page + str(tab)] = f.get_meta("n", 0)

func back() -> void:
	if page == "title" or page == "": return
	if main.bench: main.bench.stop = true
	if page == "result": _leave_class(); return
	if page == "you" and main.phase == "make": _made(); return
	if page == "name": _named(); return
	Sound.play("ui_back"); _keep()
	if stack.is_empty(): close()
	else: page = stack.pop_back(); show_page(page); main.pause_world(main.phase != "title" and not page in LIVE); tab = remember.get(page + "_tab", 0); _build(); _mouse()

var fell := 0                  # how often that was needed
func close(_all := false) -> void:
	if main.phase == "title" and page != "title": fell += 1; stack.clear(); page = "title"; tab = 0; _build(); _mouse(); Game.save_options(); return      # there is nothing behind the first screen: never close down to an empty picture
	page = ""; show_page(""); stack.clear(); root.visible = false; main.hud.root.visible = true; Sound.muffle(false); main.pause_world(false); _mouse(); Game.save_options()
	for a in ["jump", "alt", "use", "mount"]: Input.action_release(a)
	ctl.deafen()

func _input(e: InputEvent) -> void:
	if page == "" or ctl.catching != "" or main.photo_on: return
	if page == "you" and e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT and e.position.x > root.size.x * .48: main.life.turn += e.relative.x * .008
	if e.is_action_pressed("ui_cancel") or (e.is_action_pressed("pause") and page != "title") or (page == "map" and e.is_action_pressed("map")):
		get_viewport().set_input_as_handled(); back()
	elif TABS.has(page) and (e.is_action_pressed("tab_l") or e.is_action_pressed("tab_r")):
		get_viewport().set_input_as_handled(); _tab(posmod(tab + (1 if e.is_action_pressed("tab_r") else -1), TABS[page].size()))
	elif page == "foals" and (e.is_action_pressed("tab_l") or e.is_action_pressed("tab_r")): get_viewport().set_input_as_handled(); _turn(1 if e.is_action_pressed("tab_r") else -1)
	elif page == "name" and e is InputEventKey and e.pressed and (e.unicode > 31 or e.keycode == KEY_BACKSPACE) and not e.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
		get_viewport().set_input_as_handled(); _letter("" if e.keycode == KEY_BACKSPACE else String.chr(e.unicode))
		if is_instance_valid(done_b): done_b.grab_focus()      # who types a name ends it with Enter: that must not add a letter
	elif page == "map" and (e.is_action_pressed("tab_l") or e.is_action_pressed("tab_r")):   # every place in turn
		get_viewport().set_input_as_handled(); (body.get_child(0) as MapView).turn(1 if e.is_action_pressed("tab_r") else -1)
	elif get_viewport().gui_get_focus_owner() == null and (e.is_action_pressed("ui_down") or e.is_action_pressed("ui_up") or e.is_action_pressed("ui_accept")): _focus()

func _tab(i: int) -> void:
	_keep(); tab = i; remember[page + "_tab"] = i; Sound.play("ui_move"); if page == "you": _dress()
	_build()

# --- building a page ----------------------------------------------------------------
var n_ := 0
func _build() -> void:
	for c in body.get_children(): body.remove_child(c); c.queue_free()
	n_ = 0; tip.text = ""; tip.label_settings.font_size = Ui.size(24); keys_.clear(); (shade.material as ShaderMaterial).set_shader_parameter("full", 1.0 if page in ["map", "credits"] else (.62 if page in ["options", "book", "shop", "classes", "class", "feed"] else 0.0))
	call("_p_" + page); _foot(); _focus()
	body.modulate.a = 0.0; body.position.x = -16; if tw: tw.kill()
	tw = create_tween().set_parallel().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS); tw.tween_property(body, "modulate:a", 1.0, .16); tw.tween_property(body, "position:x", 0.0, .2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _focus() -> void:
	var want: int = remember.get(page + str(tab), 0); var firstb: Control = null
	for c in body.find_children("*", "Button", true, false):
		if c.disabled or c.focus_mode == Control.FOCUS_NONE: continue
		if firstb == null: firstb = c
		if c.get_meta("n", -1) == want: firstb = c; break
	if firstb: _grab.call_deferred(firstb.get_instance_id())

func _grab(id: int) -> void: var b := instance_from_id(id) as Control; if b and b.is_inside_tree() and not b.is_queued_for_deletion(): b.grab_focus()

func _foot() -> void:
	for c in foot.get_children(): foot.remove_child(c); c.queue_free()
	var l := [["ok_", {"options": "Change", "map": "Go there"}.get(page, "Choose")]]
	if page != "title": l.append(["back_", "Back"])
	if page == "you": l.append(["look", "Turn her" if ctl.pad else "Hold and drag to turn her"])
	if page == "foals": l.append(["tab_l", ""]); l.append(["tab_r", "The next one"])
	if TABS.has(page) or page == "map": l.append(["tab_l", ""]); l.append(["tab_r", "Next place" if page == "map" else "Page"])
	for k in l:
		if k[0] != "": foot.add_child(Ui.Glyph.new(k[0], ctl, 32))
		if k[1] != "": foot.add_child(Ui.label(k[1], 22, Ui.DIM)); foot.add_child(_wide(18))

func _wide(w: float) -> Control: var c := Control.new(); c.custom_minimum_size.x = w; return c
func _col(x := 110.0, y := 130.0, w := 620.0) -> VBoxContainer:
	var v := VBoxContainer.new(); v.position = Vector2(x, y); v.custom_minimum_size.x = w; v.size.x = w; v.add_theme_constant_override("separation", 4); body.add_child(v); return v
func _head(v: Container, text: String) -> void: v.add_child(Ui.label(text, 60, Ui.PALE, 1)); v.add_child(Ui.gap(4)); var h := HBoxContainer.new(); h.add_child(Ui.line(70)); v.add_child(h); v.add_child(Ui.gap(22))
func _b(v: Container, text: String, act: Callable, px := 32.0) -> Button: var b := Ui.button(text, act, px); b.set_meta("n", n_); n_ += 1; v.add_child(b); return b
func _tabs(v: Container) -> void:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 26); v.add_child(h)
	for i in TABS[page].size():
		var b := Button.new(); b.text = TABS[page][i]; b.flat = true; b.focus_mode = Control.FOCUS_NONE; b.add_theme_font_size_override("font_size", Ui.size(28)); b.add_theme_color_override("font_color", Ui.AMBER if i == tab else Color(Ui.PALE, .5)); b.pressed.connect(_tab.bind(i)); h.add_child(b)
	v.add_child(Ui.gap(14))
func _scroll(v: Container, h: float) -> VBoxContainer:
	var s := ScrollContainer.new(); s.custom_minimum_size = Vector2(v.custom_minimum_size.x, h); s.follow_focus = true; s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(s)
	var q := VBoxContainer.new(); q.size_flags_horizontal = Control.SIZE_EXPAND_FILL; q.add_theme_constant_override("separation", 2); s.add_child(q); return q
func _hh() -> float: return root.size.y

func _p_title() -> void:
	var v := _col(110, _hh() * .22)
	v.add_child(Ui.label("Foalsong", 138, Ui.PALE, 1)); var h := HBoxContainer.new(); h.add_child(Ui.line(120)); v.add_child(h); v.add_child(Ui.gap(40))
	if Game.started(): _b(v, "Continue", main.begin, 38); _b(v, "New story", _fresh)
	else: _b(v, "Begin", main.begin, 38)
	if range(1, Game.SLOTS + 1).any(func(i): return i != Game.set_.slot and Game.used(i)): _b(v, "Stories", open.bind("journeys"))
	_b(v, "Options", open.bind("options")); _b(v, "Credits", open.bind("credits")); _b(v, "Quit", main.quit); _update_line(v)
	if Trouble.found: v.add_child(Ui.gap(10)); var tb := Ui.button("The game stopped by itself last time", open.bind("trouble"), 26); tb.set_meta("n", 91); v.add_child(tb)
	var ver := Ui.label("Version " + str(ProjectSettings.get_setting("application/config/version")), 20, Color(Ui.PALE, .7)); ver.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT); ver.position += Vector2(-40, -30); ver.grow_horizontal = Control.GROW_DIRECTION_BEGIN; body.add_child(ver)

## a new story goes where nothing is lost; only when all three are in use must one make room
func _fresh() -> void:
	for i in range(1, Game.SLOTS + 1): if not Game.used(i): _go(i); return
	open("room")
func _go(i: int) -> void:
	if i == Game.set_.slot: main.begin()
	else: Game.choose(i); main.restart()
func _slots(v: Container, act: Callable) -> void:
	for i in range(1, Game.SLOTS + 1):
		var t = Game.tell(i); var b := _b(v, "Story %d" % i, act.bind(i), 36); b.set_meta("slot", i); _say(b, ("The one you played last." if i == Game.set_.slot else "") if t != "" else "Empty. A new girl, a new foal.")
		var m := MarginContainer.new(); m.add_theme_constant_override("margin_left", 22); m.add_child(Ui.label(t if t != "" else "New", 26, Ui.AMBER if i == Game.set_.slot else Ui.DIM)); v.add_child(m); v.add_child(Ui.gap(12))
func _p_journeys() -> void: var v := _col(110, _hh() * .2, 760); _head(v, "Stories"); _slots(v, _go); _b(v, "Back", back, 28)
func _p_room() -> void:
	var v := _col(110, _hh() * .16, 760); _head(v, "All three are in use"); v.add_child(Ui.label("Which one should begin again?", 28, Ui.DIM)); v.add_child(Ui.gap(14)); _slots(v, func(i): again_ = i; open("sure")); _b(v, "None, go back", back, 28)
var again_ := 1

func _p_sure() -> void:
	var v := _col(110, _hh() * .3); _head(v, "Begin story %d again?" % again_); var l := Ui.label("Her horses, rosettes and coins will be gone.", 28, Ui.DIM); v.add_child(l); v.add_child(Ui.gap(24))
	_b(v, "No, go back", back); _b(v, "Yes, begin again", func(): Game.choose(again_); Game.new_game(); main.restart())

func _p_pause() -> void:
	var v := _col(110, _hh() * .12); _head(v, "A short rest"); var c: Contest = main.contest
	if c: v.add_child(Ui.label(c.LEVELS[c.level] + ", " + c.K.name, 26, Ui.AMBER)); v.add_child(Ui.gap(14)); _b(v, "Carry on", close, 38); _b(v, "Start this class again", func(): var k = c.kind; var l = c.level; var pr = c.practice; close(); c.leave(true); main.life.enter(k, l, pr)); _b(v, "Leave the class", func(): close(); c.leave())
	else:
		v.add_child(Ui.label(main.goal_text(), 26, Ui.AMBER)); v.add_child(Ui.gap(14)); _b(v, "Carry on", close, 38); _b(v, "Map", open.bind("map")); _b(v, "Horses and rosettes", open.bind("book")); if Game.S.dog.name != "": _b(v, Game.S.dog.name, open.bind("dog")); _b(v, "Take a photo", main.photo.bind(true))
	_b(v, "Options", open.bind("options")); _b(v, "Leave to title", func(): Game.save_game(); main.restart()); _b(v, "Quit the game", main.quit); _update_line(v)

## one more line under the others, only while there is something new
func _update_line(v: Container) -> void:
	var u = Updates; if not u.state in [u.FOUND, u.LOADING, u.READY, u.STUCK]: return
	v.add_child(Ui.gap(10)); var b := Ui.button("Update to %s" % u.new_.version, open.bind("update"), 30); b.add_theme_color_override("font_color", Ui.AMBER); b.set_meta("n", 90); v.add_child(b)

func _p_trouble() -> void:
	var v := _col(110, _hh() * .2, 860); _head(v, "Sorry about last time")
	v.add_child(Ui.label("The game did not close in the usual way. Your story is kept.\n\nA small file, trouble.txt, says what it was doing.\nSend it to whoever gave you the game, and it can be repaired.\nYour name is not in it, and it never goes anywhere by itself.", 27, Color(Ui.PALE, .88))); v.add_child(Ui.gap(22))
	if Trouble.early >= 2: v.add_child(Ui.label("It had trouble starting, so it now uses the lightest picture.\nOptions, Picture has the others.", 26, Ui.AMBER)); v.add_child(Ui.gap(14))
	_b(v, "Open the folder", func(): Trouble.found = false; if main.trouble: main.trouble.show_folder(), 34); _b(v, "Not now", func(): Trouble.found = false; back())

func _p_update() -> void:
	if is_instance_valid(Updates.toast): Updates.toast.queue_free()
	var u = Updates; var nw: String = u.new_.get("version", ""); var mb := " (%d MB)" % roundi(u.new_.get("size", 0) / 1048576.0)
	var v := _col(110, _hh() * .13, 900); _head(v, "Foalsong %s" % nw if nw != "" else "Up to date")
	if nw == "" or u.state == u.NONE: _b(v, "Back", back); return
	if u.missed(): v.add_child(Ui.label("The last try did not go in. Nothing is lost, and you can try again.", 26, Ui.AMBER)); v.add_child(Ui.gap(12))
	for s in u.new_.notes: v.add_child(Ui.label("·  " + s, 27, Color(Ui.PALE, .88)))
	v.add_child(Ui.gap(22))
	if u.by_hand: _b(v, "Open the download page", func(): OS.shell_open(u.HOME + "/latest"), 36); _b(v, "Back", back); return
	match u.state:
		u.FOUND:
			_say(_b(v, "Update now" + mb, u.begin.bind("now"), 36), "The game closes, updates and opens again. Your story is kept.")
			_say(_b(v, "Update when I close the game" + mb, func(): u.begin("close"); back()), "It is fetched while you play and goes in after you leave. Your story is kept.")
			_say(_b(v, "Not now", func(): u.later(); back()), "Your version goes on working. The choice stays in this menu.")
		u.LOADING:
			var l := Ui.label("", 27, Ui.PALE); var bar := ColorRect.new(); bar.color = Color(Ui.PALE, .14); bar.custom_minimum_size = Vector2(620, 6); bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; var k := ColorRect.new(); k.color = Ui.AMBER; k.size = Vector2(0, 6); bar.add_child(k)
			v.add_child(l); v.add_child(Ui.gap(8)); v.add_child(bar); v.add_child(Ui.gap(20))
			var show_ := func(): k.size.x = 620.0 * u.share(); l.text = "Fetching the update: %d%%" % int(u.share() * 100.0) + ("" if u.plan == "now" else ".  You can go on playing.")
			show_.call(); var t := Timer.new(); t.wait_time = .1; t.autostart = true; t.timeout.connect(show_); bar.add_child(t)
			if u.plan == "now": _say(_b(v, "Go on playing, update when I close the game", func(): u.begin("close"); back(), 32), "Going back does the same.")
			else: _say(_b(v, "Update now, as soon as it is here", u.begin.bind("now"), 32), "The game closes, updates and opens again. Your story is kept."); _b(v, "Back", back)
			_b(v, "Stop", func(): u.later(); back())
		u.READY:
			v.add_child(Ui.label("It is here, and goes in when you close the game.", 27, Ui.PALE)); v.add_child(Ui.gap(10))
			_say(_b(v, "Back", back, 34), ""); _say(_b(v, "Update now", u.begin.bind("now")), "The game closes, updates and opens again. Your story is kept.")
		u.STUCK:
			v.add_child(Ui.label(u.last_fail + " What has arrived is kept.", 27, Ui.PALE)); v.add_child(Ui.gap(10))
			_b(v, "Try again", func(): u.begin(u.plan if u.plan != "" else "now"), 36); _b(v, "Open the download page", func(): OS.shell_open(u.HOME + "/latest")); _b(v, "Not now", func(): u.later(); back())

## the speed test: what it is, then only a thin bar while it runs, then what came out
func _p_bench() -> void:
	if main.bench:
		var w := _col(110, _hh() - 210, 620); var l := Ui.label("Speed test", 27, Ui.PALE); var bar := ColorRect.new(); bar.color = Color(Ui.PALE, .14); bar.custom_minimum_size = Vector2(620, 6); bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; var k := ColorRect.new(); k.color = Ui.AMBER; k.size = Vector2(0, 6); bar.add_child(k)
		w.add_child(l); w.add_child(Ui.gap(8)); w.add_child(bar); w.add_child(Ui.gap(8)); _b(w, "Stop", back, 26)
		var t := Timer.new(); t.wait_time = .5; t.autostart = true; t.timeout.connect(func(): if main.bench: k.size.x = 620.0 * main.bench.done); bar.add_child(t); return
	var v := _col(110, _hh() * .13, 900); _head(v, "Speed test"); var go := func(): main.speed_test()
	if main.benched.is_empty():
		var tx := Ui.label("Four views in all four qualities. It takes about a minute and a half. Leave the game alone meanwhile.", 27, Color(Ui.PALE, .88)); tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; tx.custom_minimum_size.x = 860; v.add_child(tx); v.add_child(Ui.gap(22)); _b(v, "Start", go, 36); _b(v, "Back", back); return
	for r in main.benched: _info(v, r[0] + (" (chosen now)" if r[0] == Gfx.NAMES[main.gfx.level] else ""), "%d pictures a second, slowest 1 in 100: %d" % [r[1], roundi(1000.0 / maxf(r[2], .01))], true)
	v.add_child(Ui.gap(16)); _say(_b(v, "Open the folder with the report", main.gauge.show_folder, 32), "The file speed_test.txt says it all in full. Send it along with what you think of the game: it is never sent by itself."); _b(v, "Once more", go, 28); _b(v, "Back", back, 28)

func _p_credits() -> void:
	var v := _col(110, 90, 1300); _head(v, "Credits"); var s := _scroll(v, _hh() - 480)
	for l in Words.CREDITS: _info(s, l[0], l[1], true)
	v.add_child(Ui.gap(20)); _b(v, "Back", back)

func _info(v: Container, a: String, b: String, on: bool) -> void:
	var r := Button.new(); r.set_meta("n", n_); n_ += 1; r.custom_minimum_size.y = Ui.size(44); r.focus_mode = Control.FOCUS_ALL; r.alignment = HORIZONTAL_ALIGNMENT_LEFT; r.text = a; r.add_theme_font_size_override("font_size", Ui.size(24)); r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if b == "" else TextServer.AUTOWRAP_OFF
	if not on: r.add_theme_color_override("font_color", Color(Ui.PALE, .35)); r.add_theme_color_override("font_focus_color", Color(Ui.PALE, .5))
	r.mouse_entered.connect(r.grab_focus); v.add_child(r)
	if b != "": var l := Ui.label(b, 24, Color(Ui.AMBER if on else Ui.PALE, .9 if on else .4)); l.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE); l.offset_right = -24; l.grow_horizontal = Control.GROW_DIRECTION_BEGIN; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; r.add_child(l)

# --- options --------------------------------------------------------------------------
func _pick(v: Container, name_: String, k: String, vals: Array, names: Array, done := Callable()) -> void:
	keys_.append(k); _row(v, name_, func(): var i := vals.find(Game.set_[k]); return names[i] if i >= 0 else str(Game.set_[k]), func(d): var i := maxi(0, vals.find(Game.set_[k])); Game.set_[k] = vals[posmod(i + d, vals.size())]; if done.is_valid(): done.call())
func _slide(v: Container, name_: String, k: String, lo: float, hi: float, st: float, done := Callable(), say := "%") -> void:
	keys_.append(k); _row(v, name_, func(): return [clampf((Game.set_[k] - lo) / (hi - lo), 0, 1), ("%d" % roundi(Game.set_[k] * (100.0 if say == "%" else 1.0))) + say], func(d): Game.set_[k] = clampf(snappedf(Game.set_[k] + d * st, st), lo, hi); if done.is_valid(): done.call())
func _row(v: Container, name_: String, show_: Callable, ch: Callable) -> void: var r := Ui.Row.new(name_, show_, ch); r.set_meta("n", n_); n_ += 1; r.custom_minimum_size.y = Ui.size(48); v.add_child(r); _say(r, Words.TIPS.get(keys_.back() if keys_.size() else "", ""))
func _say(b: Control, t: String) -> void: b.focus_entered.connect(func(): tip.text = t)
func _apply_all() -> void: root.theme = Ui.theme(); main.gfx.set_quality(Game.set_.quality); main.apply_play(); Sound.volumes()

func _p_options() -> void:
	var v := _col(110, 100, 860); _head(v, "Options"); _tabs(v); var s := _scroll(v, _hh() - 300 - Ui.size(160)); var on := [true, false]; var yn := ["On", "Off"]; var g: Gfx = main.gfx
	match tab:
		0:
			_pick(s, "Quality", "quality", [-1, 0, 1, 2, 3], ["Automatic", "Low", "Medium", "High", "Ultra"], func(): g.set_quality(Game.set_.quality))
			_pick(s, "3D resolution", "scale", [-1.0, .5, .6, .67, .77, .88, 1.0], ["Automatic", "50%", "60%", "67%", "77%", "88%", "100%"], g.apply)
			_pick(s, "Window", "window", [0, 2, 1], ["Borderless", "Exclusive", "Window"], g.apply); _pick(s, "V-Sync", "vsync", [1, 0], yn, g.apply); _pick(s, "Frame rate limit", "fps", [0, 30, 40, 60, 90, 120, 144, 165, 240], ["No limit", "30", "40", "60", "90", "120", "144", "165", "240"], g.apply)
			_slide(s, "Field of view", "fov", 56, 110, 2, main.apply_play, "°"); _slide(s, "Brightness", "bright", .7, 1.4, .05, main.apply_play); _pick(s, "Show the frame rate", "timer", on, yn)
			_say(_b(s, "Speed report", main.gauge.show_folder, 26), "Opens the folder with speed.txt: how smoothly the game ran here, and where it did not. It is never sent anywhere.")
			var bt := _b(s, "Speed test", open.bind("bench"), 26); bt.disabled = main.phase != "title"; _say(bt, "A minute and a half of the same views for everybody, in every quality. It shows what this computer can do.")
			if bt.disabled: bt.text = "Speed test (from the first screen)"
		1:
			for k in [["Everything", "master"], ["Music", "music"], ["Effects", "effects"], ["Birds, wind and rain", "nature"]]: _slide(s, k[0], k[1], 0, 1, .05, Sound.volumes)
			_pick(s, "Sound when the game is behind another window", "back_sound", on, yn)
		2:
			_slide(s, "Mouse speed", "sens", .2, 3, .1, main.apply_play); _slide(s, "Stick speed", "pad_sens", .3, 2.5, .1, main.apply_play); _pick(s, "Invert camera up and down", "invert", on, yn, main.apply_play); _pick(s, "Invert camera left and right", "invert_x", on, yn, main.apply_play)
			_slide(s, "How sharply the horse turns", "steer", .5, 2, .1, main.apply_play); _slide(s, "Camera follows by itself", "assist", 0, 1.5, .25, main.apply_play); _pick(s, "The horse jumps by itself", "auto_jump", on, yn); _pick(s, "Gold line before a fence", "level_help", [1.0, 0.0], yn); _pick(s, "Length of a day", "day_len", [.5, 1.0, 2.0, 3.0], ["Short", "Normal", "Long", "Very long"]); _pick(s, "New versions", "updates", ["ask", "auto", "off"], ["Tell me", "Update by itself", "Do not look"]); _pick(s, "Hints and marks", "hints", on, yn)
		3:
			_pick(s, "Size of the letters", "text", [.85, 1.0, 1.2, 1.4], ["Small", "Normal", "Large", "Very large"], func(): root.theme = Ui.theme(); _keep(); _build.call_deferred()); _pick(s, "Dark panel behind words", "contrast", on, yn)
			_slide(s, "Camera shake", "shake", 0, 1, .1, main.apply_play); _slide(s, "Speed widens the view", "rush", 0, 1, .1, main.apply_play); _slide(s, "Rumble", "rumble", 0, 1, .1, func(): ctl.rumble(.6, .6, .15))
		4:
			var how := "Choose one, then press its new button. If another move had it, the two swap." if ctl.pad else "Choose one, then press its new key or mouse button. If another move had it, the two swap."
			if ctl.pad: var pv := PadView.new(ctl); body.add_child(pv); pv.position = Vector2(1030, 210); pv.size = Vector2(root.size.x - 1110, 560)
			for a in ctl.LABELS:
				var p := ctl.pad
				if p and ctl.code(a, 2) < 0: continue
				var b := _b(s, ctl.LABELS[a], func(): pass, 26); _say(b, how); var c: int = ctl.code(a, 2 if p else 0); var k2: int = 0 if p else ctl.code(a, 1); var l := Ui.label(ctl.pad_name(c) + (" press" if c in [JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK] and ctl.kind != "ps" else "") if p else ctl.key_name(c) + ("  or  " + ctl.key_name(k2) if k2 else ""), 24, Ui.AMBER); l.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE); l.offset_right = -24; l.grow_horizontal = Control.GROW_DIRECTION_BEGIN; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; b.add_child(l)
				b.pressed.connect(func(): l.text = ("press a button   (%s: leave it)" % ctl.pad_name(JOY_BUTTON_START)) if p else "press a key   (Esc: leave it)"; _wait_catch(a, p))
			_b(s, "Reset all keys and buttons", func(): ctl.reset_binds(); _build(), 26)
	if tab < 4: _say(_b(s, "Reset this page", _reset.bind(keys_.duplicate()), 26), "")

func _reset(ks: Array) -> void:
	for k in ks: Game.set_[k] = Game.first_[k]
	_apply_all(); _build()

func _wait_catch(a: String, p: bool) -> void:
	await get_tree().create_timer(.25, true).timeout
	if page == "options" and tab == 4 and ctl.catching == "": _keep(); ctl.catching_pad = p; ctl.catching = a   # still on this page?

# --- the map ---------------------------------------------------------------------------
func _p_map() -> void: body.add_child(MapView.new(self))




# --- she herself -----------------------------------------------------------------------
## the camera and the light for a page that shows somebody
func show_page(p: String) -> void:
	if main.phase in ["load", "title"]: return
	var L: Life = main.life; L.paused_time = p != ""; if p != "you" and main.pl.who.look.hat != Game.S.rider.hat: main.pl.who.setup(Game.S.rider)
	if not p in ["you", "name"]: L.turn = 0.0; L.nearer = 0.0; main.pl.who.anim.calm = 0.0; main.pl.who.anim.smile = .25; if main.pl.who.get_parent() == main.pl: main.pl.who.rotation.y = 0.0
	if p == "you": tab = remember.get("you_tab", 0); _dress()
	if p in ["you", "tack", "name", "foals", "dog"]: main.pl.settle()
	if p == "name" and naming.is_empty() and main.phase != "make": p = "you"
	if p in ["you", "name"] and (main.phase == "make" or p == "you"):
		main.cam.held = L.mirror
		if main.phase == "play" and main.pl.steed: L.home(main.pl.steed)
		if main.phase == "play" and main.pl.mode == "foot": var q: Vector3 = w_at(-26.4, -13.4); main.pl.put(q, 0.0); main.pl.frozen = true
	elif p == "foals": main.cam.held = L.foal_view
	elif p == "dog": main.cam.held = L.dog_view
	elif p == "tack": L.bring_out(); main.cam.held = L.horse_view
	elif p == "name":
		if naming.get("dog", false): main.cam.held = L.dog_view
		elif L.foals.size() and main.here == "stud": main.cam.held = L.foal_view
		else:
			var hs: Steed = L.herd.get(int(naming.get("id", -1)))
			if hs and hs.busy == "stall": L.bring_out(hs.id)
			main.cam.held = L.horse_view
	elif main.phase == "play" and not L.taken and not main.contest: if main.cam.held.is_valid(): main.cam.held = Callable(); main.pl.frozen = false; main.cam.snap(); L.put_back()
func w_at(x: float, z: float) -> Vector3: return Game.world.places.at(x, z)
func _choose(v: Container, name_: String, vals: Array, names: Array, get_: Callable, set_: Callable, say := "") -> Ui.Row:
	var r := Ui.Row.new(name_, func(): var i := vals.find(get_.call()); return names[i] if i >= 0 else str(get_.call()), func(d): var i := maxi(0, vals.find(get_.call())); set_.call(vals[posmod(i + d, vals.size())])); r.set_meta("n", n_); n_ += 1; r.custom_minimum_size.y = Ui.size(46); v.add_child(r); _say(r, say); return r
func _amount(v: Container, name_: String, get_: Callable, set_: Callable, lo := -1.0, hi := 1.0, st := .1) -> void:
	var r := Ui.Row.new(name_, func(): return [clampf((get_.call() - lo) / (hi - lo), 0, 1), ""], func(d): set_.call(clampf(snappedf(get_.call() + d * st, .01), lo, hi))); r.set_meta("n", n_); n_ += 1; r.custom_minimum_size.y = Ui.size(46); v.add_child(r)
func rider(k: String, val: Variant) -> void: Game.S.rider[k] = val; Game.dirty = true; _dress()
func shape(k: String, val: float) -> void: Game.S.rider.shapes[k] = val; Game.dirty = true; _dress()
## as she is; but nobody chooses a face or hair from under a hat
func _dress() -> void:
	var l: Dictionary = Game.S.rider; if page == "you" and tab < 4 and l.hat != "none": l = l.duplicate(); l.hat = "none"
	main.pl.who.setup(l)
func _ready_face() -> String:
	for k in Person.READY: if Person.READY[k].shapes == Game.S.rider.shapes: return k
	return ""
func _take_face(k: String) -> void:
	var R: Dictionary = Game.S.rider; var q: Dictionary = Person.READY[k]; for a in q: R[a] = q[a].duplicate() if q[a] is Dictionary else q[a]
	R.tone = 1.0; R.brow = ""; R.ends = ""; Game.dirty = true; _dress()
const FEATURES := {"Shape": {"face_width": "Width", "face_length": "Length", "roundness": "Roundness", "cheekbones": "Cheekbones", "cheeks": "Cheeks", "jaw": "Jaw", "chin": "Chin", "ears": "Ears"}, "Eyes": {"eye_size": "Size", "eye_tilt": "Tilt", "eye_apart": "Apart", "asian": "Fold of the lids", "brow_height": "Brows, higher"}, "Nose": {"nose_width": "Width", "nose_length": "Length", "nose_tip": "Tip, turned up", "nose_bridge": "Bridge"}, "Mouth": {"mouth_width": "Width", "lips": "Fuller lips", "african": "Fuller nose and mouth"}}
func _r(v: Container, name_: String, k: String, vals: Array, names: Array) -> void: _choose(v, name_, vals, names, func(): return Game.S.rider[k], func(x): rider(k, x))
func _colours(v: Container, name_: String, k: String, l := Words.COLOURS) -> void: var x := _choose(v, name_, l.map(func(q): return q[1]), l.map(func(q): return q[0]), func(): return Game.S.rider[k], func(c): rider(k, c)); x.dot = func(): return Color(Game.S.rider[k]) if Game.S.rider[k] != "" else null
func have(t: Dictionary, pre: String) -> Array: return t.keys().filter(func(k): return t[k] != "" and (not Words.PRICE.has(pre + k) or Game.owns(pre + k)))
func _p_you() -> void:
	var v := _col(110, 90, 740); _head(v, "Who are you?" if main.phase == "make" else "Wardrobe"); _tabs(v); var s := _scroll(v, _hh() - 470 - Ui.size(60)); var R: Dictionary = Game.S.rider; close_up = 1.0 if tab in [1, 2, 3] else .55 if tab == 0 else 0.0
	match tab:
		0:
			var fs := Person.READY.keys(); _choose(s, "Begin with", fs, fs, func(): var k := _ready_face(); return k if k != "" else "Your own", _take_face, "Eight faces to begin with. Everything can be changed afterwards.")
			_r(s, "Skin", "skin", Person.SKINS.keys().filter(func(k): return Person.SKINS[k] != ""), Person.SKINS.values().filter(func(k): return k != "")); _amount(s, "Lighter, darker", func(): return R.tone, func(x): rider("tone", x), .7, 1.15, .05); _r(s, "Eyes", "eye", Person.EYES, ["Brown", "Light brown", "Green", "Sea green", "Blue", "Light blue", "Deep blue", "Grey", "Ice"]); _amount(s, "Freckles", func(): return R.freckles, func(x): rider("freckles", x), 0.0, 1.0)
			_amount(s, "Height", func(): return R.height, func(x): rider("height", x), .92, 1.08, .02); _amount(s, "Build", func(): return R.shapes.get("weight", 0.0), func(x): shape("weight", x)); _amount(s, "Strong", func(): return R.shapes.get("muscle", 0.0), func(x): shape("muscle", x))
		1:
			for g in FEATURES: var hd := Ui.label(g, 24, Ui.AMBER, 1); s.add_child(hd); for k in FEATURES[g]: _amount(s, "   " + FEATURES[g][k], func(): return R.shapes.get(k, 0.0), func(x): shape(k, x), 0.0 if k in ["asian", "african"] else -1.0)
			_b(s, "An even face again", func(): R.shapes = {"weight": R.shapes.get("weight", 0.0), "muscle": R.shapes.get("muscle", 0.0)}; Game.dirty = true; _dress(); _again(), 26)
		2:
			_amount(s, "Lipstick", func(): return R.lips, func(x): rider("lips", x), 0.0, 1.0); _colours(s, "   Colour", "lip", Words.LIPS); _amount(s, "Eyeshadow", func(): return R.lids, func(x): rider("lids", x), 0.0, 1.0); _colours(s, "   Colour", "lid", Words.LIDS); _amount(s, "Blush", func(): return R.blush, func(x): rider("blush", x), 0.0, 1.0)
			_b(s, "Nothing at all", func(): R.lips = 0.0; R.lids = 0.0; R.blush = 0.0; Game.dirty = true; _dress(); _again(), 26)
		3: _r(s, "Hair", "hair", Person.HAIRS.keys(), Person.HAIRS.values()); _colours(s, "Colour", "hair_col", Words.HAIR); _colours(s, "Ends", "ends", [["The same", ""]] + Words.HAIR.slice(8) + Words.COLOURS); _colours(s, "Brows", "brow", [["Like the hair", ""]] + Words.HAIR.slice(0, 8))
		4:
			for q in [["Hat", "hat", Person.HATS, "hat_"], ["Top", "top", Person.TOPS, "top_"], ["Bottoms", "bottom", Person.BOTTOMS, "bottom_"], ["Boots", "boots", Person.BOOTS, "boots_"]]: var l := have(q[2], q[3]); _r(s, q[0], q[1], l, l.map(func(k): return q[2][k]))
			_r(s, "Gloves", "gloves", [false, true], ["No", "Yes"]); _r(s, "Pattern", "top_kind", [0, 1, 2, 3, 4, 5, 6], ["Plain", "Checks", "Stripes", "Hoops", "Diamonds", "Dots", "Sash"]); if main.phase == "play": _say(_b(s, "More in the catalogue", open.bind("shop"), 26), "")
		5: _colours(s, "Top", "top_col"); _colours(s, "Pattern", "top_col2"); _colours(s, "Bottoms", "bottom_col"); _colours(s, "Boots", "boots_col"); _colours(s, "Hat", "hat_col"); _colours(s, "Gloves", "gloves_col")
	v.add_child(Ui.gap(8)); _b(v, "Done" if main.phase == "make" else "Back", back, 32)
	if main.phase == "make": _b(v, "Surprise me", _dice, 26)
func _dice() -> void:
	var R: Dictionary = Game.S.rider; var pick := func(a: Array): return a[randi() % a.size()]
	_take_face(pick.call(Person.READY.keys()))
	for k in Person.FACE: if not k in ["asian", "african", "weight", "muscle"]: R.shapes[k] = clampf(snappedf(float(R.shapes.get(k, 0.0)) + randf_range(-.3, .3), .1), -1, 1)
	R.hair = pick.call(Person.HAIRS.keys().slice(0, 8)); R.hair_col = pick.call(Words.HAIR.slice(0, 9))[1]; R.eye = pick.call(Person.EYES); R.top = pick.call(["tshirt", "shirt", "polo"]); R.top_col = pick.call(Words.COLOURS)[1]; R.top_col2 = pick.call(Words.COLOURS)[1]; R.top_kind = randi() % 4; rider("bottom", "jeans"); _again()
func _made() -> void: naming = {}; stack.clear(); page = ""; open("name")

# --- a name, letter by letter or from the keyboard ---------------------------------------------
var typed := ""
var shown: Label
var done_b: Button
func _p_name() -> void:
	var her := naming.is_empty(); if not has_meta("typing"): typed = Game.S.name if her else str(naming.get("name", "")); set_meta("typing", true)
	var v := _col(110, _hh() * .14, 820); _head(v, "What is your name?" if her else "What is it called?"); shown = Ui.label(typed + "_", 64, Ui.GOLD, 1); v.add_child(shown); v.add_child(Ui.gap(18)); var g := GridContainer.new(); g.columns = 9; g.add_theme_constant_override("h_separation", 6); g.add_theme_constant_override("v_separation", 6); v.add_child(g)
	for c in "ABCDEFGHIJKLMNOPQRSTUVWXYZ-": var b := Ui.button(c, func(): _letter(c if typed == "" or typed.ends_with(" ") or typed.ends_with("-") else c.to_lower()), 30); b.alignment = HORIZONTAL_ALIGNMENT_CENTER; b.custom_minimum_size = Vector2(78, 58); b.set_meta("n", n_); n_ += 1; g.add_child(b)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); v.add_child(Ui.gap(8)); v.add_child(h); _b(h, "Space", _letter.bind(" "), 28); _b(h, "Erase", _letter.bind(""), 28); _b(h, "Suggest one", _suggest, 28); var d := _b(h, "Done", _named, 34); d.add_theme_color_override("font_color", Ui.GOLD); done_b = d
func _letter(c: String) -> void: typed = typed.left(-1) if c == "" else (typed + c).left(16); shown.text = typed + "_"; Sound.play("ui_move")
func _suggest() -> void: typed = Words.GIRLS[randi() % Words.GIRLS.size()] if naming.is_empty() else (Words.DOGS if naming.get("dog", false) else Words.HORSES)[randi() % 10]; shown.text = typed + "_"; Sound.play("ui_move")
func _named() -> void:
	if main.phase == "play" and naming.get("dog", false):
		var tt := typed.strip_edges(); if tt == "": _suggest(); return
		else: remove_meta("typing"); Sound.play("ui_ok"); naming = {}; Game.S.dog.name = tt; Game.dirty = true; close(); main.tale.dog_named(); return
	var t := typed.strip_edges(); if t == "": _suggest(); return
	remove_meta("typing"); Sound.play("ui_ok")
	if naming.is_empty(): Game.S.name = t; Game.dirty = true; if main.phase == "make": close(); main.hud.fade(1.0, .5).finished.connect(main.start); return
	naming.name = t; Game.dirty = true; var q := naming; naming = {}; close(); main.life.named(q)

# --- horses for sale ----------------------------------------------------------------------------
func _turn(d: int) -> void: remember.foal = posmod(int(remember.get("foal", 0)) + d, main.life.foals.size()); Sound.play("ui_move"); _build()
func bars(v: Container, st: Array, skill := {}) -> void:
	var ks := ["speed", "jump", "agility", "stamina", "manners"]
	for i in 5: var h := HBoxContainer.new(); var l := Ui.label(ks[i].capitalize(), 24, Ui.DIM); l.custom_minimum_size.x = 150; h.add_child(l); var b := Bar.new(); b.a = st[i] / 10.0; b.b = skill.get(ks[i], 0.0) / 100.0; h.add_child(b); v.add_child(h)
class Bar extends Control:
	var a := 0.0
	var b := 0.0
	func _init() -> void: custom_minimum_size = Vector2(300, 30); mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void: draw_style_box(Ui.box(Color(1, 1, 1, .14), 0, 5), Rect2(0, 8, 300, 12)); draw_style_box(Ui.box(Ui.AMBER, 0, 5), Rect2(0, 8, 300 * a * .7, 12)); if b > 0.01: draw_style_box(Ui.box(Ui.GOLD, 0, 5), Rect2(300 * a * .7 - 4, 8, 300 * b * .3 + 4, 12))
func _p_foals() -> void:
	var L: Life = main.life; if L.foals.is_empty(): L.make_foals()
	var i: int = clampi(remember.get("foal", 0), 0, L.foals.size() - 1); var f: Array = L.foals[i]; var k: Dictionary = f[0].h.look; var b: Dictionary = Coats.kind(k); var price: int = f[2]; var free: bool = main.tale.n <= 5
	var v := _col(110, _hh() * .10, 640); _head(v, "A little one like this" if k.age < .5 else "Ready to ride"); v.add_child(Ui.label(b.name, 40, Ui.AMBER, 1)); v.add_child(Ui.label("%s%s, %s" % [Coats.NAMES.get(k.coat, ""), "" if k.patch == 0 else " " + Coats.PATCHES[k.patch].to_lower(), ("a few weeks old" + (". Born dark, it turns grey as it grows" if k.coat in ["grey", "steel", "fleabitten"] else "")) if k.age < .5 else "grown"], 26, Ui.PALE)); v.add_child(Ui.gap(8)); var t := Ui.label(b.say, 26, Ui.DIM); t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; t.custom_minimum_size.x = 600; v.add_child(t); v.add_child(Ui.gap(10)); bars(v, b.stats); v.add_child(Ui.gap(14))
	var ok: bool = (free and k.age < .5) or (not free and Game.S.coins >= price and Game.S.horses.size() < 10); var buy := _b(v, "This one" if free and k.age < .5 else "Take it home, %d coins" % price, func(): L.adopt(i, 0 if free else price), 36); buy.disabled = not ok; buy.focus_mode = Control.FOCUS_ALL if ok else Control.FOCUS_NONE
	if not free: v.add_child(Ui.label("You have %d coins%s" % [Game.S.coins, "" if Game.S.horses.size() < 10 else ". The barn is full."], 24, Ui.GOLD))
	_b(v, "The next one", _turn.bind(1)); _b(v, "The one before", _turn.bind(-1)); _b(v, "Not yet", back)

## two of them, and a foal in four nights
func _p_pair() -> void:
	var L: Life = main.life; var v := _col(110, _hh() * .10, 760); _head(v, "A foal of your own"); var hs: Array = Game.S.horses.filter(func(q): return q.look.age >= 1.0); var t := Ui.label("It takes four nights. The coat, the legs and the temper come from both, and nobody knows which until morning.", 26, Ui.DIM); t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; t.custom_minimum_size.x = 720; v.add_child(t); v.add_child(Ui.gap(12))
	if hs.is_empty(): v.add_child(Ui.label("None of your horses is fully grown yet.", 28, Ui.AMBER)); _b(v, "Back", back); return
	var ot := L.sires(); var a: int = clampi(remember.get("pa", 0), 0, hs.size() - 1); var ps := hs.filter(func(q): return q != hs[a]) + ot; var b: int = clampi(remember.get("pb", 0), 0, ps.size() - 1); var price: int = 300 if ps[b].get("id", 0) > 0 else 650
	_choose(v, "One of yours", range(hs.size()), hs.map(func(q): return q.name), func(): return a, func(i): remember.pa = i; _keep(); _build.call_deferred()); v.add_child(Ui.label(_looks(hs[a].look), 24, Ui.DIM)); _choose(v, "And", range(ps.size()), ps.map(func(q): return q.name), func(): return b, func(i): remember.pb = i; _keep(); _build.call_deferred()); v.add_child(Ui.label(_looks(ps[b].look) + ("" if ps[b].get("id", 0) > 0 else ", of Willowmere"), 24, Ui.DIM)); v.add_child(Ui.gap(12))
	var st := []; for i in 5: st.append((Coats.kind(hs[a].look).stats[i] + Coats.kind(ps[b].look).stats[i]) * .5)
	bars(v, st); v.add_child(Ui.gap(14)); var full: bool = Game.S.horses.size() >= 10; var ok: bool = Game.S.coins >= price and not full; var go := _b(v, "Yes, these two   (%d coins)" % price, func(): L.expect(hs[a], ps[b], price), 36); go.disabled = not ok; go.focus_mode = Control.FOCUS_ALL if ok else Control.FOCUS_NONE; v.add_child(Ui.label("The barn is full." if full else "You have %d coins" % Game.S.coins, 24, Ui.GOLD)); _b(v, "Not now", back)
func _looks(k: Dictionary) -> String: return "%s, %s%s" % [Coats.kind(k).name, Coats.NAMES.get(k.coat, "").to_lower(), "" if k.patch == 0 else " " + Coats.PATCHES[k.patch].to_lower()]
# --- the dog --------------------------------------------------------------------------------------
func _p_dog() -> void:
	var g: Dictionary = Game.S.dog; var dg: Dog = main.life.dog; var v := _col(110, _hh() * .16, 720); _head(v, g.name); v.add_child(Ui.label("Friendship %d of 100" % int(g.bond), 26, Ui.AMBER)); v.add_child(Ui.gap(10)); var cs := DogBody.COATS.keys(); _choose(v, "Coat", cs, cs, func(): return g.coat, func(x): g.coat = x; Game.dirty = true; dg.dress()); _choose(v, "Collar", Words.COLOURS.map(func(q): return q[1]), Words.COLOURS.map(func(q): return q[0]), func(): return g.collar, func(x): g.collar = x; Game.dirty = true; dg.dress())
	_choose(v, "Comes along", [true, false], ["Everywhere", "Stays at home"], func(): return g.along, func(x): g.along = x; Game.dirty = true); _b(v, "Another name", func(): naming = {"dog": true, "name": g.name}; open("name")); _b(v, "Back", back)
# --- the show office -------------------------------------------------------------------------------
class Dots extends Control:
	var m: Array
	func _init(x: Array) -> void: m = x; custom_minimum_size = Vector2(170, 30); mouse_filter = Control.MOUSE_FILTER_IGNORE; set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT); offset_left = -190; offset_top = -15
	func _draw() -> void: for i in 5: var c := Vector2(16 + i * 32, 15); draw_circle(c, 11, [Color(1, 1, 1, .15), Color(.76, .48, .28), Color(.80, .83, .88), Ui.GOLD][m[i]]); if m[i]: draw_circle(c, 6.5, [Color.WHITE, Color(.88, .62, .42), Color(.95, .96, 1), Color(1, .92, .66)][m[i]])
const OPEN := {"jump": 0, "barrels": 0, "hand": 0, "trail": 0, "race": 1, "poles": 1, "dressage": 2, "cross": 2, "flags": 3, "rings": 3, "chase": 4, "reining": 5, "archery": 6, "high": 7, "endurance": 8}
func _p_classes() -> void:
	var v := _col(110, 84, 860); _head(v, "Today's classes"); v.add_child(Ui.label("%d rosettes, %d of them gold" % [Game.rosettes(), Game.golds()], 26, Ui.AMBER)); v.add_child(Ui.gap(6)); var s := _scroll(v, _hh() - 500)
	for k in OPEN: var ok: bool = Game.rosettes() >= OPEN[k]; var b := _b(s, Contest.KINDS[k].name if ok else "%s   (at %d rosettes)" % [Contest.KINDS[k].name, OPEN[k]], func(): remember.kind = k; remember["class0"] = 0; open("class"), 30); b.disabled = not ok; b.focus_mode = Control.FOCUS_ALL if ok else Control.FOCUS_NONE; _say(b, Contest.KINDS[k].say); if ok: b.add_child(Dots.new(Game.S.medals.get(k, [0, 0, 0, 0, 0])))
	v.add_child(Ui.gap(8)); _b(v, "Back", back, 28)
func riders(k: String) -> Array: return Game.S.horses.filter(func(q): return k == "hand" or q.look.age >= .68)
func _p_class() -> void:
	var k: String = remember.get("kind", "jump"); var K: Dictionary = Contest.KINDS[k]; var v := _col(110, 84, 760); _head(v, K.name); var t := Ui.label(K.say, 27, Ui.PALE); t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; t.custom_minimum_size.x = 740; v.add_child(t); v.add_child(Ui.gap(12)); var l := riders(k); if l.is_empty(): _b(v, "Back", back); return
	if not remember.get("mount", {}) in l: remember.mount = Game.horse() if Game.horse() in l else l[-1]
	if k == "hand" and not has_meta("handed"): set_meta("handed", true); for q in l: if q.look.age < .68: remember.mount = q
	if l.size() > 1: _choose(v, "Horse", l, l.map(func(q): return q.name), func(): return remember.mount, func(q): remember.mount = q; _keep(); _build.call_deferred())
	else: v.add_child(Ui.label("With " + l[0].name, 27, Ui.AMBER))
	var q: Dictionary = remember.mount; if q.fit < 25.0: v.add_child(Ui.label("%s is tired. A night's rest would help." % q.name, 25, Ui.GOLD))
	v.add_child(Ui.gap(10))
	for i in 5:
		var ok: bool = i == 0 or Game.medal(k, i - 1) > 0; var fee: int = Contest.FEE[i]; var can: bool = ok and Game.S.coins >= fee; var m = Game.medal(k, i); var b := _b(v, Contest.LEVELS[i], func(): _enter(k, i, q), 34); b.disabled = not can; b.focus_mode = Control.FOCUS_ALL if can else Control.FOCUS_NONE; var bk := "%s%d" % [k, i]; var best: float = Game.S.best.get(bk, -1.0)
		var r := Ui.label("needs a medal below" if not ok else "%s   %d to enter, %d to win" % [["", "bronze", "silver", "gold"][m], fee, Contest.PRIZE[i]], 23, Ui.DIM if m < 3 else Ui.GOLD); r.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE); r.offset_right = -22; r.grow_horizontal = Control.GROW_DIRECTION_BEGIN; r.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; b.add_child(r); _say(b, "Your best: " + _best(k, best) if best >= 0.0 else "")
	v.add_child(Ui.gap(8)); _b(v, "Back", back, 28); var side := _col(1000, 250, 520); side.add_child(Ui.label(q.name, 40, Ui.AMBER, 1)); side.add_child(Ui.label(Coats.kind(q.look).name, 24, Ui.DIM)); side.add_child(Ui.gap(8)); bars(side, Coats.kind(q.look).stats, q.skill)
func _best(k: String, v: float) -> String: return {"low": "%d faults in %s" % [int(v / 1000.0), Ui.clock(fmod(v, 1000.0))], "score": "%.1f" % v}.get(Contest.KINDS[k].sort, Ui.clock(v))
func _enter(k: String, l: int, q: Dictionary) -> void:
	if not Game.pay(Contest.FEE[l]): return
	if k == "hand": main.life.set_meta("foal", q.id)
	else: Game.S.on = Game.S.horses.find(q)
	remove_meta("handed") if has_meta("handed") else null; close(); main.life.enter(k, l, false)
class Rosette extends Control:
	var m := 0
	var t := 0.0
	func _init(x: int) -> void: m = x; custom_minimum_size = Vector2(300, 380); mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(dt: float) -> void: t = minf(1.0, t + dt * 1.8); queue_redraw()
	func _draw() -> void:
		var e := 1.0 + 1.6 * pow(t - 1, 3) + .6 * pow(t - 1, 2); var c := Vector2(150, 140); var col: Color = [Color(.5, .45, .5), Color(.72, .40, .22), Color(.62, .68, .78), Color(.92, .30, .44)][m]; var li := col.lightened(.35); draw_set_transform(c, 0.0, Vector2.ONE * maxf(e, .01))
		for sg in [-1.0, 1.0]: draw_colored_polygon([Vector2(sg * 14 - 20, 60), Vector2(sg * 14 + 20, 60), Vector2(sg * 52 + 18, 222), Vector2(sg * 48, 200), Vector2(sg * 50 - 24, 226)], col if sg < 0 else col.darkened(.16))
		for r in [[118.0, col, 26], [92.0, li, 22]]:
			for i in r[2]: var a: float = TAU * i / r[2]; var b: float = TAU * (i + 1) / r[2]; draw_colored_polygon([Vector2.ZERO, Vector2.from_angle(a) * r[0], Vector2.from_angle((a + b) * .5) * r[0] * 1.08, Vector2.from_angle(b) * r[0]], r[1] if i % 2 == 0 else r[1].darkened(.12))
		draw_circle(Vector2.ZERO, 62, Color(1, .97, .9)); draw_arc(Vector2.ZERO, 56, 0, TAU, 48, Ui.GOLD, 3.0, true); Ui._fonts(); var s: String = ["", "3rd", "2nd", "1st"][m]; draw_string(Ui.f_title, Vector2(-60, 18), s, HORIZONTAL_ALIGNMENT_CENTER, 120, 50, Color(.3, .12, .22))
func _p_result() -> void:
	var c: Contest = main.contest; if c == null: return
	var v := _col(110, _hh() * .10, 720); _head(v, ["Not this time", "Bronze!", "Silver!", "Gold!"][c.medal]); v.add_child(Ui.label(c.LEVELS[c.level] + ", " + c.K.name, 28, Ui.AMBER))
	v.add_child(Ui.gap(8)); for l in c.lines: var h := HBoxContainer.new(); var a := Ui.label(l[0], 28, Ui.DIM); a.custom_minimum_size.x = 260; h.add_child(a); h.add_child(Ui.label(l[1], 28, Ui.PALE)); v.add_child(h)
	if c.best_new: v.add_child(Ui.label("Your best so far", 26, Ui.GOLD))
	v.add_child(Ui.gap(6)); v.add_child(Ui.label("+%d coins" % c.prize, 30, Ui.GOLD)); v.add_child(Ui.gap(16))
	if c.medal > 0 and c.level < 4: var fee: int = Contest.FEE[c.level + 1]; var nb := _b(v, "On to %s   (%d coins)" % [c.LEVELS[c.level + 1], fee], _again_class.bind(c.level + 1), 34); nb.disabled = Game.S.coins < fee; nb.focus_mode = Control.FOCUS_ALL if Game.S.coins >= fee else Control.FOCUS_NONE
	if c.medal == 3 and c.kind != "hand": _b(v, "Lap of honour", func(): close(); c.honour(), 34)
	_b(v, "Once more", _again_class.bind(c.level), 34); _b(v, "Back to the showground", _leave_class, 32)
	if c.medal > 0: var r := Rosette.new(c.medal); body.add_child(r); r.position = Vector2(root.size.x - 620, _hh() * .2); r.scale = Vector2.ONE * 1.35
func _again_class(l: int) -> void:
	var c: Contest = main.contest; var k = c.kind; if l > c.level: Game.pay(Contest.FEE[l])
	close(); c.leave(true); main.life.enter(k, l, false)
func _leave_class() -> void: var c: Contest = main.contest; close(); if c: c.leave(); main.tale.after()

# --- at home -------------------------------------------------------------------------------------------
func _p_house() -> void: var v := _col(110, _hh() * .22); _head(v, "Home"); _say(_b(v, "Go to bed", func(): close(); main.life.sleep(), 38), "Until seven tomorrow. The horses grow while you sleep."); _b(v, "Wardrobe", open.bind("you")); _b(v, "Catalogue", open.bind("shop")); _b(v, "Horses and rosettes", open.bind("book")); _b(v, "Out again", back)
func _p_feed() -> void:
	var v := _col(110, _hh() * .14, 760); _head(v, "Feed room"); var S: Dictionary = Game.S.stock
	for k in ["hay", "oats", "mash", "herbs"]: var n: int = S[k]; var b := _b(v, Life.FEED[k][0], func(): close(); main.life.fetch(k), 34); b.disabled = n <= 0; b.focus_mode = Control.FOCUS_ALL if n > 0 else Control.FOCUS_NONE; var l := Ui.label("%d left" % n, 26, Ui.AMBER); l.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE); l.offset_right = -22; l.grow_horizontal = Control.GROW_DIRECTION_BEGIN; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; b.add_child(l); _say(b, {"hay": "Every day.", "oats": "For hard work.", "mash": "Warm, and good after a long ride.", "herbs": "A treat, and it makes friends."}[k])
	v.add_child(Ui.gap(8)); v.add_child(Ui.label("Carrots %d, apples %d: in your pocket already" % [S.carrot, S.apple], 25, Ui.DIM)); v.add_child(Ui.gap(8)); _b(v, "Order more", func(): remember.shop_tab = 2; open("shop")); _b(v, "Back", back)
func _p_shop() -> void:
	var v := _col(110, 84, 880); _head(v, "Catalogue"); _tabs(v); v.add_child(Ui.label("%d coins" % Game.S.coins, 28, Ui.GOLD)); var s := _scroll(v, _hh() - 560)
	if tab == 2: for k in Life.FEED: var p: int = Life.FEED[k][3]; var b := _b(s, "%s, five of them" % Life.FEED[k][0], func(): if Game.pay(p * 5): Game.S.stock[k] += 5; Sound.play("coins"); _keep(); _build.call_deferred(), 28); _tag(b, "%d" % (p * 5), Game.S.coins >= p * 5); _say(b, "You have %d." % Game.S.stock[k])
	else:
		for k in Words.PRICE:
			var q: Array = Words.PRICE[k]; if q[0] != tab: continue
			var own: bool = Game.owns(k) or k in Game.S.farm; var b := _b(s, q[1], func(): _buy(k, q), 28); _tag(b, "yours" if own else str(q[2]), not own and Game.S.coins >= q[2]); _say(b, q[3])
	v.add_child(Ui.gap(8)); _b(v, "Back", back, 28)
func _tag(b: Button, t: String, ok: bool) -> void: var l := Ui.label(t, 26, Ui.GOLD if ok else Ui.DIM); l.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE); l.offset_right = -22; l.grow_horizontal = Control.GROW_DIRECTION_BEGIN; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; b.add_child(l); if not ok and t != "yours": b.add_theme_color_override("font_color", Color(Ui.PALE, .45))
func _buy(k: String, q: Array) -> void:
	if Game.owns(k) or k in Game.S.farm: return
	if not Game.pay(q[2]): Sound.play("ui_back"); tip.text = "Not enough coins yet."; return
	(Game.S.farm if q[0] == 3 else Game.S.own).append(k); Sound.play("coins"); _keep(); _build.call_deferred()

# --- what the horse wears -----------------------------------------------------------------------------
func _gear(k: String, val: Variant) -> void:
	var L: Life = main.life; var s: Steed = L.out; if s == null: return
	s.D.gear[k] = val; if not s.D.look.has("tack") or s.D.look.tack.saddle == "none": L.tack_up(s)
	s.D.look.tack[k] = val; s.h.look.tack = s.D.look.tack; s.h.tack.wear(s.D.look.tack); Game.dirty = true
func _coat(k: String, val: Variant) -> void: var s: Steed = main.life.out; s.D.look[k] = val; Game.dirty = true; s.h.setup(s.D.look); if s.D.look.age >= .68: s.h.tack.wear(s.D.look.tack)
func _p_tack() -> void:
	var L: Life = main.life; var v := _col(110, 84, 700); _head(v, "Tack room"); _tabs(v); var s := _scroll(v, _hh() - 500); if L.out == null: _b(v, "Back", back); return
	var hs: Array = Game.S.horses; _choose(s, "Horse", range(hs.size()), hs.map(func(q): return q.name), func(): return hs.find(L.out.D), func(i): L.put_back(); L.bring_out(hs[i].id); _keep(); _build.call_deferred()); var D: Dictionary = L.out.D; var grown: bool = D.look.age >= .68
	var g := func(k: String): return D.look.tack.get(k, Tack.fresh()[k]) if D.look.tack.saddle != "none" else Tack.fresh().merged(D.gear, true)[k]
	var c := func(t: String, k: String, l: Array): _choose(s, t, l.map(func(q): return q[1]), l.map(func(q): return q[0]), func(): return g.call(k), func(x): _gear(k, x))
	match tab:
		0:
			if not grown: s.add_child(Ui.label("Too young for a saddle.", 26, Ui.DIM))
			else:
				var sd := ["english"]; if Game.owns("western"): sd.append("western")
				_choose(s, "Saddle", sd, ["English", "Western"], func(): return g.call("saddle"), func(x): _gear("saddle", x)); var lt := ["black", "havana", "chestnut", "tan", "oxblood", "white"]; if Game.owns("gold"): lt.append("gold")
				_choose(s, "Leather", lt, lt.map(func(x): return x.capitalize()), func(): return g.call("leather"), func(x): _gear("leather", x)); if Game.owns("glitter"): _choose(s, "Glitter", [false, true], ["No", "Yes!"], func(): return g.call("glitter"), func(x): _gear("glitter", x))
			_say(_b(s, "More in the catalogue", open.bind("shop"), 26), "")
		1:
			if grown:
				c.call("Saddle cloth", "pad", Words.COLOURS); c.call("Edging", "trim", Words.COLOURS)
				if Game.owns("wraps"): c.call("Leg wraps", "wrap", [["None", ""]] + Words.COLOURS)
			c.call("Halter", "halter", Words.COLOURS)
		2:
			if D.look.age < .45: s.add_child(Ui.label("All fluff still. Later!", 26, Ui.DIM))
			else:
				var ms := [0, 1, 2, 3]; if Game.owns("plaits"): ms.append(4)
				_choose(s, "Mane", ms, ms.map(func(i): return Coats.MANES[i]), func(): return D.look.mane, func(x): _coat("mane", x)); _amount(s, "How long", func(): return D.look.mane_len, func(x): _coat("mane_len", x), .4, 1.0); _amount(s, "Tail", func(): return D.look.tail_len, func(x): _coat("tail_len", x), .6, 1.1); if Game.owns("dyes"): _choose(s, "Dye", [""] + Words.COLOURS.map(func(q): return q[1]), ["Its own"] + Words.COLOURS.map(func(q): return q[0]), func(): return D.look.dye, func(x): _coat("dye", x))
	v.add_child(Ui.gap(8)); _b(v, "Back", back, 28)

# --- the horse book --------------------------------------------------------------------------------------
func _p_book() -> void:
	var v := _col(110, 84, 940); _head(v, "Larkmead's book"); _tabs(v); var s := _scroll(v, _hh() - 510); var S: Dictionary = Game.S
	match tab:
		0:
			if S.jobs.has("due"): s.add_child(Ui.label(main.life.due_text(), 26, Ui.GOLD)); s.add_child(Ui.gap(8))
			for q in S.horses:
				var on: bool = q == Game.horse(); var b := _b(s, q.name + ("   (the one that comes when you whistle)" if on else ""), func(): if q.look.age >= .68: S.on = S.horses.find(q); Game.dirty = true; _keep(); _build.call_deferred(), 34); _say(b, "Choose it to make it the one that comes when you whistle." if q.look.age >= .68 else ""); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 40); var a := VBoxContainer.new(); h.add_child(_wide(4)); h.add_child(a); s.add_child(h); a.add_child(Ui.label("%s, %s" % [Coats.kind(q.look).name, {"foal": "a foal", "weanling": "a weanling", "yearling": "a yearling", "young horse": "young", "grown": "grown"}[Life.stage(q.look.age)]], 24, Ui.DIM)); a.add_child(Ui.label("Friendship %d of 100" % int(q.bond), 24, Ui.AMBER)); a.add_child(Ui.label("Food %d   water %d   coat %d   straw %d" % [q.food, q.water, q.clean, q.bed], 22, Ui.DIM)); if q.wins > 0: a.add_child(Ui.label("%d golds" % q.wins, 22, Ui.GOLD))
				if q.look.age < 1.0: a.add_child(Ui.label("Grown: %d%%" % int(q.look.age * 100), 22, Ui.DIM))
				var c := VBoxContainer.new(); h.add_child(c); bars(c, Coats.kind(q.look).stats, q.skill); s.add_child(Ui.gap(14))
		1: for k in OPEN: _info(s, Contest.KINDS[k].name, "", true); var r: Button = s.get_child(-1); r.add_child(Dots.new(S.medals.get(k, [0, 0, 0, 0, 0])))
		2:
			_info(s, "Rosettes", "%d of 75" % Game.rosettes(), true); _info(s, "Golds", str(Game.golds()), true); _info(s, "Ridden", "%.1f km" % (S.rode / 1000.0), true); _info(s, "Jumps", str(S.jumped), true); _info(s, "Golden horseshoes", "%d of %d" % [S.shoes.size(), Shoes.AT.size()], true); _info(s, "Days at Larkmead", str(S.day), true)
			for k in OPEN: for l in 5: var b: float = S.best.get("%s%d" % [k, l], -1.0); if b >= 0.0: _info(s, "%s, %s" % [Contest.KINDS[k].name, Contest.LEVELS[l]], _best(k, b), true)
	v.add_child(Ui.gap(8)); _b(v, "Back", back, 28)
