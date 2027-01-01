class_name Hud
extends CanvasLayer
## What is written over the picture while playing. As little as possible.

var main: Node
var ctl: Controls
var root: Control
var pr: HBoxContainer
var pr_a := ""
var pr_seen := 0.0
var hint: HBoxContainer
var hint_id := ""
var hint_t := 0.0
var queue := []
var note_box: VBoxContainer
var note_tw: Tween
var big: VBoxContainer
var big_tw: Tween
var bars: Array[ColorRect] = []
var cine := false
var cine_k := 0.0
var black: ColorRect
var time_l: Label
var split_l: Label
var marks: Marks
var panel: Panel_
var words: VBoxContainer
var skip_l: HBoxContainer
var fps_l: Label
var hidden := false

func _init(m: Node) -> void: main = m; ctl = m.ctl; layer = 5

func _ready() -> void:
	root = Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.theme = Ui.theme(); add_child(root)
	panel = Panel_.new(); panel.hud = self; panel.set_anchors_preset(Control.PRESET_FULL_RECT); panel.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(panel)
	marks = Marks.new(); marks.hud = self; marks.set_anchors_preset(Control.PRESET_FULL_RECT); marks.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(marks)
	for i in 2: var b := ColorRect.new(); b.color = Color.BLACK; b.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.set_anchors_preset(Control.PRESET_TOP_WIDE if i == 0 else Control.PRESET_BOTTOM_WIDE); root.add_child(b); bars.append(b)
	pr = _row(root, .5, .80); hint = _row(root, .5, .90); skip_l = _row(root, .5, .955); _fill(skip_l, "{jump} hold to skip", 20); skip_l.modulate.a = 0
	note_box = VBoxContainer.new(); note_box.position = Vector2(84, 74); note_box.modulate.a = 0; root.add_child(note_box)
	big = VBoxContainer.new(); big.set_anchors_preset(Control.PRESET_FULL_RECT); big.anchor_bottom = .44; big.alignment = BoxContainer.ALIGNMENT_CENTER; big.mouse_filter = Control.MOUSE_FILTER_IGNORE; big.modulate.a = 0; root.add_child(big)
	words = VBoxContainer.new(); words.set_anchors_preset(Control.PRESET_FULL_RECT); words.alignment = BoxContainer.ALIGNMENT_CENTER; words.mouse_filter = Control.MOUSE_FILTER_IGNORE; words.modulate.a = 0; root.add_child(words); _panel(words); _panel(note_box)
	time_l = Ui.label("", 58, Ui.PALE, 2); time_l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); time_l.position.y = 44; time_l.grow_horizontal = Control.GROW_DIRECTION_BOTH; time_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; root.add_child(time_l)
	split_l = Ui.label("", 28, Ui.AMBER, 2); split_l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); split_l.position.y = 116; split_l.grow_horizontal = Control.GROW_DIRECTION_BOTH; split_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; root.add_child(split_l)
	fps_l = Ui.label("", 20, Ui.DIM); fps_l.position = Vector2(20, 14); root.add_child(fps_l)
	black = ColorRect.new(); black.color = Color.BLACK; black.set_anchors_preset(Control.PRESET_FULL_RECT); black.mouse_filter = Control.MOUSE_FILTER_IGNORE; black.modulate.a = 0; root.add_child(black)
	ctl.device_changed.connect(func(): pr_a = ""; if hint_id != "": _show_hint(hint_id))

func _row(p: Control, x: float, y: float) -> HBoxContainer:
	var h := HBoxContainer.new(); h.anchor_left = x; h.anchor_right = x; h.anchor_top = y; h.anchor_bottom = y; h.grow_horizontal = Control.GROW_DIRECTION_BOTH; h.grow_vertical = Control.GROW_DIRECTION_BOTH; h.add_theme_constant_override("separation", 12); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.modulate.a = 0; p.add_child(h); _panel(h); return h

## a dark panel behind words, for who asks for it
func _panel(c: Container) -> void:
	c.draw.connect(func():
		if not Game.set_.contrast or c.get_child_count() == 0: return
		var r := Rect2(); for q in c.get_children(): if q is Control and q.size.x > 1.0 and not (q is Label and q.text == ""): var w: float = minf(q.size.x, q.get_minimum_size().x) if q is Label else q.size.x; var x: float = q.position.x + (q.size.x - w) * (.5 if q is Label and q.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER else 0.0); var b := Rect2(x, q.position.y, w, q.size.y); r = b if r.size == Vector2.ZERO else r.merge(b)
		c.draw_style_box(Ui.box(Color(.14, .06, .12, .84), 0, 14), r.grow_individual(20, 10, 20, 10)))

