extends Node3D
## Puts the game together: loads the farm, runs the title, the days and the shows.
var ctl: Controls
var cam: CamRig
var pl: Player
var hud: Hud
var talk: Talk
var menu: Menu
var gfx: Gfx
var fx: Fx
var life: Life
var tale: Tale
var contest: Contest
var gauge: Gauge
var trouble: Trouble
var bench: Node
var benched := []
var photo_on := false
var phase := "load"               # load, title, make, play, leave
var clock := 0.0
var skip_ok := false
var held_t := 0.0
var here := ""

func _ready() -> void:
	if Game.has("fetch"): set_process(false); return      # no window and nobody here: only the rest of an update is being fetched
	get_viewport().disable_3d = true      # nothing of the farm is drawn while it is being built (tests/shots.gd turns it on for each picture)
	Game.main = self; Engine.time_scale = 1.0; get_tree().paused = false; Hurdle.all.clear()
	var boot := Boot.new(); add_child(boot); await get_tree().process_frame
	var t := Time.get_ticks_msec(); var w := World.new(); w.name = "World"; Game.world = w; add_child(w); w.progress.connect(func(k): boot.to(k * .7)); await w.build(Game.has("bare")); if Game.testing: print("world ms ", Time.get_ticks_msec() - t)
	Game.mark("world built"); fx = Fx.new(); add_child(fx); ctl = Controls.new(); add_child(ctl); w.set_time(Game.S.hour, 0.0)
	Game.S.rider = Person.fresh().merged(Game.S.rider, true)      # what an older version did not know yet is added
	pl = Player.new(w, Game.S.rider); pl.who.close = true; pl.who.paint(); pl.ctl = ctl; pl.main = self; add_child(pl); cam = CamRig.new(pl, ctl); add_child(cam); boot.to(.75); await get_tree().process_frame
	hud = Hud.new(self); add_child(hud); talk = Talk.new(self); add_child(talk); menu = Menu.new(self); add_child(menu); life = Life.new(self); add_child(life); await life.build(boot); tale = Tale.new(self); add_child(tale)
	gfx = Gfx.new(); gfx.main = self; add_child(gfx); gauge = Gauge.new(self); add_child(gauge); apply_play(); boot.to(.95); place(); await get_tree().process_frame
	Game.mark("everybody there, quality %d" % gfx.level); if not Game.has("shots") and not Game.has("update"): get_viewport().disable_3d = false
	if Game.has("test"): if Game.testing: print("ready ms ", Time.get_ticks_msec())
	if Game.has("test"): boot.queue_free(); hud.black.modulate.a = 0.0; phase = "play"; add_child(load("res://tests/%s.gd" % Game.opt("test")).new()); return
	if DisplayServer.get_name() != "headless" and not Game.has("update"): await _warm(boot)
	Game.mark("title"); trouble = Trouble.new(self); add_child(trouble); title(); boot.go()
	if Game.straight: Game.straight = false; begin()
	if Game.has("proof"): add_child(load("res://scripts/proof.gd").new(self))
	if Game.has("film"): boot.queue_free(); hud.black.visible = false; add_child(load("res://tests/film.gd").new())

## everything the game can show is drawn once behind the loading picture: a graphics card prepares each kind of surface the first time, and that is a hitch
func _warm(boot: Boot) -> void:
	for n in fx.pools: Fx.burst(n, cam.cam.global_position - cam.cam.global_basis.z * 3.0, Vector3.UP, .01)
	for v in [[Vector3(-14, 3, 10), Vector3(20, 2, -10)], [Vector3(8, 1.7, -10), Vector3(26, 1.4, -10.5)], [Vector3(350, 4, -60), Vector3(420, 0, -170)], [Vector3(-330, 3, 335), Vector3(-350, 3, 304)]]:
		cam.held = func(c: Camera3D, _d: float): c.look_at_from_position(v[0] + Vector3.UP * Game.world.height(v[0].x, v[0].z), v[1] + Vector3.UP * Game.world.height(v[1].x, v[1].z))
		Game.mark("looking about"); boot.to(boot.want + .012); await get_tree().process_frame; await get_tree().process_frame
	cam.held = Callable()

