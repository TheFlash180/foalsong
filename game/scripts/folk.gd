class_name Folk
extends Walker
## Somebody with a name and something to say.
var key := ""
var name_ := ""
var home := Vector3.ZERO
var home_yaw := 0.0
var talk_t := 0.0
static func looks(k: String) -> Dictionary:
	var l := Person.fresh()
	match k:
		"gran": l.merge({"skin": "older", "hair": "bob", "hair_col": "c9c4be", "top": "knit", "top_col": "b86a7e", "bottom": "jeans", "bottom_col": "3a4a6b", "boots": "ankleboots", "hat": "none", "eye": "blue"}, true)
		"hettie": l.merge({"skin": "natural", "hair": "ponytail", "hair_col": "8a4a22", "top": "shirt", "top_kind": 1, "top_col": "2e6b6e", "top_col2": "f0e6d2", "bottom": "breeches", "bottom_col": "d8c9a8", "hat": "none"}, true)
		"bramble": l.merge({"skin": "man_old", "hair": "short", "hair_col": "9a958e", "top": "jacket", "top_col": "3c4a34", "bottom": "breeches", "bottom_col": "cfc3a5", "hat": "fedora", "hat_col": "4a3a2a"}, true)
		"cressida": l.merge({"skin": "fair", "hair": "long", "hair_col": "e6cf96", "top": "jacket", "top_col": "1d2440", "bottom": "breeches", "bottom_col": "f0ece2", "hat": "helmet", "hat_col": "17171c"}, true)
		"dev": l.merge({"skin": "man_deep", "hair": "short", "hair_col": "17120f", "top": "polo", "top_col": "d9983a", "bottom": "jeans", "bottom_col": "2b3550", "hat": "none"}, true)
	return l
func _init(world: World, k: String, n: String, at: Vector3, y: float) -> void: super(world, looks(k)); key = k; name_ = n; home = at; home_yaw = y
func _ready() -> void: put(home, home_yaw); face_to = home_yaw
func _process(dt: float) -> void:
	var pl: Player = Game.main.pl if Game.main else null; if pl == null: return
	var d := pl.at() - position; var near := d.length() < 5.5; face_to = atan2(-d.x, -d.z) if near and d.length() < 3.4 else home_yaw
	var a := who.anim; a.look_at_yaw = lerpf(a.look_at_yaw, clampf(wrapf(atan2(-d.x, -d.z) - yaw, -PI, PI), -1.1, 1.1) if near else 0.0, 1.0 - exp(-dt * 4.0)); talk_t -= dt; a.talk = 1.0 if talk_t > 0.0 else 0.0; a.smile = .55 if near else .2; tick(dt)