## "{jump} jump" becomes a button picture and a word
func _fill(h: Container, text: String, px := 28.0) -> void:
	for c in h.get_children(): h.remove_child(c); c.queue_free()
	for part in text.split("{"):
		if "}" in part:
			var s := part.split("}"); h.add_child(Ui.Glyph.new(s[0], ctl, px * 1.42))
			if s[1].strip_edges() != "": h.add_child(Ui.label(s[1].strip_edges(), px))
		elif part.strip_edges() != "": h.add_child(Ui.label(part.strip_edges(), px))

## what the buttons do right here: [[button, words], …], renewed every frame it still holds
func prompt(act: String, text: String) -> void: prompts([[act, text]])
func prompts(l: Array) -> void:
	pr_seen = .15; var k := str(l)
	if k != pr_a: pr_a = k; _fill(pr, "   ".join(l.map(func(q): return "{%s} %s" % q)), 30)

var hint_age := 0.0
func say_hint(text: String, secs := 9.0) -> void:
	if not Game.set_.hints or text == hint_id: return
	if hint_t > 0.0: if not [text, secs] in queue: queue.append([text, secs])
	if hint_t > 0.0: return
	hint_t = secs; hint_age = 0.0; _show_hint(text)
func _lesson(dt: float) -> void:
	if cine or hidden or main.phase != "play" or main.menu.is_open() or titled(): return
	hint_t -= dt; hint_age += dt
	if hint_t <= -.6 and hint_id != "": hint_id = ""; if queue.size(): var q: Array = queue.pop_front(); say_hint(q[0], q[1])
func _show_hint(id: String) -> void: hint_id = id; _fill(hint, id, 27)
func drop_hints() -> void: hint_t = minf(hint_t, 0.0); queue.clear()

func note(title: String, sub := "") -> void:
	for c in note_box.get_children(): note_box.remove_child(c); c.queue_free()
	note_box.add_child(Ui.label(title, 40, Ui.PALE, 1)); note_box.add_child(Ui.line(64))
	if sub != "": note_box.add_child(Ui.label(sub, 26, Color(Ui.PALE, .88)))
	if note_tw: note_tw.kill()
	note_tw = create_tween(); if titled(): note_box.modulate.a = 0.0; note_tw.tween_interval(maxf(.05, big_till - clock))
	note_tw.tween_property(note_box, "modulate:a", 1.0, .35); note_tw.tween_interval(3.6); note_tw.tween_property(note_box, "modulate:a", 0.0, 1.2)

## a name across the middle of the screen
func title(text: String, sub := "", secs := 4.0, act_text := "") -> void:
	for c in big.get_children(): c.queue_free()
	var l := Ui.label(_wide(text.to_upper()), 92, Ui.PALE, 1); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; big.add_child(l)
	var ln := CenterContainer.new(); ln.add_child(Ui.line(120)); big.add_child(ln)
	if sub != "": var s := Ui.label(sub, 34, Color(Ui.PALE, .9)); s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; big.add_child(s)
	if act_text != "": big.add_child(Ui.gap(16)); var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 12); big.add_child(h); _fill(h, act_text, 30)
	big_till = clock + secs + 2.0
	if big_tw: big_tw.kill()
	big_tw = create_tween(); big_tw.tween_property(big, "modulate:a", 1.0, .9); big_tw.tween_interval(secs); big_tw.tween_property(big, "modulate:a", 0.0, 1.4)
var big_till := -1.0
var clock := 0.0
func titled() -> bool: return clock < big_till and not cine
static func _wide(t: String) -> String: return " ".join(t.split("")) if t.length() < 16 else t