## where the saved story left her
func place() -> void:
	var a: Array = Game.S.at; var w = Game.world
	if a.size() == 4 and Vector2(a[0], a[1]).length() < 1000.0:
		pl.put(w.places.at(a[0], a[1]), a[2]); var s: Steed = life.herd.get(int(a[3])); if s: s.put(w.places.at(a[0], a[1]), a[2]); pl.sit(s)
	else: pl.put(w.places.at(-26.5, -18), -PI * .5)
	cam.snap()

# --- the title -----------------------------------------------------------------------
func title() -> void:
	phase = "title"; pl.frozen = true; hud.hidden = true; cam.held = _title_cam; Sound.tune("title", 2.0); hud.black.modulate.a = 1.0; hud.fade(0.0, 2.5); menu.open("title"); Updates.welcome(); title_hour = 8.3; Game.world.set_time(title_hour, 0.0)
var title_hour := 8.3
func _title_cam(c: Camera3D, _dt: float) -> void:
	_cast(_dt); var p := Vector3(60.0 + sin(clock * .05) * 1.6, 0, -80.0 - sin(clock * .05) * 1.4); p.y = Game.world.height(p.x, p.z) + 1.75 + sin(clock * .07) * .15; var o: Vector3 = Game.world.places.at(-4, -14, 4.6); c.fov = 46; c.look_at_from_position(p, o)
## a mare, her foal and a friend, before the barn: the first thing anybody sees
var cast := []
func _cast(dt: float) -> void:
	if cast.is_empty():
		for q in [[{"breed": "larkmead", "coat": "bright_bay", "face": "Blaze", "socks": ["sock", "none", "stocking", "sock"], "seed": 5}, 1.0, 49.0, -74.2, -2.2], [{"breed": "larkmead", "coat": "palomino", "face": "Star", "socks": ["sock", "sock", "sock", "none"], "seed": 9}, .10, 52.6, -74.4, -2.9], [{"breed": "desert", "coat": "grey", "seed": 3}, 1.0, 34.0, -69.0, .9]]:
			var l := Horse.fresh(); l.merge(q[0], true); l.age = q[1]; l.tack = Tack.bare(); var s := Steed.new(Game.world, l, {}); s.id = -50; s.set_meta("own_mind", true); add_child(s); s.put(Game.world.places.at(q[2], q[3]), q[4]); s.busy = "wait"; cast.append(s)
	for i in cast.size(): var s: Steed = cast[i]; var k := fmod(clock + i * 7.3, 19.0 + i * 3.0); s.graze = 1.0 if k > 9.0 and i != 1 or k > 15.0 else 0.0; s.drive(dt, Vector2.ZERO)
func begin() -> void:
	if phase != "title": return
	menu.close(true); Sound.tune("", 2.0); await hud.fade(1.0, .8).finished; Game.world.set_time(Game.S.hour, 0.0)
	for s in cast: s.queue_free()
	cast.clear()
	if Game.S.name == "": phase = "make"; Game.world.set_time(Life.PORTRAIT, 0.0); cam.held = life.mirror; pl.put(Game.world.places.at(-26.4, -13.4), 0.0); hud.fade(0.0, 1.0); menu.open("you"); return
	start()
func start() -> void:
	phase = "play"; pl.frozen = false; cam.held = Callable(); cam.snap(); hud.hidden = false; hud.fade(0.0, 1.2); Game.dirty = true; Game.S.played = maxf(Game.S.played, 6.0); life.wake(); tale.begin()
func restart() -> void:
	if phase == "leave": return
	if contest: contest.leave(true)
	remember(); phase = "leave"; menu.close(true); Game.save_game(); Sound.tune("", .5); get_tree().paused = false; await hud.fade(1.0, .5).finished; Sound.cut(); get_tree().reload_current_scene()
func quit() -> void:
	remember(); Game.dirty = true; Game.save_game(); Game.save_options(); if gauge: gauge.write()
	get_tree().quit()
func remember() -> void: if phase == "play" and contest == null: var p := pl.at(); Game.dirty = true; Game.S.at = [snappedf(p.x, .1), snappedf(p.z, .1), snappedf(pl.heading(), .01), pl.steed.id if pl.steed and pl.mode == "ride" and pl.steed.id > 0 else 0]

