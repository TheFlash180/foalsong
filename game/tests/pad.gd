extends Node
## The menus with a controller and nothing else: every page is opened, walked through to the end, and left again. A page must always show which thing is chosen, and nothing may lie off the page.
var m: Node
var bad := 0
func ok(b: bool, t: String) -> void: print(("ok   " if b else "FAIL ") + t); if not b: bad += 1
func w(s: float) -> void: await get_tree().create_timer(s).timeout
func press(b: int) -> void:
	for on in [true, false]:
		var e := InputEventJoypadButton.new(); e.button_index = b; e.pressed = on; e.pressure = 1.0 if on else 0.0; Input.parse_input_event(e); await get_tree().process_frame; await get_tree().process_frame
func at() -> Control: return get_viewport().gui_get_focus_owner()
func walk(what: String) -> void:
	var seen := {}; var all := []
	for b in m.menu.body.find_children("*", "Button", true, false): if b.focus_mode != Control.FOCUS_NONE and not b.disabled: all.append(b)
	var lost := false
	for k in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_RIGHT if m.menu.page in ["map", "name"] else JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_UP]:
		for i in all.size() + 2:
			if at() == null: lost = true
			else: seen[at()] = true
			await press(k)
	var miss := all.filter(func(b): return is_instance_valid(b) and not seen.has(b)).map(func(b): return b.text)
	var off := []
	for b in all: if is_instance_valid(b) and b.is_visible_in_tree() and not _rolls(b): var r: Rect2 = b.get_global_rect(); if r.end.y > m.menu.root.size.y - 90.0 or r.position.x < 0 or r.end.x > m.menu.root.size.x: off.append(b.text + str(r))
	ok(not lost and all.size() > 0 and off.is_empty() and (miss.is_empty() or m.menu.page in ["map", "name"]), "%s: %d of %d reached %s off %s" % [what, seen.size(), all.size(), str(miss) if miss.size() else "", str(off)])
func _rolls(b: Control) -> bool:
	var p: Node = b
	while p:
		if p is ScrollContainer: return true
		p = p.get_parent()
	return false
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; m = Game.main; m.trouble = Trouble.new(m); m.add_child(m.trouble); m.title(); await w(.5); ok(m.menu.page == "title" and at() != null, "title"); await walk("title")
	for pg in ["options", "credits", "journeys", "room", "sure", "trouble", "bench"]:
		m.menu.open(pg); await w(.3)
		if pg == "options": for i in m.menu.TABS.options.size(): await walk("options %d" % i); await press(JOY_BUTTON_RIGHT_SHOULDER); await w(.1)
		else: await walk(pg)
		await press(JOY_BUTTON_B); await w(.1); ok(m.menu.page == "title", pg + " left with B")
	m.menu.open("bench"); await w(.2); m.speed_test(); while m.bench: await get_tree().process_frame
	await w(.2); ok(m.benched.size() == 4, "speed test has four results"); await walk("bench, done"); await press(JOY_BUTTON_B); m.menu.open("title", true); await w(.2)
	var u := Updates; u.new_ = {"version": "9.0.0", "size": 250000000, "notes": ["One", "Two", "Three", "Four", "Five", "Six", "Seven"]}; u.last_fail = "No connection."
	for tx in [1.0, 1.4]:
		Game.set_.text = tx
		for st in [u.FOUND, u.LOADING, u.READY, u.STUCK]:
			u.state = st; u.plan = "close" if st != u.FOUND else ""
			for pg in ["title", "update"]: m.menu.open(pg, true); await w(.25); await walk("%s, new version %d, letters %.1f" % [pg, st, tx])
	Game.set_.text = 1.0; u.state = u.NONE; u.new_ = {}; u.plan = ""; m.menu.open("title", true); await w(.2)
	# a new girl, made with the controller
	Game.S.name = ""; m.begin(); await w(2.2); ok(m.menu.page == "you" and at() != null, "who are you"); for i in m.menu.TABS.you.size(): await walk("you %d" % i); await press(JOY_BUTTON_RIGHT_SHOULDER); await w(.1)
	await press(JOY_BUTTON_B); await w(.4); ok(m.menu.page == "name", "her name: " + m.menu.page); await walk("name"); m.menu.typed = "Unicorn"; m.menu._named(); await w(2.5); ok(m.phase == "play", "then the farm: " + m.phase)
	while m.talk.on: await press(JOY_BUTTON_A)
	Game.S.coins = 9000; Game.S.medals = {"jump": [3, 2, 1, 0, 0], "race": [2, 0, 0, 0, 0]}; m.tale.n = 12
	for pg in ["pause", "book", "shop", "classes", "class", "you", "tack", "map", "house", "feed"]:
		m.menu.open(pg); await w(.3)
		if m.menu.TABS.has(pg): for i in m.menu.TABS[pg].size(): await walk("%s %d" % [pg, i]); await press(JOY_BUTTON_RIGHT_SHOULDER); await w(.1)
		else: await walk(pg)
		await press(JOY_BUTTON_B); await w(.3); ok(m.menu.page == "", pg + " left with B"); m.menu.close()
	print("RESULT ", "ok" if bad == 0 else "%d failed" % bad); get_tree().quit()
