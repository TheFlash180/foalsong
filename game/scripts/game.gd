extends Node
## The one thing everything can reach: options, the saved story, and the numbers everybody asks for.

signal changed(what: String)            # coins, medals, own, horse, look
const SAVE := "user://story.json"       # the first of three stories; the others are story2 and story3
const CFG := "user://options.cfg"
const FRESH := {"v": 1, "name": "", "rider": {}, "horses": [], "on": -1, "day": 1, "hour": 7.0, "coins": 60, "medals": {}, "best": {}, "own": [], "stock": {"hay": 6, "oats": 3, "carrot": 3, "apple": 2, "mash": 0, "herbs": 0}, "farm": [], "story": 0, "met": [], "seen": [], "found": [], "jobs": {}, "at": [], "played": 0.0, "rode": 0.0, "jumped": 0, "unicorn": false, "tips": [], "photos": 0, "shoes": [], "dog": {"name": "", "coat": "Black and white", "collar": "d8627e", "along": true, "bond": 0.0, "did": 0}}
const PONY := {"id": 0, "name": "", "look": {}, "bond": 10.0, "food": 80.0, "water": 80.0, "clean": 80.0, "bed": 90.0, "joy": 60.0, "fit": 80.0, "grow": 1.0, "skill": {"speed": 0.0, "stamina": 0.0, "jump": 0.0, "agility": 0.0, "manners": 0.0}, "did": {}, "gear": {}, "wins": 0, "days": 0}

var opts := {}                          # from the command line
var world: World
var main: Node
var S := {}                             # the saved story
var set_ := {"quality": -1, "learned": "", "scale": -1.0, "vsync": 1, "fps": 0, "window": 0, "fov": 62.0, "sens": 1.0, "pad_sens": 1.0, "invert": false, "invert_x": false, "shake": .7, "rumble": 1.0, "assist": 1.0, "steer": 1.0, "updates": "ask", "version": "", "auto_jump": false, "level_help": 1.0, "day_len": 1.0, "master": .9, "music": .7, "effects": .9, "voices": .9, "nature": .8, "hints": true, "timer": false, "contrast": false, "rush": 1.0, "bright": 1.0, "back_sound": true, "text": 1.0, "slot": 1, "keys": {}, "pads": {}}
var first_ := {}                        # the options as they come out of the box
var testing := false
var dirty := false

func _enter_tree() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1); opts[kv[0]] = kv[1] if kv.size() > 1 else "1"
	testing = has("test") or has("shot") or has("film") or has("fetch"); S = FRESH.duplicate(true); first_ = set_.duplicate(true)
	if not testing:
		load_options(); load_game(); Trouble.start()
		if Trouble.early >= 2: set_.quality = 0      # twice in a row it never got to the first screen: the lightest picture

func opt(k: String, d := "") -> String: return opts.get(k, d)
## the self-check on a computer nobody is sitting at: how far it came, written down at once
func mark(t: String) -> void:
	if not has("proof"): return
	var p := opt("proof").path_join("steps.txt"); var f := FileAccess.open(p, FileAccess.READ_WRITE) if FileAccess.file_exists(p) else FileAccess.open(p, FileAccess.WRITE); if f: f.seek_end(); f.store_line("%.1f s  %s" % [Time.get_ticks_msec() / 1000.0, t]); f.close()
func has(k: String) -> bool: return opts.has(k)
func _exit_tree() -> void:
	if not testing: Trouble.done()
func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_CLOSE_REQUEST and main and is_instance_valid(main) and not testing: main.remember(); dirty = true      # where she is now, not half a minute ago
	if w == NOTIFICATION_WM_CLOSE_REQUEST or w == NOTIFICATION_APPLICATION_FOCUS_OUT: save_game()
	if w == NOTIFICATION_WM_CLOSE_REQUEST: save_options()

