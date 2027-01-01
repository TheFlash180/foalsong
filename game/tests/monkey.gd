extends Node
## A player who does anything at any moment: gets on and off, opens every page, presses whatever is there, travels, sleeps, adopts, enters classes and leaves them halfway.
## After every frame the world must still make sense. --seed=1 --steps=250
var m: Node
var pl: Player
var L: Life
var r := RandomNumberGenerator.new()
var bad := {}
var did := []
var since := {}
var done_ := {}
var ending := false
const LEAVE := ["Quit", "Leave to title", "Open the", "Speed", "Take a photo", "New story", "Stories", "Update", "Story", "Yes, begin", "Reset", "Options"]
func w(s: float) -> void: await get_tree().create_timer(s).timeout
func wrong(k: String, t := "") -> void:
	if not bad.has(k): bad[k] = 0; print("FAIL ", k, " ", t, "\n       after: ", " > ".join(did.slice(-9)))
	bad[k] += 1
## something that may be so for a moment, not for long
func lasts(k: String, on: bool, secs: float, dt: float, t := "") -> void:
	since[k] = since.get(k, 0.0) + dt if on else 0.0
	if since[k] > secs: wrong(k, t); since[k] = -30.0
func _process(dt: float) -> void:
	if pl == null or m.phase != "play" or ending: return
	if pl.healed: wrong("the rider had to be put right", str(pl.healed)); pl.healed = 0
	var on: Node = pl.who.get_parent(); var c: Contest = m.contest
	match pl.mode:
		"foot", "still":
			lasts("she walks without a body: it sits in a horse", on != pl, .1, dt, pl.mode); lasts("on foot but still has a saddle", pl.steed != null, .1, dt); lasts("on foot but folded as if riding", pl.who.anim.seated > .01, .2, dt)
		"ride": lasts("rides nothing", pl.steed == null, 0.0, dt); if pl.steed: lasts("rides, but is not on the horse", on != pl.steed.h, .1, dt); lasts("rides, halfway up", pl.who.anim.climb < 1.0, .1, dt); lasts("not held by the horse", pl.steed.h.rider != pl.who, .1, dt)
		"up", "down": lasts("neither up nor down for ever", not get_tree().paused, 4.0, dt, pl.mode)
	if not pl.mode in ["up", "down"]: since["neither up nor down for ever"] = 0.0
	lasts("she is far from where the game thinks", pl.who.is_inside_tree() and pl.who.global_position.distance_to(pl.at()) > 2.6, .15, dt, "%.1f m, %s" % [pl.who.global_position.distance_to(pl.at()), pl.mode])
	var calm: bool = not m.menu.is_open() and not m.talk.on and c == null and not L.moving and not L.taken and not m.photo_on
	lasts("she can't move any more", calm and pl.frozen, 9.0, dt); lasts("the picture stays black", calm and m.hud.black.modulate.a > .5, 4.0, dt); lasts("the camera never comes back", calm and m.cam.held.is_valid(), 2.0, dt); lasts("time stands still", get_tree().paused and not m.menu.is_open() and not m.photo_on, .2, dt); lasts("the day stands still", calm and L.paused_time, 2.0, dt)
	lasts("between two places for ever", L.moving, 14.0, dt); lasts("a class that never begins", c != null and c.phase == "build", 8.0, dt); lasts("mouse page without a choice", m.menu.is_open() and get_viewport().gui_get_focus_owner() == null and m.menu.page != "map", 1.0, dt, m.menu.page)
	if not pl.at().is_finite(): wrong("nowhere at all")
	var g: float = Game.world.level(pl.at().x, pl.at().z); lasts("under or over the ground", absf(pl.at().y - g) > .7 and not (pl.steed and pl.steed.air), .8, dt, "%.1f %s" % [pl.at().y - g, pl.at()])
	lasts("leads a horse that does not know it", pl.led != null and (pl.led.busy != "led" or pl.led == pl.steed), .2, dt, pl.led.busy if pl.led else "")
	var hs: Array = L.herd.values()
	for s: Steed in hs:
		var nm: String = s.D.name; lasts("led by nobody", s.busy == "led" and pl.led != s, .3, dt, nm); lasts("held by nobody", s.busy == "held" and calm and not pl.mode in ["up", "down"], 1.0, dt, nm); lasts("a ghost for ever", s.ghost and s.busy != "come" and c == null, 1.0, dt, nm); lasts("somebody else's rider", s.h.rider == pl.who and s != pl.steed, .2, dt, nm)
		var y: float = Game.world.level(s.position.x, s.position.z); lasts("a horse off the ground", absf(s.position.y - y) > .8 and not s.air, .8, dt, nm); if not s.position.is_finite(): wrong("a horse nowhere")
		for o: Steed in hs: if o.id > s.id and o.position.distance_to(s.position) < .5: lasts("two horses in one place", true, 3.0, dt, nm + ", " + o.D.name + " " + s.busy + " " + o.busy)