## the words on a waystone, or a line of the story
func speak(text: String, by := "", secs := 0.0) -> void:
	for c in words.get_children(): words.remove_child(c); c.queue_free()
	words.alignment = BoxContainer.ALIGNMENT_END; words.offset_bottom = -root.size.y * (.125 if cine else .2)   # low down, clear of what it speaks of
	for ln in text.split("\n"): var l := Ui.label(ln, 40, Ui.PALE, 1); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; words.add_child(l)
	if by != "": words.add_child(Ui.gap(12)); var b := Ui.label(by, 28, Ui.AMBER); b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; words.add_child(b)
	_words().tween_property(words, "modulate:a", 1.0, .5)
	if secs > 0.0: words_tw.tween_interval(secs - .5); words_tw.tween_property(words, "modulate:a", 0.0, .8)
var words_tw: Tween
func _words() -> Tween:
	if words_tw: words_tw.kill()
	words_tw = create_tween(); return words_tw
func hush() -> void: _words().tween_property(words, "modulate:a", 0.0, .4)


func cinema(on: bool) -> void:
	cine = on
	if not on: return
	hint_t = 0.0; hint_age = 99.0
	queue.clear()
	if note_tw: note_tw.kill()                   # and nothing said a moment ago hangs over the scene
	if big_tw: big_tw.kill()
	note_box.modulate.a = 0.0; big.modulate.a = 0.0; big_till = -1.0

func fade(to: float, secs := .5) -> Tween:
	if clearing: clearing.kill()       # only a fade to clear is ever cut short: others are waited for
	var tw := create_tween(); tw.tween_property(black, "modulate:a", to, secs); clearing = tw if to == 0.0 else null; return tw
var clearing: Tween

func _process(dt: float) -> void:
	clock += dt; cine_k = move_toward(cine_k, 1.0 if cine else 0.0, dt * 1.6); var h := root.size.y * .095 * smoothstep(0, 1, cine_k)
	bars[0].custom_minimum_size.y = h; bars[0].size = Vector2(root.size.x, h); bars[0].position = Vector2.ZERO; bars[1].size = Vector2(root.size.x, h + 1); bars[1].position = Vector2(0, root.size.y - h)
	pr_seen -= dt; pr.modulate.a = move_toward(pr.modulate.a, 1.0 if pr_seen > 0.0 and not cine else 0.0, dt * 6.0)
	_lesson(dt); hint.modulate.a = move_toward(hint.modulate.a, 1.0 if hint_t > 0.0 and not cine and not titled() else 0.0, dt * 3.0)
	skip_l.modulate.a = move_toward(skip_l.modulate.a, .6 if cine and main.can_skip() else 0.0, dt)
	root.visible = not (main.menu and main.menu.is_open()) or main.phase == "title"
	marks.visible = not cine and not hidden; marks.queue_redraw(); panel.visible = marks.visible; panel.queue_redraw()
	fps_l.visible = Game.set_.timer; if fps_l.visible: fps_l.text = "%d fps   %.1f ms graphics card   %s" % [Engine.get_frames_per_second(), main.gfx.gpu, Gfx.NAMES[main.gfx.level]]