# --- the story ------------------------------------------------------------------
const SLOTS := 3
var straight := false                   # a story was just chosen: past the title, into it
func path(i: int) -> String: return SAVE if i <= 1 else "user://story%d.json" % i
func used(i: int) -> bool: return started() if i == set_.slot else _read(i).get("played", 0.0) > 5.0
## a story in one line, or nothing if it was never begun
func tell(i: int) -> String:
	var s := S if i == set_.slot else _read(i)
	if s.get("played", 0.0) <= 5.0: return ""
	var t := int(s.played); var h: Array = s.horses.map(func(q): return q.name); return "%s%s,  day %d,  %d rosettes,  %s" % [s.name if s.name != "" else "Rider", " and " + h[-1] if h.size() else "", s.day, count(s), "%d h %02d min" % [t / 3600, t / 60 % 60] if t >= 3600 else "%d min" % maxi(1, t / 60)]
func choose(i: int) -> void:
	save_game(); set_.slot = clampi(i, 1, SLOTS); S = FRESH.duplicate(true); spoilt = false; dirty = false; if not testing: load_game()
	save_options(); straight = true
func started() -> bool: return S.played > 5.0
static func count(s: Dictionary) -> int:
	var n := 0
	for k in s.medals: for m in s.medals[k]: n += 1 if m > 0 else 0
	return n
func rosettes() -> int: return count(S)
func golds() -> int:
	var n := 0
	for k in S.medals: for m in S.medals[k]: n += 1 if m == 3 else 0
	return n
func medal(k: String, l: int) -> int: return int(S.medals.get(k, [0, 0, 0, 0, 0])[l])
func horse() -> Dictionary: return S.horses[S.on] if S.on >= 0 and S.on < S.horses.size() else {}
func by_id(id: int) -> Dictionary:
	for q in S.horses: if q.id == id: return q
	return {}
func add_horse(name_: String, look: Dictionary, grow := 1.0) -> Dictionary:
	var q := PONY.duplicate(true); q.id = 1; for o in S.horses: q.id = maxi(q.id, o.id + 1)
	q.name = name_; q.look = look; q.grow = grow; look.age = grow; S.horses.append(q); dirty = true; changed.emit("horse"); return q
func pay(n: int) -> bool:
	if S.coins < n: return false
	S.coins -= n; dirty = true; changed.emit("coins"); return true
func earn(n: int) -> void: S.coins += n; dirty = true; changed.emit("coins")
func owns(id: String) -> bool: return id in S.own

func save_game() -> void:
	if testing or not dirty: return
	dirty = false
	var f := FileAccess.open(path(set_.slot) + ".new", FileAccess.WRITE)
	if f == null: dirty = true; return     # could not write: try again at the next chance
	var ok := f.store_string(JSON.stringify(S)) and f.get_error() == OK; f.close()
	if not ok: dirty = true; return     # a full disk: the old one stays
	var d := DirAccess.open("user://"); var n := path(set_.slot).get_file()
	if d.file_exists(n) and not spoilt: d.rename(n, n.get_basename() + ".bak")
	d.rename(n + ".new", n); spoilt = false
var spoilt := false                     # the file could not be read: never let it replace the good copy

func load_game() -> void: var s := _read(set_.slot, true); if s.size(): S = s

## a saved thing made whole: every field there, of the right kind, and nothing else
static func whole(d: Variant, like: Variant) -> Variant:
	if like is Dictionary:
		if not d is Dictionary: return like.duplicate(true)
		if like.is_empty(): return tidy(d)
		var o := {}; for k in like: o[k] = whole(d[k], like[k]) if d.has(k) else (like[k].duplicate(true) if like[k] is Dictionary or like[k] is Array else like[k])
		return o
	if like is Array: return tidy(d) if d is Array else like.duplicate(true)
	if like is int: return int(d) if d is float or d is int else like
	if like is float: return float(d) if (d is float or d is int) and is_finite(d) else like
	return d if typeof(d) == typeof(like) else like
## numbers come back from the file as fractions: whole ones become whole again where nothing says what they should be
static func tidy(d: Variant) -> Variant:
	if d is float and d == floorf(d) and absf(d) < 1e9: return int(d)
	if d is Array: return d.map(func(a): return tidy(a))
	if d is Dictionary:
		var o := {}
		for k in d: o[k] = tidy(d[k])
		return o
	return d

