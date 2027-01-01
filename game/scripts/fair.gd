class_name Fair
extends Node3D
## The showground between the classes: people who look round, and riders warming up in the small ring.
const ROUND := [[330, -72], [338, -79], [347, -84.5], [354, -84.4], [346, -108], [356, -107.6], [330, -98], [324.6, -88], [338, -116], [352, -126], [366, -120], [368, -132], [336, -132], [362, -96], [366, -72], [380, -66], [326, -60]]
const MID := Vector2(338, -160)
var w: World
var main: Node
var people: Array[Walker] = []
var riders: Array[Steed] = []
var on := false
var r := RandomNumberGenerator.new()
func _init(m: Node) -> void: main = m; w = Game.world; r.seed = 21
func _process(dt: float) -> void:
	if main.phase != "play": return
	var p: Vector3 = main.pl.at(); var d := Vector2(p.x - 345.0, p.z + 120.0).length(); var h: float = Game.S.hour; var want: bool = main.contest == null and d < (150.0 if on else 130.0) and h > 7.5 and h < 20.0 and main.life.rain < .6
	if want != on: on = want; set_on.call_deferred(on)
	if not on or people.is_empty(): return
	for q in people:
		q.set_meta("t", q.get_meta("t") - dt)
		if q.goal == Vector3.INF and q.get_meta("t") < 0.0:
			if r.randf() < .6: var a: Array = ROUND[r.randi() % ROUND.size()]; q.goal = w.places.at(a[0] + r.randf_range(-1, 1), a[1] + r.randf_range(-1, 1)); q.face_to = INF; q.set_meta("t", r.randf_range(14, 30)); q.who.anim.talk = 0.0
			else: q.set_meta("t", r.randf_range(4, 9)); q.face_to = r.randf() * TAU if q.position.distance_to(p) > 5.0 else atan2(-(p.x - q.position.x), -(p.z - q.position.z)); q.who.anim.talk = 1.0 if r.randf() < .4 else 0.0
		elif q.get_meta("t") < -6.0: q.goal = Vector3.INF; q.set_meta("t", 1.0)
		q.tick(dt)
	for i in riders.size():
		var s := riders[i]; var k := i / 3.0 * TAU; var c := MID + Vector2([-9.0, 9.0, 0.0][i], 0); var R := Vector2([10.5, 10.5, 20.0][i], [12.0, 12.0, 14.5][i]); var v := Vector2(s.position.x, s.position.z) - c; var a := atan2(v.y / R.y, v.x / R.x); var sg := 1.0 if i != 1 else -1.0; var g := c + Vector2(cos(a + sg * .42) * R.x, sin(a + sg * .42) * R.y); var pace := fmod(main.clock + k * 9.0, 46.0)
		s.drive(dt, (g - Vector2(s.position.x, s.position.z)).normalized() * (.45 if pace < 12.0 else .9), .35 if pace > 30.0 else 0.0)
func set_on(go: bool) -> void:
	if not go:
		for q in people: q.queue_free()
		for s in riders: s.queue_free()
		people.clear(); riders.clear(); return
	if people.size(): return
	for i in 7:
		if not on: return
		var l := Person.fresh(); var c := Words.COLOURS; var man := i % 3 == 1; l.merge({"skin": ["fair", "man_deep", "bronze", "natural", "man_old", "deep", "east"][i], "hair": ["long", "short", "ponytail", "bob", "short", "braid", "bob"][i], "hair_col": Words.HAIR[(i * 5) % 10][1], "top": ["knit", "polo", "blouse", "shirt", "jacket", "hoodie", "sweater"][i], "top_col": c[(i * 7 + 3) % c.size()][1], "bottom": "jeans" if i % 2 == 0 else "bootcut", "bottom_col": ["3a4a6b", "2b3550", "5a4a3a"][i % 3], "boots": "ankleboots", "hat": ["none", "none", "straw", "none", "fedora", "none", "none"][i]}, true); man = man
		var q := Walker.new(w, l); add_child(q); var a: Array = ROUND[(i * 5) % ROUND.size()]; q.put(w.places.at(a[0], a[1]), r.randf() * TAU); q.set_meta("t", r.randf_range(0, 6)); people.append(q); await get_tree().process_frame
	for i in 3:
		if not on: return
		var h := RandomNumberGenerator.new(); h.seed = 60 + i + int(Game.S.day) * 7; var l := Horse.random(h, ["larkmead", "thoroughbred", "stock"][i]); l.tack = Tack.fresh().merged({"pad": Words.COLOURS[(i * 9 + 4) % 20][1]}, true); var s := Steed.new(w, l); add_child(s); s.id = -60 - i; s.mute = i > 0; s.set_meta("own_mind", true); s.put(w.places.at(MID.x + [-9.0, 9.0, 0.0][i], MID.y + [12.0, -12.0, 14.5][i]), 0.0); var j := Person.new(); j.setup(Contest.jockey(i + 1).merged({"top": "jacket", "top_col": ["1d2440", "5a2430", "24402e"][i], "hat_col": "17171c"}, true)); s.h.mount(j); riders.append(s); await get_tree().process_frame
