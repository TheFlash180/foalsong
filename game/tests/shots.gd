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
func hold(fov: float, f: Callable) -> void:
	m.cam.held = func(c: Camera3D, _d: float) -> void:
		var a: Array = f.call(); c.fov = fov; c.look_at_from_position(a[0], a[1])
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
			"notice":
				h.put(P.at(-2, 20), PI * .2); h.busy = "wait"; h.graze = 0.0; h.set_meta("t", 9.0); pl.put(h.position + h.fwd() * 2.2 + h.global_basis.x.normalized() * 2.0, 0.0); await w(2.2); m.cam.yaw = h.yaw + PI - .5; m.cam.pitch = -.1; await w(.1); await pic(s)
			"rope", "rope2":
				var fq: Steed = h if s == "rope" else L.herd.values()[-1]; fq.put(P.at(-2, 20), PI * .2); pl.put(h.position + h.fwd() * .9 + h.global_basis.x.normalized() * -1.0, h.yaw); L.lead(fq); await w(.3); m.ctl.fake.move = Vector2(0, -.6); m.cam.yaw = h.yaw; await w(1.4); m.cam.yaw = h.yaw + PI * .62; m.cam.pitch = -.1; await w(1.0); await pic(s); m.ctl.fake.clear(); L.let_go()
			"mane", "mane2", "mane3":
				h.put(P.at(-2, 20), PI * .2); h.busy = "held"; h.graze = 0.0; await w(.5); m.hud.root.visible = false; var nk := h.h.global_transform * h.h.anim.by("neck1", Vector3.ZERO); var ba := h.fwd(); var si := h.global_basis.x.normalized(); var fr: Vector3 = {"mane": nk - ba * 1.3 + Vector3(0, 1.0, 0) + si * .25, "mane2": nk + si * 1.7 + Vector3(0, .25, 0), "mane3": nk - si * 1.5 + ba * .6 + Vector3(0, .5, 0)}[s]; m.cam.held = func(c: Camera3D, _d: float): c.fov = 50; c.look_at_from_position(fr, nk + ba * .25 + Vector3(0, .1, 0))
				await w(.3); await pic(s); m.cam.held = Callable(); m.hud.root.visible = true
			"rain":
				L.rain = 1.0; L.rain_to = 1.0; L.rain_for = 900.0; Game.world.set_time(Game.S.hour, 1.0); await w(2.0); await pic(s)
			"corner":
				pl.put(P.at(22, -17.2), 0.0); await w(.2); m.cam.yaw = 0.0; m.cam.pitch = -.15; m.cam.idle = 0.0; await w(.8); m.cam.idle = 0.0; await pic(s)
			"stroke3":
				h.put(P.at(-2, 20), PI * .2); h.busy = "wait"; h.graze = 0.0; pl.put(h.position + h.fwd() * 1.75, 0.0); await w(.2); L.pat(h); await w(.9); m.cam.yaw = h.yaw + PI * .5; m.cam.pitch = -.1; m.cam.idle = 0.0; pl.fond_t = 1.0; await w(.15); await pic(s)
			"stroke", "stroke2":
				h.put(P.at(-2, 20), PI * .2); h.busy = "wait"; h.graze = 0.0; var fo := h.fwd(); var ri := h.global_basis.x.normalized() * (-1.0 if s == "stroke" else 1.0); pl.put(h.position + fo * .35 + ri * .95, 0.0); await w(.2); L.pat(h); await w(.9); m.cam.yaw = h.yaw + PI + (-.9 if s == "stroke" else .9); m.cam.pitch = -.1; m.cam.zoom = .8; m.cam.idle = 0.0; m.cam.near_ = 1.0; pl.fond_t = 1.0; await w(.15); await pic(s); m.cam.zoom = 1.0
			"yard": pl.put(P.at(-14, -6), -PI * .4); m.cam.snap(); await w(.8); pl.auto_ = Vector2(.9, -.1); await w(.8); await pic(s); pl.auto_ = Vector2.ZERO
			"gran": pl.put(P.at(-24.6, -21.2), PI * .5); m.cam.snap(); await w(.6); m.talk.say("Gran", ["There you are, Unicorn! Up with the larks. That's how the farm got its name."], L.folk.gran); await w(.1); await pic(s)
			"barn": var st: Dictionary = h.get_meta("stall"); pl.put(P.at(st.front.x, st.front.z), atan2(-(st.at.x - st.front.x), -(st.at.z - st.front.z))); m.cam.snap(); await w(1.0); await pic(s)
			"groom": var st: Dictionary = h.get_meta("stall"); pl.put(P.at(st.front.x, st.front.z), 0.0); q.clean = 30.0; Game.testing = false; L.groom(h); await w(1.2); await pic(s); Game.testing = true; await w(2.0)
			"mount", "mount2", "mount3", "mount4", "mount5", "mount6":
				if pl.mode == "ride": pl.get_off(); await w(1.3)
				h.put(P.at(-2, 20), PI * .2); pl.put(P.at(-3.2, 20.6), 0); L.ride(h); var k := [.05, .18, .42, .62, .78, .97][["mount", "mount2", "mount3", "mount4", "mount5", "mount6"].find(s)] as float; while pl.mode == "up" and (pl.t < .3 or pl.who.anim.climb < k): await get_tree().process_frame
				m.cam.yaw = PI * .2 - 1.9; m.cam.pitch = -.08; m.cam.zoom = .62; m.cam.dist = 2.8; m.cam.idle = 0.0; pl.set_process(false); await w(.25); await pic(s); pl.set_process(true); m.cam.zoom = 1.0; await w(1.6)
			"turn", "turn2", "turn3":
				# a gallop, then the stick to the side or back: just after, and when it is round
				L.tack_up(h); h.put(P.at(-60, 150), -PI * .5 - .5); pl.sit(h); m.cam.snap(); m.ctl.pad = true; m.ctl.fake = {"move": Vector2(0, -1), "go": .9}; await w(3.0); m.ctl.fake.move = Vector2(1, 0) if s == "turn" else Vector2(0, 1); await w({"turn": .7, "turn2": .8, "turn3": 2.2}[s]); await pic(s); m.ctl.fake.clear()
			"ride", "gallop", "canter": L.tack_up(h); h.put(P.at(-60, 150), -PI * .5 - .5); pl.sit(h); m.cam.snap(); m.ctl.fake = {"move": Vector2(0, -1), "go": 1.0 if s == "gallop" else .4 if s == "canter" else 0.0}; await w(3.4); await pic(s); m.ctl.fake = {}
			"foals": pl.put(P.at(280, 331), 0); m.here = "stud"; L.make_foals(); m.menu.remember.foal = int(Game.opt("foal", "2")); m.menu.open("foals"); await w(1.4); await pic(s); m.menu.close()
			"hair0", "hair1", "hair2", "hair3", "hair4", "hair5", "hair6", "hair7", "hair8":
				Game.S.rider.hair = Person.HAIRS.keys()[int(s.right(1))]; Game.S.rider.hair_col = Words.HAIR[int(Game.opt("dye", "3"))][1]; L.turn = float(Game.opt("turn", "0")); m.menu.remember.you_tab = 3; m.menu.open("you"); L.turn = float(Game.opt("turn", "0")); await w(1.0); if Game.has("hour"): L.set_process(false); Game.world.set_time(float(Game.opt("hour"))); await w(.2)
				await pic(s); m.menu.close()
			"face0", "face1", "face2", "face3", "face4", "face5", "face6", "face7", "lips0", "lips1", "lips2", "lips3":
				m.menu.open("you"); m.menu._tab(2); m.menu._take_face(Person.READY.keys()[int(s.right(1))]); if s.begins_with("lips"): Game.S.rider.lips = 1.0; Game.S.rider.lids = 1.0; Game.S.rider.blush = .8; Game.S.rider.lip = Words.LIPS[[5, 3, 7, 2][int(s.right(1))]][1]; Game.S.rider.lid = Words.LIDS[int(s.right(1)) + 2][1]; Game.S.rider.shapes.merge({"chin": [1.0, -1.0, .8, -.8][int(s.right(1))], "face_length": [1.0, -1.0, .6, -.6][int(s.right(1))]}, true); m.menu._dress()
				await w(.9); await pic(s); m.menu.close()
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
			"dog", "stick", "dogride", "dogpage", "shoe", "pair", "fair", "warmup", "honour", "pin", "meetdog":
				Game.S.dog.name = "" if s == "meetdog" else "Pip"
				match s:
					"meetdog": pl.put(P.at(-21.4, -13.4), 0.1); m.cam.snap(); await w(1.2); await pic(s)
					"dog": pl.put(P.at(-4, 20), -.6); m.cam.snap(); L.dog.put(P.at(-3.2, 17.4), 2.6); await w(5.0); await pic(s)
					"stick": pl.put(P.at(-4, 20), -.6); m.cam.snap(); L.dog.heel(); await w(.6); L.dog.toss(); await w(1.3); await pic(s); await w(4.0)
					"dogride": L.tack_up(h); h.put(P.at(-60, 150), -PI * .5 - .5); pl.sit(h); L.dog.heel(); m.cam.snap(); m.ctl.fake = {"move": Vector2(0, -1), "go": .55}; await w(3.6); hold(42, func(): return [h.position + h.fwd() * 4.6 + h.global_basis.x * 4.0 + Vector3(0, .9, 0), h.position + Vector3(0, .9, 0)]); await w(.2); await pic(s); m.cam.held = Callable(); m.ctl.fake = {}
					"dogpage": pl.put(P.at(-22, -12), 0.0) if pl.mode == "foot" else null; L.dog.put(P.at(-20.4, -10.5), 2.0); m.menu.open("dog"); await w(1.0); await pic(s); m.menu.close()
					"shoe": var n: Node3D = L.shoes.l[3]; pl.put(n.position + Vector3(1.5, 0, 3.4), .25) if pl.mode == "foot" else h.put(n.position + Vector3(1.5, 0, 5.0), .25); L.dog.put(n.position + Vector3(-1.6, 0, 1.9), 0.0); m.cam.snap(); await w(2.4); await pic(s)
					"pair": m.menu.open("pair"); await w(.9); await pic(s); m.menu.close()
					"fair", "warmup": Game.S.hour = 10.5; Game.world.set_time(10.5); var to := P.at(345, -90) if s == "fair" else P.at(338, -160); var fr := P.at(331, -72) if s == "fair" else P.at(312, -136); pl.put(P.at(329, -80), 2.0) if pl.mode == "foot" else h.put(P.at(331, -74), 3.6); hold(46, func(): return [fr + Vector3(0, 2.0, 0), to + Vector3(0, .8, 0)]); await w(9.0); await pic(s); m.cam.held = Callable()
					"pin": L.tack_up(h); h.put(P.at(-2, 20), 0.0); Pin.give(h, 3); hold(30, func(): return [h.position + Vector3(-2.2, 1.9, -2.6), h.position + Vector3(0, 1.75, -1.0)]); await w(1.0); await pic(s); m.cam.held = Callable()
					"honour": Game.S.on = 1; L.enter("barrels", 0); await w(2.0); var c: Contest = m.contest; c.time = 5.0; c.limit = 60.0; c.finish(); await w(.6); m.menu.close(); c.honour(); await w(5.0); await pic(s); await w(12.0)
			"glade": Game.S.hour = 23.0; Game.world.set_time(23.0); pl.put(P.at(-330, -548), 0.0); m.cam.snap(); await w(1.5); await pic(s)
			"uni":
				if pl.mode == "ride": pl.get_off(); pl._down(1.0)
				m.tale.n = 13; Game.S.unicorn = false; Game.S.hour = 23.0; Game.world.set_time(23.0); pl.put(P.at(-330, -528), 0.0); m.cam.snap(); await w(3.0); pl.put(P.at(-328.6, -554.6), .25); m.cam.snap(); m.cam.pitch = -.05; await w(2.0); await pic(s)
			"high": await run("high", 2, func(c: Contest): return c.s.position.distance_to(c.wall_.position) < 12.0 and c.phase == "run"); await pic(s); m.contest.leave(true)
			"jump3": await run("jump", 3, func(c: Contest): return c.i >= 2 and Hurdle.ahead(c.s, 9.0) != null and Hurdle.ahead(c.s, 9.0).dist(c.s) < 5.0); await pic(s); m.contest.leave(true)
			"cross3": await run("cross", 2, func(c: Contest): return c.i >= 3 and Hurdle.ahead(c.s, 9.0) != null); await pic(s); m.contest.leave(true)
			"race2": await run("race", 0, func(c: Contest): return c.time > 3.2); await pic(s); m.contest.leave(true)
			"paddock":
				Game.S.hour = 9.0; Game.world.set_time(9.0); h.put(P.at(-2, 20), PI * .2); m.cam.held = func(c: Camera3D, _d: float): var o: Vector3 = h.position; c.look_at_from_position(o + Vector3(2.6, 1.7, -3.4), o + Vector3(0, 1.1, 0))
				await w(1.0); await pic(s); m.cam.held = Callable()
			"night": Game.S.hour = 21.0; Game.world.set_time(21.0); pl.put(P.at(-6, 6), -.9); m.cam.snap(); await w(1.5); await pic(s)
	get_tree().quit()
