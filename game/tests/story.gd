extends Node
## A robot lives the first days: cares for Biscuit, rides, chooses a foal, sleeps, buys, and enters a class.
var m: Node
func ok(b: bool, t: String) -> void: print(("ok   " if b else "FAIL ") + t); if not b: bad += 1
var bad := 0
func w(s: float) -> void: await get_tree().create_timer(s).timeout
func _ready() -> void:
	m = Game.main; Game.S.name = "Unicorn"; m.start(); await w(.5); var L: Life = m.life; var P: Places = Game.world.places; var pl: Player = m.pl; var T: Tale = m.tale; ok(L.herd.size() == 1, "Biscuit is there"); await T.meet(L.folk.gran); ok(T.n == 1, "Gran talked"); var b: Steed = L.herd.values()[0]; var st: Dictionary = b.get_meta("stall")
	pl.put(P.at(st.front.x, st.front.z), 0.0); await w(.6); print(L.opts_.map(func(q): return q[1]), " stand ", pl.position.distance_to(b.position), " free ", m.can_move(), m.menu.page, m.phase); await L.groom(b); await w(.3); ok(b.D.clean > 80 and T.n == 2, "groomed %d %d" % [b.D.clean, T.n]); L.fetch("hay"); await w(.3); L.feed(b, "hay"); await w(.3); ok(T.n == 3, "fed"); await L.muck(b); L.ride(b); await w(1.6); ok(pl.mode == "ride", "mounted " + pl.mode); await w(1.5); ok(T.n == 4, "story after the ride %d" % T.n)
	b.put(P.at(-4, 10), PI); m.ctl.fake = {"move": Vector2(0, -1), "go": .5}; await w(4.0); ok(b.position.distance_to(P.at(-4, 10)) > 14.0, "rides %.1f m" % b.position.distance_to(P.at(-4, 10))); ok(m.ctl.hums > 12, "hoofbeats felt %d" % m.ctl.hums); m.ctl.fake = {}; L.travel("stud"); await w(2.0); ok(b.position.distance_to(P.at(268, 326)) < 5, "at the stud"); pl.get_off(); await w(1.0); ok(pl.mode == "foot", "on foot"); await T.meet(L.folk.hettie); await w(.2); ok(m.menu.page == "foals", "foals page"); ok(L.foals.size() == 10, "foals"); ok(L.foals[6][0].h.look.horn, "a small secret"); m.menu.remember.foal = 6; m.menu._build(); L.adopt(6, 0); await w(.2); ok(m.menu.page == "name", "name page"); m.menu.typed = "Starlight"; m.menu._named(); await w(3.0); ok(T.n == 6 and L.herd.size() == 2, "foal home %d" % T.n)
	var f: Steed = L.herd.values()[1]; ok(f.position.distance_to(pl.position) < 5, "beside it"); L.fetch("hay"); L.feed(f, "hay"); await w(.3); L.lead(f); await w(.1); pl.auto_ = Vector2(0, .4); await w(3.0); pl.auto_ = Vector2.ZERO; ok(f.position.distance_to(pl.position) < 4.0, "follows on the rope %.1f" % f.position.distance_to(pl.position)); L.let_go()
	for i in 12:
		for s: Steed in L.herd.values(): s.D.food = 95.0; s.D.water = 95.0; s.D.clean = 90.0; s.D.bed = 90.0; s.D.joy = 90.0
		await L.sleep(); await w(.2)
	ok(f.D.look.age >= .68, "grown %.2f" % f.D.look.age); print("story ", T.n); T.n = 11; L.ride(f); await w(4.5); ok(pl.steed == f, "rides the foal"); ok(T.n == 12, "first ride %d" % T.n); L.whistle(); pl.get_off(); await w(1.5); Game.S.coins = 9000
	for k in Words.PRICE: m.menu._buy(k, Words.PRICE[k])
	for p in ["pause", "options", "book", "shop", "classes", "class", "you", "tack", "map", "house", "feed", "credits", "foals", "name", "update", "trouble", "journeys", "dog", "pair"]:
		m.menu.open(p); await get_tree().process_frame
		if Menu.TABS.has(p): for i in Menu.TABS[p].size(): m.menu._tab(i); await get_tree().process_frame
		if p == "tack": m.menu._gear("saddle", "western"); m.menu._coat("dye", "ff7ab8")
		if p == "you": for i in 5: m.menu._dice()
		if p == "name": m.menu.naming = f.D; m.menu.typed = "Biscuit"; m.menu._named()
		else: m.menu.close()
		await get_tree().process_frame; ok(m.menu.page == "", "page " + p); await w(.1)
	Game.S.hour = 23.0; Game.world.set_time(23.0); pl.put(P.at(-330, -526), 0.0); await w(1.5); ok(T.uni != null, "something in the glade"); pl.auto_ = Vector2(0, -.45); var t := 0.0; while pl.position.distance_to(T.uni.position) > 2.6 and t < 40.0: await w(.2); t += .2
	pl.auto_ = Vector2.ZERO; await w(1.6); ok(T.trust > .5, "trust %.2f after %.0f s" % [T.trust, t]); await T._friend(); m.menu.typed = "Moon"; m.menu._named(); ok(Game.S.horses.size() == 3, "a friend"); var js: Variant = JSON.parse_string(JSON.stringify(Game.S)); var s: Dictionary = Game.whole(js, Game.FRESH); ok(s.horses.size() == 3, "saves")
	print("RESULT ", "ok" if bad == 0 else "%d failed" % bad); get_tree().quit()