## small marks at the edge of sight that say where the next thing is
class Marks extends Control:
	var hud: Hud
	func _draw() -> void:
		var cam := get_viewport().get_camera_3d()
		if cam == null: return
		if hud.has_meta("dust"):      # what still wants brushing
			var k0 := size.x / maxf(get_viewport_rect().size.x, 1.0); var beat := .5 + .5 * sin(Time.get_ticks_msec() * .004)
			for d: Array in hud.get_meta("dust"):
				if d[1] > 0.0: var s0 := cam.unproject_position(d[0]) * k0; draw_circle(s0, 15.0 + beat * 3.0, Color(Ui.GOLD, .16 * d[1])); draw_arc(s0, 15.0 + beat * 3.0, -PI * .5, -PI * .5 + TAU * d[1], 28, Color(Ui.GOLD, .85), 2.5, true)
			return
		for m: Dictionary in hud.main.goals():
			var at: Vector3 = m.at; var d := cam.global_position.distance_to(at); var a := clampf((d - 9.0) / 12.0, 0, 1) * .85
			if a <= .01: continue
			var behind := cam.is_position_behind(at); var s := cam.unproject_position(at); var k := size.x / maxf(get_viewport_rect().size.x, 1.0); s *= k
			var c := size * .5; var e := size * .5 - Vector2(70, 80)
			var lo := cam.global_transform.affine_inverse() * at; var o := s - c; var side := 0.0
			# not in the picture: at the edge on the side to turn to, with an arrow
			if behind or absf(o.x) > e.x: side = 1.0 if lo.x >= 0.0 else -1.0; o = Vector2(side * e.x, clampf(o.y, -e.y * .5, size.y * .1) if not behind else size.y * .1)
			o.y = clampf(o.y, -e.y, size.y * .24)
			if side != 0.0: var tip := c + o + Vector2(side * 30.0, 0); draw_colored_polygon([tip, tip + Vector2(-side * 11.0, -9.0), tip + Vector2(-side * 11.0, 9.0)], Color(m.get("col", Ui.GOLD), a))
			s = c + o; var col: Color = Color(m.get("col", Ui.GOLD), a); var q := 8.0
			if m.has("way"):      # a pin, not a diamond: this one is the player's own
				var pin := func(r: float, tip: float, cl: Color) -> void: draw_circle(s + Vector2(0, -7), r, cl); draw_colored_polygon([s + Vector2(-r * .82, -4.0), s + Vector2(r * .82, -4.0), s + Vector2(0, tip)], cl)
				pin.call(10.5, 13.5, Color(.03, .03, .04, a * .7)); pin.call(8.0, 10.0, col); draw_circle(s + Vector2(0, -7), 3.0, Color(.03, .03, .04, a))
				if d > 30.0: draw_string(Ui.f_ui, s + Vector2(-40, 34), "%d m" % int(round(d / 10.0) * 10), HORIZONTAL_ALIGNMENT_CENTER, 80, Ui.size(19), Color(Ui.PALE, a * .9))
				continue
			draw_colored_polygon([s + Vector2(0, -q * 1.4), s + Vector2(q, 0), s + Vector2(0, q * 1.4), s + Vector2(-q, 0)], Color(0, 0, 0, a * .45)); draw_polyline([s + Vector2(0, -q * 1.4), s + Vector2(q, 0), s + Vector2(0, q * 1.4), s + Vector2(-q, 0), s + Vector2(0, -q * 1.4)], col, 2.0, true)
			if m.get("fill", false): draw_circle(s, 3.0, col)
			if d > 30.0: var t := "%d m" % int(round(d / 10.0) * 10); draw_string(Ui.f_ui, s + Vector2(-40, 32), t, HORIZONTAL_ALIGNMENT_CENTER, 80, Ui.size(19), Color(Ui.PALE, a * .8))