signal never
## waits, unless the button to skip is held
func wait(s: float) -> void:
	var t := 0.0
	while t < s:
		if phase == "leave" or not is_inside_tree(): await never
		await get_tree().process_frame; t += get_process_delta_time()
		if skip_ok and ctl.held("jump"): held_t += get_process_delta_time()
		else: held_t = 0.0
		if held_t > .7: return
func can_skip() -> bool: return skip_ok
func playing() -> bool: return phase == "play" and not menu.is_open() and not photo_on
func can_move() -> bool: return phase == "play" and not menu.is_open() and not talk.on and not life.taken and not life.moving and not photo_on
func can_look() -> bool: return phase == "play" and not menu.is_open() and not photo_on and not talk.asking and not life.taken
func pause_world(on: bool) -> void: get_tree().paused = on and phase != "make"
func busy() -> bool: return contest != null or talk.on or life.taken or life.moving or life.working
func _notification(k: int) -> void:
	if k == NOTIFICATION_APPLICATION_FOCUS_OUT and not Game.testing and not Game.has("proof") and menu and playing() and not life.moving: menu.open("pause")
	if k == NOTIFICATION_WM_CLOSE_REQUEST: remember()

func _process(dt: float) -> void:
	clock += dt; Game.world.indoors = move_toward(Game.world.indoors, 1.0 if Game.world.places.inside(cam.cam.global_position) else 0.0, dt * 2.5) if Game.world.places and phase != "load" else 0.0
	if phase != "play": return
	if not Game.testing and not menu.is_open() and not photo_on and not talk.on and not life.moving:
		if ctl.hit("pause"): menu.open("pause"); return
		if ctl.hit("map") and not busy(): menu.open("map"); return
		if ctl.hit("book") and not busy(): menu.open("book"); return
		if ctl.hit("photo") and contest == null and not life.taken: photo(true); return
	Game.S.played += dt; Game.dirty = true; save_t -= dt; if save_t < 0.0 and contest == null: save_t = 30.0; remember(); Game.save_game()
	place_t -= dt; if place_t < 0.0: place_t = .5; _where()
var save_t := 30.0
var place_t := 0.0
const NAMES := {"yard": "Larkmead", "show": "Thistlewick Showground", "stud": "Willowmere Stud", "race": "Thistlewick Racecourse", "glade": "The Old Glade"}
func _where() -> void:
	var p := pl.at(); var n := ""
	for k in Game.world.land.venues: var v: Array = Game.world.land.venues[k]; if absf(p.x - v[0]) < v[2] * .5 + 10.0 and absf(p.z - v[1]) < v[3] * .5 + 10.0: n = k
	if n != here:
		here = n
		if n != "" and contest == null and not talk.on and clock > 6.0: hud.title(NAMES[n], "", 1.8)
	retune()
func retune() -> void:
	if phase != "play": return
	if contest: Sound.tune(contest.tune(), 1.5); return
	Sound.tune("night" if Game.world.dark() > .6 else "glade" if here == "glade" else "show" if here in ["show", "race"] else "ride" if pl.steed else "farm", 5.0)
func near_mine() -> Steed:
	var b: Steed = null; var bd := 4.5
	for s: Steed in life.herd.values(): var d := s.position.distance_to(pl.position); if d < bd and s.D.size(): bd = d; b = s
	return b
func goal_text() -> String: return tale.goal() if tale else ""
func goals() -> Array: return contest.goals() if contest else tale.marks() if tale else []
func apply_play() -> void:
	var o: Dictionary = Game.set_; cam.fov = o.fov; cam.sens = o.sens; cam.pad_sens = o.pad_sens; cam.invert = o.invert; cam.invert_x = o.invert_x; cam.rush = o.rush; cam.auto = o.assist; cam.shake_scale = o.shake; Game.world.env.adjustment_enabled = true; Game.world.env.adjustment_brightness = o.bright

func speed_test() -> void:
	if bench or phase != "title": return
	bench = Bench.new(self); if Game.testing: bench.hurry = .03
	add_child(bench); menu._build(); var ok: bool = await bench.run(); benched = bench.short if ok else []; bench.queue_free(); bench = null
	if menu.page == "bench": menu._build()

# --- a photo ------------------------------------------------------------------
func photo(on: bool) -> void:
	if on: menu.close(true); photo_on = true; add_child(Photo.new(self)); get_tree().paused = true
	else: photo_on = false; get_tree().paused = false
