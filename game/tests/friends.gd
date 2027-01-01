extends Node
## The dog, the horseshoes, a foal of her own, the showground between classes, and the lap of honour.
var m: Node
var bad := 0
func ok(b: bool, t: String) -> void: print(("ok   " if b else "FAIL ") + t); if not b: bad += 1
func w(s: float) -> void: await get_tree().create_timer(s).timeout
func _ready() -> void:
	m = Game.main; Game.S.name = "Unicorn"; Game.S.story = 14; Game.S.coins = 5000; m.start(); await w(.5); var L: Life = m.life; var P: Places = Game.world.places; var pl: Player = m.pl; var b: Steed = L.herd.values()[0]; b.D.look.age = 1.0; var g: Dog = L.dog
	ok(not g.tame(), "a dog without a name"); pl.put(g.position + Vector3(0, 0, 1.4), 0.0); await w(.3); ok(L.opts_.any(func(q): return q[1] == "Say hello to the dog"), "the words offer it %s" % str(L.opts_.map(func(q): return q[1]))); await m.tale.meet_dog(); ok(m.menu.page == "name", "name page"); m.menu.typed = "Pip"; m.menu._named(); await w(.3); ok(g.goes() and m.menu.page == "", "named")
	pl.put(P.at(-4, 20), 0.0); pl.auto_ = Vector2(0, 1); await w(6.0); pl.auto_ = Vector2.ZERO; await w(5.0)
	pl.auto_ = Vector2.ZERO; ok(g.position.distance_to(pl.position) < 5.0, "comes along %.1f" % g.position.distance_to(pl.position)); var st := 0.0; for i in 90: if st < .6: await w(.1); st = maxf(st, g.body.sit)
	ok(st >= .6, "sits %.2f" % st)
	g.toss(); var t := 0.0; while g.stick and t < 16.0: await w(.1); t += .1
	ok(g.stick == null and g.position.distance_to(pl.position) < 3.0, "brings the stick back in %.1f s" % t)
	pl.put(P.at(-4, 60), PI); b.put(P.at(-4, 62), PI); L.tack_up(b); pl.sit(b); g.heel(); m.ctl.fake = {"move": Vector2(0, 1), "go": .55}; var far := 0.0
	for i in 80: await w(.1); far = maxf(far, g.position.distance_to(b.position))
	m.ctl.fake = {}; ok(far < 16.0, "runs beside the horse, never more than %.1f m off" % far)
	for i in Shoes.AT.size(): var p := Shoes.place(Game.world, i); ok(Game.world.solids.vacant(p.x, p.z, .6) and Game.world.depth(p.x, p.z) < .1 and Vector2(p.x - Shoes.AT[i][0], p.z - Shoes.AT[i][1]).length() < 12.0, "horseshoe %d at %.0f, %.0f" % [i, p.x, p.z]) if true else null
	var n: Node3D = L.shoes.l[3]; b.put(P.at(n.position.x + 12.0, n.position.z), PI * .5); g.heel(); await w(1.6); ok(g.hunt != null, "the dog smells it"); b.put(P.at(n.position.x + 1.0, n.position.z), 0.0); await w(.4); ok(Game.S.shoes == [3], "found one %s" % str(Game.S.shoes))
	while L.shoes.l.size(): L.shoes.take(L.shoes.l[0])
	ok(Game.owns("gold") and Game.S.shoes.size() == 24, "all of them"); await w(.2); L.bring_out(b.id); b.D.gear.leather = "gold"; L.put_back()
	# a foal of two
	m.menu.open("pair"); await w(.1); ok(m.menu.page == "pair", "the page for two"); var s0: int = Game.S.horses.size(); var ss := L.sires(); L.expect(b.D, ss[2], 650); ok(Game.S.jobs.has("due"), "expected: " + L.due_text()); ok(m.menu.page == "", "page closed"); m.menu.open("book"); await w(.1); m.menu.close()
	for i in 4: await L.sleep(); await w(.1)
	await w(4.0); ok(Game.S.horses.size() == s0 + 1, "born"); var c: Dictionary = Game.S.horses[-1]; print("     ", Coats.kind(c.look).name, ", ", c.look.coat, ", ", Coats.kind(c.look).stats); t = 0.0
	while m.menu.page != "name" and t < 20.0: await w(.2); t += .2
	ok(m.menu.page == "name" and m.menu.naming == c, "asks for its name"); m.menu.typed = ""
	for q in "Dewdrop": var e := InputEventKey.new(); e.unicode = q.unicode_at(0); e.keycode = OS.find_keycode_from_string(q.to_upper()); e.pressed = true; get_viewport().push_input(e); await w(.05)
	var en := InputEventKey.new(); en.keycode = KEY_ENTER; en.physical_keycode = KEY_ENTER; en.pressed = true; get_viewport().push_input(en); await w(.05); en = en.duplicate(); en.pressed = false; get_viewport().push_input(en); await w(.4); ok(m.menu.page != "name", "typed on the keyboard, ended with Enter"); ok(c.name == "Dewdrop" and L.herd[c.id].get_meta("stall").plate.text == "Dewdrop", "on the stall door"); var js: Variant = JSON.parse_string(JSON.stringify(Game.S)); var sv: Dictionary = Game.whole(js, Game.FRESH); ok(sv.shoes.size() == 24 and sv.dog.name == "Pip" and sv.horses[-1].look.cross == c.look.cross, "saves")
	_saves()
	var r := RandomNumberGenerator.new(); r.seed = 4; for i in 60: var l := Coats.child(r, Horse.random(r), Horse.random(r)); var q := Coats.child(r, l, Horse.random(r)); if Coats.kind(q).stats.size() != 5 or not Coats.COATS.has(q.coat): ok(false, "odd foal " + str(q))
	# the showground
	L.arrive("show"); pl.put(P.at(345, -100), 0.0) if pl.mode == "foot" else b.put(P.at(345, -100), 0.0); Game.S.hour = 11.0; await w(6.0); ok(L.fair.people.size() == 7 and L.fair.riders.size() == 3, "people and riders"); var mv := 0.0
	for s in L.fair.riders: ok(absf(s.position.x - 338) < 26.0 and absf(s.position.z + 160) < 20.0 and s.speed > 1.0, "rider in the ring at %.1f m/s" % s.speed)
	Game.S.on = Game.S.horses.find(b.D); L.enter("barrels", 0, false); await w(2.0); var k: Contest = m.contest; ok(L.fair.people.is_empty(), "room for the class"); k.time = 5.0; k.limit = 60.0; k.finish(); await w(.6); ok(k.medal == 3 and m.menu.page == "result", "gold"); ok(b.get_children().any(func(x): return x is Pin), "a rosette on the bridle"); m.menu.close(); k.honour(); await w(8.0); ok(b.speed > 3.0, "round for everybody, %.1f m/s" % b.speed); await w(9.0); ok(m.contest == null and not pl.frozen and not m.cam.held.is_valid(), "and home again")
	print("RESULT ", "ok" if bad == 0 else "%d failed" % bad); get_tree().quit()

