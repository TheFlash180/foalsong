class_name MapView
extends Control
## The valley on paper. Every place she has been told of is a button: go there.
static var paper: ImageTexture
const R := 660.0
const PLACES := {"yard": ["Larkmead", -4, 14], "arena": ["Riding arena", 42, 66], "round": ["Round pen", 100, 62], "stud": ["Willowmere Stud", 300, 332], "show": ["Thistlewick", 400, -140], "race": ["Racecourse", -380, 400], "glade": ["The Old Glade", -330, -560]}
var menu: Menu
var w: World
var s := 1.0
var o := Vector2.ZERO
func _init(m: Menu) -> void: menu = m; w = Game.world; set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
static func draw_paper(w: World) -> void:
	if paper: return
	var N := 300; var im := Image.create(N, N, false, Image.FORMAT_RGB8)
	for y in N: for x in N:
		var p := Vector2(x + .5, y + .5) / N * R * 2.0 - Vector2(R, R); var h := w.height(p.x, p.y); var c := Color(.93, .88, .76)
		if w.depth(p.x, p.y) > .0: c = Color(.62, .78, .84)
		else: var g := w.ground(p.x, p.y); c = c.lerp(Color(.76, .82, .60), .75 - .5 * g.r); c = c.lerp(Color(.55, .68, .44), g.b * .7); c = c.lerp(Color(.90, .80, .60), maxf(g.r, g.g)); var sl := (w.height(p.x + 3.0, p.y + 3.0) - h) * .09; c = c.lightened(clampf(sl, 0, .3)) if sl > 0.0 else c.darkened(clampf(-sl, 0, .3)); if fposmod(h, 8.0) < .55: c = c.darkened(.10)
		im.set_pixel(x, y, c)
	paper = ImageTexture.create_from_image(im)
func _ready() -> void:
	draw_paper(w); var v = menu.root.size; s = (v.y - 190.0) / (R * 2.0); o = Vector2(v.x * .5 + 120.0, v.y * .5 - 28.0)
	for k in PLACES:
		if k == "glade" and Game.main.tale.n < 8 or k == "stud" and Game.main.tale.n < 4: continue
		var q: Array = PLACES[k]; var b := Ui.button(q[0], func(): Game.main.life.travel(k), 25); b.set_meta("n", menu.n_); menu.n_ += 1; add_child(b); b.reset_size.call_deferred(); b.add_theme_color_override("font_color", Color(.26, .10, .16)); for st in ["font_focus_color", "font_hover_color", "font_pressed_color"]: b.add_theme_color_override(st, Color(.80, .10, .32))
		b.add_theme_color_override("font_outline_color", Color(1, .97, .9, .9)); b.add_theme_constant_override("outline_size", 7); b.position = to(Vector2(q[1], q[2])) + Vector2(12, -24) + {"arena": Vector2(0, 26), "round": Vector2(4, 0)}.get(k, Vector2.ZERO)
	var l := Ui.label("The valley", 60, Ui.PALE, 1); l.position = Vector2(80, 70); add_child(l); var t := Ui.label(Game.main.goal_text(), 26, Ui.AMBER); t.position = Vector2(80, 160); t.size.x = 330; t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; add_child(t); var h := Ui.label("Choose a place to be there by the road, a little later.", 23, Ui.DIM); h.position = Vector2(80, 330); h.size.x = 330; h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; add_child(h)
func to(p: Vector2) -> Vector2: return o + p * s
func mark() -> void: pass
func turn(d: int) -> void:
	var l := get_children().filter(func(c): return c is Button); var i := l.find(get_viewport().gui_get_focus_owner()); l[posmod(i + d, l.size())].grab_focus()
func _process(_dt: float) -> void: queue_redraw()
func _draw() -> void:
	var r := Rect2(to(Vector2(-R, -R)), Vector2.ONE * R * 2.0 * s); draw_rect(r.grow(14), Color(.42, .24, .20)); draw_rect(r.grow(8), Color(.95, .90, .80)); draw_texture_rect(paper, r, false)
	for n in w.land.lines:
		var pts := PackedVector2Array(); for q in w.land.lines[n]: var p := Vector2(q[0], q[1]); if absf(p.x) < R and absf(p.y) < R: pts.append(to(p))
		if n != "river" and pts.size() > 1: draw_polyline(pts, Color(.60, .40, .26, .9), 3.0, true)
	for k in PLACES:
		if k == "glade" and Game.main.tale.n < 8: continue      # nobody has told her of it yet
		draw_circle(to(Vector2(PLACES[k][1], PLACES[k][2])), 7, Color(.72, .16, .30)); draw_circle(to(Vector2(PLACES[k][1], PLACES[k][2])), 3.5, Color(1, .95, .9))
	for h: Steed in Game.main.life.herd.values(): draw_circle(to(Vector2(h.position.x, h.position.z)), 4, Color(.45, .25, .12))
	var pl: Player = Game.main.pl; var a := pl.at(); var c := to(Vector2(a.x, a.z)); var d := Vector2(-sin(pl.heading()), -cos(pl.heading())); draw_colored_polygon([c + d * 17, c - d * 9 + d.orthogonal() * 10, c - d * 9 - d.orthogonal() * 10], Color(1, .97, .92)); draw_colored_polygon([c + d * 13, c - d * 6 + d.orthogonal() * 7, c - d * 6 - d.orthogonal() * 7], Color(.90, .22, .42))