## top right: time of day and coins. Bottom left: the horse, how it feels and how much breath it has
class Panel_ extends Control:
	var hud: Hud
	var coin := 0.0
	var need := 0.0
	const FACES := [["food", Color(.95, .74, .36)], ["water", Color(.45, .72, .95)], ["clean", Color(.70, .88, .62)], ["joy", Color(1.0, .52, .64)]]
	func plate(r: Rect2, col := Color(.17, .08, .15, .72)) -> void: draw_style_box(Ui.box(col, 0, r.size.y * .5), r)
	func text(s: String, at: Vector2, px: float, col := Ui.PALE, f: Font = null, al := HORIZONTAL_ALIGNMENT_LEFT, wd := -1.0) -> float: Ui._fonts(); var fo := f if f else Ui.f_bold; draw_string(fo, at, s, al, wd, Ui.size(px), col); return fo.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.size(px)).x
	func _draw() -> void:
		Ui._fonts(); var m: Node = hud.main; if m.phase != "play": return
		var S: Dictionary = Game.S; var k: float = Game.set_.text; coin = lerpf(coin, S.coins, .12) if absf(coin - S.coins) > .5 else float(S.coins)
		if m.contest == null:
			var r := Rect2(size.x - 40 - 330 * k, 36, 330 * k, 48 * k); plate(r); var h: float = S.hour; var c := r.position + Vector2(28 * k, 24 * k)
			if h > 6.0 and h < 18.5: draw_circle(c, 9 * k, Ui.GOLD); for i in 8: var a := i * TAU / 8; draw_line(c + Vector2.from_angle(a) * 12 * k, c + Vector2.from_angle(a) * 16 * k, Ui.GOLD, 2.0, true)
			else: draw_circle(c, 11 * k, Color(.85, .86, 1.0)); draw_circle(c + Vector2(5, -3) * k, 9 * k, Color(.17, .08, .15))
			text("Day %d   %02d:%02d" % [S.day, int(h), int(fmod(h, 1.0) * 6.0) * 10], r.position + Vector2(52, 33) * k, 23); var cc := r.position + Vector2(228 * k, 24 * k); draw_circle(cc, 11 * k, Color(.85, .60, .22)); draw_circle(cc, 8 * k, Ui.GOLD); text(str(int(round(coin))), cc + Vector2(18, 9) * k, 25, Ui.GOLD)
			var g: String = m.goal_text(); if g != "" and Game.set_.hints: var gw := Ui.f_ui.get_string_size(g, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.size(22)).x; plate(Rect2(size.x - 40 - gw - 40, 96 * k, gw + 40, 38 * k), Color(.17, .08, .15, .55)); text(g, Vector2(size.x - 60 - gw, 96 * k + 27 * k), 22, Ui.PALE, Ui.f_ui)
		if m.contest and m.contest.phase != "honour": _class(m.contest, k)
		var pl: Player = m.pl; var s: Steed = pl.steed if pl.steed else m.near_mine()
		need = move_toward(need, 1.0 if s else 0.0, .06); if s == null: return
		var o := Vector2(44, size.y - 118 * k)
		if s.D.size() and m.contest == null:
			var wd := 330.0 * k; draw_style_box(Ui.box(Color(.17, .08, .15, .72), 0, 18), Rect2(o, Vector2(wd, 84 * k))); text(s.D.name, o + Vector2(20, 32) * k, 25, Ui.PALE, Ui.f_title); var hearts := clampf(s.D.bond / 20.0, 0, 5)
			for i in 5: _heart(o + Vector2(wd - 122 * k + i * 22 * k, 24 * k), 8.5 * k, Color(1.0, .42, .56) if hearts >= i + .5 else Color(1, 1, 1, .2))
			for i in 4: var x := o.x + 20 * k + i * 74 * k; var v: float = clampf(s.D[FACES[i][0]] / 100.0, 0, 1); _icon(i, Vector2(x + 8 * k, o.y + 60 * k), k, Color(FACES[i][1], 1.0 if v > .3 else .55 + .45 * sin(Time.get_ticks_msec() * .008))); draw_rect(Rect2(x + 22 * k, o.y + 57 * k, 42 * k, 6 * k), Color(1, 1, 1, .18)); draw_rect(Rect2(x + 22 * k, o.y + 57 * k, 42 * k * v, 6 * k), FACES[i][1] if v > .3 else Color(1.0, .38, .32))
		if pl.steed and pl.mode == "ride" and (s.breath < 99.0 or m.contest) and not (m.contest and m.contest.phase == "honour"):
			var bw := 300.0 * k; var b := Rect2(size.x * .5 - bw * .5, size.y - 58 * k, bw, 9 * k); draw_style_box(Ui.box(Color(.17, .08, .15, .7), 0, 6), b.grow(4)); var v := s.breath / 100.0; draw_style_box(Ui.box(Color(1.0, .36, .3) if s.spent or v < .2 else Ui.GOLD if v < .5 else Color(.62, .86, .52), 0, 5), Rect2(b.position, Vector2(maxf(b.size.x * v, 8), b.size.y)))
	## a class: the clock and what it stands at above, what is asked for now below it
	func _class(c: Contest, k: float) -> void:
		if c.phase == "build": return
		var mid := size.x * .5; var fo := Ui.f_title; var parts := []; var sort: String = c.K.sort; var t := Ui.clock(maxf(0.0, c.time - (c.faults if sort == "time" else 0.0)))
		match sort:
			"low": parts = [["Faults", str(int(c.faults)), Color(1.0, .55, .5) if c.faults > 0.0 else Ui.PALE], ["Time", t, Color(1.0, .55, .5) if c.limit > 0.0 and c.time > c.limit else Ui.PALE], ["Allowed", Ui.clock(c.limit), Ui.DIM]]
			"time": parts = [["Penalties", "%d s" % int(c.faults), Color(1.0, .55, .5) if c.faults > 0.0 else Ui.PALE], ["Time", Ui.clock(c.time), Ui.PALE], ["To win", Ui.clock(c.limit), Ui.DIM]]
			"rank": parts = [["Place", "%d / %d" % [c.place_, c.rivals.size() + 1], Ui.GOLD if c.place_ <= 3 else Ui.PALE], ["Time", t, Ui.PALE], ["To go", "%d m" % maxi(0, int(c.far_ - c.dist)), Ui.DIM]]
			_: parts = [["Time", t, Ui.PALE]] if c.steps.size() < 2 else [["Part", "%d / %d" % [mini(c.i + 1, c.steps.size()), c.steps.size()], Ui.DIM], ["Time", t, Ui.PALE]]
		var w := 150.0 * k; var x0 := mid - w * parts.size() * .5; plate(Rect2(x0 - 14 * k, 30, w * parts.size() + 28 * k, 78 * k))
		for i in parts.size(): text(parts[i][0], Vector2(x0 + i * w, 30 + 25 * k), 17, Ui.DIM, Ui.f_ui, HORIZONTAL_ALIGNMENT_CENTER, w); text(parts[i][1], Vector2(x0 + i * w, 30 + 60 * k), 31, parts[i][2], fo, HORIZONTAL_ALIGNMENT_CENTER, w)
		var y := 30 + 78 * k + 12
		if c.text != "" and c.phase == "run":
			var g := fo.get_string_size(c.text, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.size(32)).x; plate(Rect2(mid - g * .5 - 26 * k, y, g + 52 * k, 52 * k), Color(.17, .08, .15, .6)); var col: Color = Ui.PALE; for q in Contest.PACES.size(): if c.text == Contest.PACES[q]: col = Contest.PACE_COL[q]
			text(c.text, Vector2(mid - g * .5, y + 37 * k), 32, col, fo); y += 58 * k
		if c.sub != "" and c.phase == "run": var g2 := Ui.f_bold.get_string_size(c.sub, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.size(23)).x; plate(Rect2(mid - g2 * .5 - 18 * k, y, g2 + 36 * k, 38 * k), Color(.17, .08, .15, .5)); text(c.sub, Vector2(mid - g2 * .5, y + 27 * k), 23, Color(.72, .95, .62) if c.sub in ["Lovely"] else Ui.PALE)
		if c.watch.size() and hud.main.clock < c.watch[1]: var al := clampf((c.watch[1] - hud.main.clock) * 3.0, 0, 1); var s1: String = c.watch[0]; var g3 := fo.get_string_size(s1, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.size(46)).x; draw_string_outline(fo, Vector2(mid - g3 * .5, size.y * .33), s1, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.size(46), 10, Color(.12, .05, .1, .55 * al)); text(s1, Vector2(mid - g3 * .5, size.y * .33), 46, Color(Color(1.0, .62, .56) if s1.contains("down") or s1.contains("Hit") or s1.contains("Refused") or s1.contains("Wrong") or s1.contains("Missed") or s1.contains("Through") else Ui.GOLD, al), fo)
		if c.phase == "ready" and c.count < 3.0 and c.count > 0.0: var n := str(ceili(c.count)); var f := fposmod(c.count, 1.0); draw_string(fo, Vector2(0, size.y * .40), n, HORIZONTAL_ALIGNMENT_CENTER, size.x, Ui.size(130 + 40 * f), Color(Ui.PALE, clampf(f * 2.0, 0, 1)))
	func _heart(c: Vector2, r: float, col: Color) -> void:
		var p := PackedVector2Array(); for i in 20: var a := TAU * i / 20.0; p.append(c + Vector2(16.0 * pow(sin(a), 3.0), -(13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))) * r / 16.0)
		draw_colored_polygon(p, col)
	func _icon(i: int, c: Vector2, k: float, col: Color) -> void:
		match i:
			0: draw_circle(c + Vector2(0, 1) * k, 7 * k, col); draw_line(c + Vector2(0, -5) * k, c + Vector2(3, -11) * k, col, 2.5 * k, true)
			1: draw_circle(c + Vector2(0, 3) * k, 6 * k, col); draw_colored_polygon([c + Vector2(-5.4, 1) * k, c + Vector2(5.4, 1) * k, c + Vector2(0, -10) * k], col)
			2: draw_rect(Rect2(c - Vector2(9, 6) * k, Vector2(18, 6) * k), col); for q in 6: draw_line(c + Vector2(-8 + q * 3.2, 0) * k, c + Vector2(-8 + q * 3.2, 7) * k, col, 1.6 * k)
			3: _heart(c, 8 * k, col)
