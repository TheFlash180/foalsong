extends Node
## Every class left halfway, and the lap of honour: nothing may stay behind, and she must be able to go on.
var bad := 0
var m: Node
func ok(b: bool, t: String) -> void: print(("ok   " if b else "FAIL ") + t); if not b: bad += 1
func w(s: float) -> void: await get_tree().create_timer(s).timeout
## a stall door that stands open is not in the list of walls
func open_() -> int:
	var n := 0
	for l in Game.world.places.stalls.values():
		for st in l: if not Game.world.solids.all.has(st.solid): n += 1
	return n
func count() -> Dictionary: return {"on her": m.pl.who.get_child_count(), "walls": Game.world.solids.all.size() + open_(), "horses": Steed.all.size(), "fences": Hurdle.all.size(), "in the world": Game.world.places.get_child_count(), "main": m.get_child_count(), "life": m.life.get_child_count()}
func free_(what: String) -> void: ok(m.pl.is_processing() and not m.pl.frozen and not m.life.moving and m.contest == null and not m.cam.held.is_valid() and m.cam.tight == 0.0 and m.pl.who.anim.cheer == 0.0 and not m.pl.steed.ghost, what + ": free to go")
func _ready() -> void:
	m = Game.main; Game.S.name = "Unicorn"; Game.S.story = 14; Game.S.coins = 5000; m.start(); await w(.5)
	var L: Life = m.life; var b: Steed = L.herd.values()[0]; b.D.look.age = 1.0; var f := Game.add_horse("Foal", Horse.fresh().merged({"tack": Tack.bare()}), .3); L.bring(f); L.set_meta("foal", f.id); Game.S.on = 0
	L.arrive("show"); L.fair.set_process(false); await w(.3)
	for k: String in Contest.KINDS:
		L.enter(k, 0, false); await w(1.2); m.contest.leave(true); if k == "hand": L.let_go(); m.pl.settle(); m.pl.sit(b)
		await w(.2); var was := count()      # the first time some things are made once for all
		L.enter(k, 0, false); await w(1.2); var c: Contest = m.contest; ok(c.phase == "run", k + " began")
		for st in c.steps: if st.t == "do": st.f.call(); break
		await w(.2); c.leave(true); await w(.3); var now := count(); var d := []; for q in was: if was[q] != now[q]: d.append("%s %d -> %d" % [q, was[q], now[q]])
		ok(d.is_empty(), "%s left halfway %s" % [k, str(d)])
		if k != "hand": free_(k)
		else: L.let_go(); m.pl.settle(); m.pl.sit(b); await w(.1)
	# the lap of honour, left from the pause menu
	for again in [false, true]:
		L.enter("barrels", 0, false); await w(1.5); var c: Contest = m.contest; c.time = 5.0; c.limit = 60.0; c.finish(); await w(.6); m.menu.close(); c.honour(); await w(3.0); ok(c.phase == "honour", "a lap of honour")
		c.leave(again); if again: L.enter("barrels", 0, false); await w(1.5); ok(m.pl.is_processing() and not m.pl.frozen and not m.cam.held.is_valid(), "the class again after it"); m.contest.leave(true)
		await w(.4); free_("after the lap")
	# a foal on the way has its stall
	while Game.S.horses.size() < 9: L.bring(Game.add_horse("Other", Horse.fresh().merged({"tack": Tack.bare()}), 1.0))
	ok(L.room(), "room for a tenth"); L.expect(Game.S.horses[0], Game.S.horses[3], 300); ok(Game.S.jobs.has("due") and not L.room(), "and that is the foal"); Game.S.day += 9; ok(L.due_text().contains("in 1 night"), L.due_text()); ok(L._born().size() > 0 and Game.S.horses.size() == 10, "born"); ok(Game.world.places.stalls.home.size() >= 11, "%d stalls" % Game.world.places.stalls.home.size())
	# feed that nobody ate goes back, feed that was eaten does not
	m.pl.stand(); m.pl.settle(); Game.S.stock.hay = 5; L.fetch("hay"); ok(Game.S.stock.hay == 4, "hay in her arms"); m.pl.put_down(); ok(Game.S.stock.hay == 5, "and back"); L.fetch("hay"); L.feed(b, "hay"); ok(Game.S.stock.hay == 4 and m.pl.hold == "", "eaten"); L.fetch("hay"); L.fetch("oats"); ok(Game.S.stock.hay == 4, "changed for oats"); m.pl.put_down()
	# a walk to Willowmere before Gran has sent her there: no empty page of foals
	Game.S.story = 2; await m.tale.meet(L.folk.hettie); ok(not m.menu.is_open(), "Hettie sends her to Gran"); Game.S.story = 14
	# a medal from before the story asked for it
	Game.S.medals = {"jump": [3, 2, 1, 0, 0]}; Game.S.story = 12; m.tale.step("class", {"kind": "race", "level": 0, "medal": 0, "own": 1}); ok(Game.S.story == 13, "an old National medal counts")
	print("RESULT ", "ok" if bad == 0 else "%d failed" % bad); get_tree().quit()