func tap(a: String) -> void: m.ctl.fake[a + "!"] = true; await get_tree().process_frame; await get_tree().process_frame; m.ctl.fake.erase(a + "!")
## the things that went wrong once, each on purpose
func known() -> void:
	var P: Places = Game.world.places; var b: Steed = L.herd[1]; var c: Steed = L.herd[2]; var f: Steed = L.herd[3]; var quiet := func(): while L.moving or m.talk.on or m.menu.is_open() or pl.mode in ["up", "down"]: m.menu.close(); await w(.1)
	var ready := func(on: bool):
		await quiet.call(); if pl.mode == "ride" and not on: pl.get_off(); await w(1.3)
		for x in [b, c, f]: if x.busy == "stall" or x == c: L.home(x)
		if not on: pl.put(P.at(-4, 14), 0.0); b.busy = "wait"; b.put(P.at(-4, 16), PI * .5); await w(.2)
		elif pl.mode != "ride": L.tack_up(b); b.put(P.at(-4, 16), PI * .5); pl.sit(b); await w(.2)
	did = ["chooses a foal while riding"]; await ready.call(true); Game.S.story = 9; L.arrive("stud"); await w(1.0); m.menu.open("foals"); await w(.3); L.adopt(0, 0); await w(.3); m.menu.typed = "Wisp"; m.menu._named(); await w(3.0)
	for what in ["sleeps", "travels", "enters a class", "opens the wardrobe", "enters the class on the rope"]:
		for late in [.0, .35, .8]:
			did = ["gets on, and %.2f s later %s" % [late, what]]; await ready.call(false); L.tack_up(b); L.ride(b); await w(late + .02); _do(what); await w(3.0); await _out()
			did = ["gets off, and %.2f s later %s" % [late, what]]; await ready.call(true); pl.get_off(); await w(late + .02); _do(what); await w(3.0); await _out()
			did = ["%s, and %.2f s later gets on" % [what, late]]; await ready.call(false); _do(what); await w(late + .02); await tap("mount"); await w(3.0); await _out()
	did = ["leads one and gets on another"]; await ready.call(false); c.put(P.at(-4, 12), PI * .5); L.lead(c); await w(.3); L.ride(b); await w(3.0)
	did = ["leads one and enters the class on the rope with another"]; await ready.call(false); c.put(P.at(-4, 12), PI * .5); L.lead(c); await w(.2); _do("enters the class on the rope"); await w(4.0); lasts("lost the foal before the class", pl.led != f, 0.0, .1); await _out()
	did = ["leads one and goes to bed"]; await ready.call(false); c.put(P.at(-4, 12), PI * .5); L.lead(c); await w(.2); L.sleep(); await w(4.0)
	did = ["whistles and gets on another"]; await ready.call(false); Game.S.on = 1; c.put(P.at(60, 60), 0.0); c.busy = "wait"; L.whistle(); await w(6.0); L.ride(b); await w(4.0)
	did = ["pauses while a class is made ready, and leaves it"]; await ready.call(false); _do("enters a class"); await w(.1); if m.contest: m.contest.leave()
	await w(3.0); await _out(); await quiet.call(); did = ["the known ones are done"]
func _do(what: String) -> void:
	match what:
		"sleeps": L.sleep()
		"travels": L.travel("show")
		"enters a class": Game.S.on = 0; L.enter("barrels", 0)
		"opens the wardrobe": m.menu.open("you")
		"enters the class on the rope": L.set_meta("foal", 3); L.enter("hand", 0)
func _out() -> void:
	m.menu.close(); var t := 0.0; while m.contest and m.contest.phase == "build" and t < 5.0: await w(.1); t += .1
	if m.contest: m.contest.leave()
	await w(.5)
