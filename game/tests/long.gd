extends Node
## A long evening and a long summer: the same things again and again. Nothing may pile up, and every horse must stay whole.
var m: Node
var bad := 0
func ok(b: bool, t: String) -> void: print(("ok   " if b else "FAIL ") + t); if not b: bad += 1
func w(s: float) -> void: await get_tree().create_timer(s).timeout
func count() -> Array: return [int(Performance.get_monitor(Performance.OBJECT_COUNT)), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), int(OS.get_static_memory_usage() / 1024)]
func again(name_: String, n: int, f: Callable, most := 3.0) -> void:
	for i in 2: await f.call()          # what is made once and kept
	await w(.5); var a := count(); for i in n: await f.call()
	await w(.5); var b := count(); var d := []; for i in 5: d.append((b[i] - a[i]) / float(n))
	ok(d[1] < most * .34 and d[3] < .5 and d[0] < most * 4.0 and d[4] < 60.0, "%s, %d times: each leaves %.1f objects, %.1f nodes, %.1f resources, %.1f strays, %.0f KB" % [name_, n, d[0], d[1], d[2], d[3], d[4]])
func _ready() -> void:
	m = Game.main; Game.S.name = "Unicorn"; Game.S.story = 14; Game.S.coins = 90000; m.start(); await w(.5); var L: Life = m.life; var P: Places = Game.world.places; var pl: Player = m.pl; var b: Steed = L.herd.values()[0]; b.D.look.age = 1.0
	var part := Game.opt("part", "a")
	if part == "a":
		for p in ["pause", "options", "book", "map", "shop", "classes", "tack", "you", "house", "feed"]: await again("page " + p, 10, func(): m.menu.open(p); await w(.05); m.menu.close(); await w(.05))
		await again("changes her clothes", 10, func(): m.menu.open("you"); m.menu.rider("top", "polo"); m.menu.rider("top", "shirt"); m.menu.rider("hat", "straw"); m.menu.rider("hat", "helmet"); m.menu.close(); await w(.05))
		await again("saddles", 10, func(): L.tack_up(b); await w(.05))
		await again("gets on and off", 6, func(): pl.stand(); b.put(P.at(-4, 16), 0.0); L.ride(b); await w(2.4); pl.get_off(); await w(2.0))
		await again("nights", 8, func(): await L.sleep(); await w(.3))
	if part == "b":
		for k in ["jump", "barrels", "race", "dressage", "cross", "trail", "rings", "hand"]:
			await again("class " + k, 3, func():
				Game.S.on = 0; L.set_meta("foal", b.id); L.enter(k, 0); while m.contest == null or m.contest.phase == "build": await w(.1)
				await w(.6); m.contest.leave(true); while m.contest: await w(.1)
				await w(.4), 12.0)
	if part == "c":
		for i in 7: var q := Game.add_horse("Foal %d" % i, Horse.random(RandomNumberGenerator.new()), .05); L.bring(q)
		for d in 45: await L.sleep(); while m.talk.on or m.menu.is_open(): m.menu.close(); await w(.1)
		var at := {}; var fine := true
		for s: Steed in L.herd.values():
			var D := s.D; at[s.get_meta("stall").at] = true
			for k in ["food", "water", "clean", "bed", "joy", "fit", "bond"]: if is_nan(D[k]) or D[k] < 0.0 or D[k] > 100.0: fine = false; print("  ", D.name, " ", k, " ", D[k])
			if D.look.age < 1.0 or s.busy != "stall" or s.ghost or s.position.distance_to(s.get_meta("stall").at) > 1.5: fine = false; print("  ", D.name, " age ", D.look.age, " ", s.busy, " ", s.position.distance_to(s.get_meta("stall").at))
		ok(fine, "every horse is whole and at home on day %d" % Game.S.day); ok(at.size() == L.herd.size(), "a stall each: %d for %d" % [at.size(), L.herd.size()])
		b.put(P.at(-4, 16), 0.0); L.ride(b); await w(2.5); Game.S.hour = 23.97; await w(12.0); ok(pl.mode == "foot" and Game.S.hour < 9.0 and not pl.frozen, "midnight in the saddle ends in bed: %s, %.1f h" % [pl.mode, Game.S.hour])
	print("RESULT ", "ok" if bad == 0 else "%d failed" % bad); get_tree().quit()