## what is written is what is read, to the last field; and a story an old version spoilt is made whole
func _saves() -> void:
	var m0 = Game.main; Game.dirty = false; m0.remember(); ok(Game.dirty and Game.S.at.size() == 4, "leaving to the title keeps where you are")
	Game.S.medals = {"jump": [3, 2, 0, 0, 0], "race": [1, 0, 0, 0, 0]}; Game.S.best = {"jump0": 41.25, "race0": 90.5}; Game.S.jobs.eggs = 3; Game.S.jobs.due = {"day": 9, "look": Game.S.horses[0].look, "skill": {"jump": 3.5}, "of": ["a", "b"]}; var f := FileAccess.open(Game.path(3), FileAccess.WRITE); f.store_string(JSON.stringify(Game.S)); f.close(); var b: Dictionary = Game._read(3); ok(same(Game.S, b, "S"), "a story comes back exactly as it was written")
	var h: Array = Game.S.horses.duplicate(true); var old: Dictionary = Game.S.duplicate(true); old.jobs = {}; old.horses = h.map(func(q): return {"bed": q.bed}); f = FileAccess.open(Game.path(3), FileAccess.WRITE); f.store_string(JSON.stringify(old)); f.close(); b = Game._read(3); ok(b.horses[0].name == "Biscuit" and b.horses[0].look.coat == "palomino" and b.horses[0].id == 1 and b.horses[1].id == 2 and b.jobs.lost.size() == h.size() - 1, "a spoilt story is mended"); DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.path(3))); Game.S.jobs.erase("due")
func same(a: Variant, b: Variant, at: String) -> bool:
	if a is Dictionary:
		if not b is Dictionary: print("  not a dictionary: ", at); return false
		for k in a:
			if not b.has(k): print("  missing: ", at, ".", k); return false
			if not same(a[k], b[k], at + "." + str(k)): return false
		return true
	if a is Array:
		if not b is Array or a.size() != b.size(): print("  another length: ", at); return false
		for i in a.size(): if not same(a[i], b[i], at + "[%d]" % i): return false
		return true
	if a is float or a is int:
		if absf(a - b) > .001: print("  another number: ", at, " ", a, " ", b); return false
		else: return true
	if a != b: print("  different: ", at, " ", a, " ", b)
	return a == b