func act() -> void:
	if L.moving and not m.menu.is_open() and r.randf() < .7: var z: String = ["mount", "use", "alt", "call"][r.randi() % 4]; did.append("presses %s while it is dark" % z); await tap(z); await w(r.randf() * .3); return
	if pl.mode in ["up", "down"] and r.randf() < .6: var z: String = ["house", "you", "map", "classes", "tack", "book"][r.randi() % 6]; did.append("opens %s while going %s" % [z, pl.mode]); m.menu.open(z); await w(r.randf() * .3); return
	if L.foals.size() and m.here == "stud" and r.randf() < .25: did.append("looks at the foals, " + pl.mode); m.menu.open("foals"); return
	var P: Places = Game.world.places; var k := r.randi() % 100; var n := ""
	if m.talk.on and r.randf() < .8: await w(.3); return
	if m.menu.is_open():
		if r.randf() < .22: did.append("back from " + m.menu.page); m.menu.back(); await w(r.randf() * .3); return
		var bs: Array = m.menu.body.find_children("*", "Button", true, false).filter(func(b): return not b.disabled and b.is_visible_in_tree() and not LEAVE.any(func(x): return b.text.begins_with(x)))
		if bs.is_empty(): did.append("back from " + m.menu.page); m.menu.back(); return
		var b: Button = bs[r.randi() % bs.size()]; did.append("%s: %s" % [m.menu.page, b.text]); done_[m.menu.page] = true
		if b is Ui.Row: b.step.call(1 if r.randf() < .5 else -1)
		elif b.text != "": b.pressed.emit()
		await w(r.randf() * .35); return
	if m.contest:
		if k < 12: did.append("leaves the class"); m.menu.open("pause"); await w(.1); return
		if k < 24 and m.contest.phase == "run": did.append("the class ends"); m.contest.time = 20.0; m.contest.finish(r.randf() < .2); await w(1.5); return
		m.ctl.fake = {"move": Vector2.from_angle(r.randf() * TAU), "go": r.randf()}; await w(r.randf() * 1.5); m.ctl.fake = {}; await tap("jump"); return
	if k < 30:
		n = "walks"; m.ctl.fake = {"move": Vector2.from_angle(r.randf() * TAU) * r.randf_range(.3, 1.0), "go": maxf(0.0, r.randf() * 1.6 - .6)}; await w(r.randf_range(.1, 2.4)); m.ctl.fake = {}
	elif k < 58:
		var o: Array = L.opts_; n = ["use", "mount", "alt", "mount"][r.randi() % 4]; if o.size(): var q: Array = o[r.randi() % o.size()]; n = q[0]; done_[str(q[1]).split(" ")[0]] = true
		await tap(n); n = "presses " + n + " (" + ", ".join(o.filter(func(q): return q[0] == n).map(func(q): return q[1])) + ")"; await w(r.randf() * .9)
	elif k < 64: n = ["jump", "trick", "call", "bag", "lamp"][r.randi() % 5]; await tap(n); await w(r.randf() * .6)
	elif k < 84:
		# beside something worth trying
		var at := [[-4, 14], [326, -48], [281, 331], [-378, 282], [-26.5, -17], [-21, -14], [-4, 0]]; var to: Vector3
		if r.randf() < .55: var s: Steed = L.herd.values()[r.randi() % L.herd.size()]; to = s.position + s.global_basis.x * (1.1 if r.randf() < .5 else -1.1) * s.size(); n = "goes to " + s.D.name
		elif r.randf() < .6: var q: Array = P.spots[r.randi() % P.spots.size()]; to = q[1]; n = "goes to " + q[0]
		else: var a: Array = at[r.randi() % at.size()]; to = P.at(a[0], a[1]); n = "goes to %s" % str(a)
		if pl.mode == "ride": pl.steed.put(to, r.randf() * TAU)
		elif pl.mode == "foot": pl.put(to, r.randf() * TAU)
		m.place_t = 0.0; await w(.15)
	elif k < 92: n = ["pause", "map", "book", "house", "tack", "feed", "you", "classes", "shop"][r.randi() % 9]; m.menu.open(n); n = "opens " + n
	elif k < 95: n = "travels"; L.travel("stud" if r.randf() < .35 else Life.DOORS.keys()[r.randi() % Life.DOORS.size()]); await w(r.randf() * 1.6)
	elif k < 97: n = "sleeps"; L.sleep(); await w(r.randf() * 1.6)
	elif k < 98: n = "late"; Game.S.hour = 23.97
	else: n = "richer"; Game.S.coins += 4000
	did.append(n)
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; m = Game.main; L = m.life; r.seed = int(Game.opt("seed", "1")); seed(r.seed); Game.S.name = "Unicorn"; Game.S.coins = 9000; Game.S.story = [5, 14, 9, 4, 6][r.seed % 5]; Game.S.medals = {"jump": [3, 2, 1, 1, 0], "race": [2, 1, 0, 0, 0], "barrels": [3, 3, 0, 0, 0]}; m.start(); await w(.4)
	var q := Game.add_horse("Marigold", Horse.fresh().merged({"tack": Tack.bare(), "coat": "chestnut", "seed": 5}, true), 1.0); L.bring(q); var f := Game.add_horse("Dewdrop", Horse.fresh().merged({"tack": Tack.bare(), "coat": "grey", "seed": 6, "age": .12}, true), .12); L.bring(f); Game.S.dog.name = "Pip"; pl = m.pl; m.talk.auto_pick = 0
	var n := int(Game.opt("steps", "2000")); var t0 := Time.get_ticks_msec(); var i := 0
	if Game.has("known"): await known(); n = 0
	while i < n and Time.get_ticks_msec() - t0 < int(Game.opt("secs", "70")) * 1000: m.talk.auto_pick = r.randi() % 4; await act(); i += 1
	# in the end everything must still come to rest
	m.ctl.fake = {}; for e in 40: if m.menu.is_open(): m.menu.close(); await w(.1)
	if m.contest and m.contest.s and m.contest.phase != "build": m.contest.leave()
	await w(3.0); ending = true
	print("%d steps, %d horses, pages %s" % [i, L.herd.size(), str(done_.keys())]); for k in bad: print("   %4d x %s" % [bad[k], k])
	print("RESULT ", "ok" if bad.is_empty() else "%d failed" % bad.size()); get_tree().quit()
