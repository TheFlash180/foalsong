extends Node
## Pictures of the game as it is played: --shots=title,yard,… --out=dir
var m: Node
var out := ""
func w(s: float) -> void: await get_tree().create_timer(s).timeout
# the farm is not drawn while the game only runs on to the next picture (needs --fixed-fps, tools/shots.sh gives it)
func pic(n: String) -> void:
	print("pic ", n, " at ", Time.get_ticks_msec())
	if DisplayServer.get_name() == "headless": return
	get_viewport().disable_3d = false; for i in 5: await get_tree().process_frame
	await RenderingServer.frame_post_draw;  get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n]); print(n, "  draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)); get_viewport().disable_3d = true
func run(k: String, l: int, until: Callable, f := {}) -> void:
	Game.S.on = 1; L.enter(k, l); var c: Contest = m.contest; if f.has("bot"): c.bot = f.bot
	var t := 0.0; while t < 60.0 and not until.call(c): await get_tree().process_frame; t += get_process_delta_time()
var L: Life
func _ready() -> void:
	m = Game.main; out = Game.opt("out"); L = m.life; var P: Places = Game.world.places; var pl: Player = m.pl; Game.S.name = "Unicorn"; Game.S.story = 9; Game.S.coins = 480; Game.S.rider.top_kind = 1; Game.S.rider.hat = "helmet"; Game.S.rider.bottom = "breeches"; Game.S.rider.boots = "tallboots"; pl.who.setup(Game.S.rider); m.start(); get_viewport().disable_3d = true; await w(.2); Game.opts["bot"] = "1"
	var q := Game.add_horse("Marigold", Horse.fresh().merged({"tack": Tack.bare(), "coat": Game.opt("coat", "chestnut"), "face": "Blaze", "socks": ["sock", "none", "stocking", "sock"], "seed": 5}, true), 1.0); q.clean = 96.0; for k in q.skill: q.skill[k] = 40.0
	q.gear = {"pad": "2c8a88", "trim": "f2e8d4"}; var h := L.bring(q); L.set_meta("foal", q.id); Game.S.medals = {"jump": [3, 2, 0, 0, 0], "barrels": [1, 0, 0, 0, 0], "race": [2, 0, 0, 0, 0]}
	for s in Game.opt("shots").split(","):
		match s:
			"title": m.phase = "title"; m.title(); await w(3.2); await pic(s); m.menu.page = ""; m.menu.root.visible = false; m.cam.held = Callable(); m.phase = "play"; m.pl.frozen = false; m.hud.hidden = false; m.hud.root.visible = true; Game.world.set_time(9.0); Game.S.hour = 9.0
			"yard": pl.put(P.at(-14, -6), -PI * .4); m.cam.snap(); await w(.8); pl.auto_ = Vector2(.9, -.1); await w(.8); await pic(s); pl.auto_ = Vector2.ZERO
			"gran": pl.put(P.at(-24.6, -21.2), PI * .5); m.cam.snap(); await w(.6); m.talk.say("Gran", ["There you are, Unicorn! Up with the larks. That's how the farm got its name."], L.folk.gran); await w(.1); await pic(s)
			"barn": var st: Dictionary = h.get_meta("stall"); pl.put(P.at(st.front.x, st.front.z), atan2(-(st.at.x - st.front.x), -(st.at.z - st.front.z))); m.cam.snap(); await w(1.0); await pic(s)
			"groom": var st: Dictionary = h.get_meta("stall"); pl.put(P.at(st.front.x, st.front.z), 0.0); q.clean = 30.0; Game.testing = false; L.groom(h); await w(1.2); await pic(s); Game.testing = true; await w(2.0)
			"mount": h.put(P.at(-2, 20), PI * .2); pl.put(P.at(-2.8, 20.4), 0); m.cam.snap(); L.ride(h); await w(.45); await pic(s); await w(1.0)
			"ride", "gallop", "canter": L.tack_up(h); h.put(P.at(-60, 150), -PI * .5 - .5); pl.sit(h); m.cam.snap(); m.ctl.fake = {"move": Vector2(0, -1), "go": 1.0 if s == "gallop" else .4 if s == "canter" else 0.0}; await w(3.4); await pic(s); m.ctl.fake = {}
			"foals": pl.put(P.at(280, 331), 0); m.here = "stud"; L.make_foals(); m.menu.remember.foal = int(Game.opt("foal", "2")); m.menu.open("foals"); await w(1.4); await pic(s); m.menu.close()
			"you", "tack", "classes", "class", "map", "shop", "book", "name", "pause", "options", "feed", "house":
				if s == "name": m.menu.naming = q
				if pl.mode == "ride": pl._down(1.0) if false else null
				m.menu.open(s); m.menu._tab(int(Game.opt("tab", "0"))) if Menu.TABS.has(s) else null; await w(.9); await pic(s); m.menu.close()
			"jump": await run("jump", int(Game.opt("level", "1")), func(c: Contest): return c.i >= 1 and c.s.air and absf(c.s.position.x - c.steps[1].at.x) < .9); await pic(s); m.contest.leave(true)
			"result": await run("barrels", 0, func(c: Contest): return m.menu.page == "result"); await w(1.0); await pic(s); m.menu._leave_class()
			"race": await run("race", 1, func(c: Contest): return c.time > 9.0); await pic(s); m.contest.leave(true)
			"start": await run("race", 1, func(c: Contest): return c.phase == "run"); await pic(s); m.contest.leave(true)
			"chase": await run("chase", 1, func(c: Contest): return c.time > 7.0 and c.s.air); await pic(s); m.contest.leave(true)
			"dressage", "trail", "rings", "archery", "poles", "flags", "barrels", "cross", "high", "endurance", "reining", "hand": await run(s, 1, func(c: Contest): return c.time > float(Game.opt("t", "7"))); await pic(s); m.contest.leave(true)
			"glade": Game.S.hour = 23.0; Game.world.set_time(23.0); pl.put(P.at(-330, -548), 0.0); m.cam.snap(); await w(1.5); await pic(s)
			"uni":
				if pl.mode == "ride": pl.get_off(); pl._down(1.0)
				m.tale.n = 13; Game.S.unicorn = false; Game.S.hour = 23.0; Game.world.set_time(23.0); pl.put(P.at(-330, -528), 0.0); m.cam.snap(); await w(3.0); pl.put(P.at(-328.6, -554.6), .25); m.cam.snap(); m.cam.pitch = -.05; await w(2.0); await pic(s)
			"high": await run("high", 2, func(c: Contest): return c.s.position.distance_to(c.wall_.position) < 12.0 and c.phase == "run"); await pic(s); m.contest.leave(true)
			"jump3": await run("jump", 3, func(c: Contest): return c.i >= 2 and Hurdle.ahead(c.s, 9.0) != null and Hurdle.ahead(c.s, 9.0).dist(c.s) < 5.0); await pic(s); m.contest.leave(true)
			"cross3": await run("cross", 2, func(c: Contest): return c.i >= 3 and Hurdle.ahead(c.s, 9.0) != null); await pic(s); m.contest.leave(true)
			"race2": await run("race", 0, func(c: Contest): return c.time > 3.2); await pic(s); m.contest.leave(true)
			"paddock": Game.S.hour = 9.0; Game.world.set_time(9.0); m.cam.held = func(c: Camera3D, _d: float): var o: Vector3 = L.herd.values()[1].position; c.look_at_from_position(o + Vector3(2.6, 1.7, -3.4), o + Vector3(0, 1.1, 0)); await w(1.0); await pic(s); m.cam.held = Callable()
			"night": Game.S.hour = 21.0; Game.world.set_time(21.0); pl.put(P.at(-6, 6), -.9); m.cam.snap(); await w(1.5); await pic(s)
	get_tree().quit()