## versions 0.1 to 0.3 read a story back with most of each horse missing. Such a horse has no number: Biscuit becomes Biscuit again, and she names the others once more
static func mend(hs: Array, s: Dictionary) -> void:
	for i in hs.size():
		var q: Dictionary = hs[i]; if q.id > 0: continue
		q.id = hs.reduce(func(a, o): return maxi(a, o.id), 0) + 1
		if i == 0: q.name = "Biscuit"; q.look = Tale.biscuit(); q.bond = maxf(q.bond, 55.0); q.gear = {"pad": "b8505f", "trim": "f6ead6", "leather": "chestnut"}
		else: var r := RandomNumberGenerator.new(); r.seed = i * 31; q.look = Horse.random(r).merged({"tack": Tack.bare()}); q.name = Words.HORSES[i]; q.bond = maxf(q.bond, 40.0); s.jobs.lost = s.jobs.get("lost", []) + [q.id]
		for k in q.skill: q.skill[k] = maxf(q.skill[k], 15.0)

## the file, or the copies next to it
func _read(i: int, mine := false) -> Dictionary:
	var p0 := path(i)
	for p in [p0, p0 + ".new", p0.get_basename() + ".bak"]:
		if not FileAccess.file_exists(p): continue
		var j := JSON.new(); var d: Variant = j.data if j.parse(FileAccess.get_file_as_string(p)) == OK else null
		if d is Dictionary and d.get("v") is float and d.v == 1.0:
			var s: Dictionary = whole(d, FRESH); s.rider = whole(s.rider, Person.fresh()) if s.rider.size() else {}; var hs := []
			for h in s.horses: if h is Dictionary: var q: Dictionary = whole(h, PONY); q.look = whole(q.look, Horse.fresh().merged({"tack": Tack.bare()})); if Coats.BREEDS.has(q.look.breed): hs.append(q)
			mend(hs, s); s.horses = hs; s.on = clampi(s.on, -1, hs.size() - 1); s.coins = clampi(s.coins, 0, 9999999); s.hour = clampf(s.hour, 0, 24); var ms := {}
			for k in s.medals: if s.medals[k] is Array and s.medals[k].size() == 5: ms[k] = s.medals[k].map(func(a): return clampi(int(a), 0, 3) if a is int or a is float else 0)
			s.medals = ms; s.shoes = s.shoes.filter(func(a): return a is int and a >= 0 and a < Shoes.AT.size()); return s
		if p == p0 and mine: spoilt = true
	return {}

func new_game() -> void: S = FRESH.duplicate(true); dirty = true; save_game()

# --- options ----------------------------------------------------------------------
func load_options() -> void:
	var c := ConfigFile.new()
	if c.load(CFG) != OK: return
	for k in set_:
		var v: Variant = c.get_value("options", k, set_[k])
		if typeof(v) == typeof(set_[k]) or (v is float and set_[k] is int) or (v is int and set_[k] is float): set_[k] = type_convert(v, typeof(set_[k]))
		if LIMITS.has(k): set_[k] = type_convert(clampf(set_[k], LIMITS[k][0], LIMITS[k][1]), typeof(set_[k]))
	for k in ["keys", "pads"]:      # a button the game knows, and a number; anything else would break them all
		for a in set_[k].keys(): if not Controls.DEFAULT.has(a) or not set_[k][a] is int or absi(set_[k][a]) > 0x7ffffff or (k == "pads" and (set_[k][a] < 0 or set_[k][a] > 109)): set_[k].erase(a)
const LIMITS := {"quality": [-1, 3], "scale": [-1, 1], "vsync": [0, 1], "fps": [0, 1000], "window": [0, 2], "fov": [50, 110], "rush": [0, 1], "bright": [.7, 1.4], "sens": [.2, 3], "pad_sens": [.3, 2.5], "shake": [0, 1], "rumble": [0, 1], "assist": [0, 1.5], "steer": [.5, 2], "level_help": [0, 1], "day_len": [.5, 3], "master": [0, 1], "music": [0, 1], "effects": [0, 1], "voices": [0, 1], "nature": [0, 1], "text": [.85, 1.4], "slot": [1, SLOTS]}

func save_options() -> void:
	if testing: return
	var c := ConfigFile.new()
	for k in set_: c.set_value("options", k, set_[k])
	c.save(CFG)
