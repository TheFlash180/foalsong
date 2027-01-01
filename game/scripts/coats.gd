class_name Coats
## Coats, markings, manes and breeds: what a horse can look like, and how that is painted (shaders/coat.gdshader).

## body, light (underneath), dark (over the back), legs and muzzle, mane root, mane tip, and how the rest differs from plain
const COATS := {
	"bay": ["5c2c12", "8f5526", "321507", "0d0908", "0b0807", "17100c", {}],
	"bright_bay": ["8a4517", "b9742f", "592a0d", "120c0a", "0d0908", "1c130e", {}],
	"dark_bay": ["2e180d", "57331a", "170b06", "0a0706", "080606", "120d0a", {}],
	"chestnut": ["82381a", "b06331", "571f0b", "7a3315", "8a4620", "b8733c", {point_k = .25}],
	"liver": ["43200f", "6b3a1d", "281107", "3a1a0c", "4a2411", "7b4522", {point_k = .3}],
	"flaxen": ["8e4418", "bd7638", "60290e", "8a441c", "d8bd8c", "f0e0bb", {point_k = .2, dapple = .15}],
	"black": ["0f0d0e", "1d1816", "070607", "070607", "070607", "131013", {mealy = .1}],
	"smoky": ["231a16", "3d2d23", "120d0b", "0d0a09", "0b0908", "221812", {mealy = .4}],
	"grey": ["85878a", "c9cacb", "54565b", "33353a", "4c4e53", "a9abb0", {dapple = 1.0, point_up = .56, point_k = .8}],
	"steel": ["43464c", "83868b", "26282d", "17181b", "1b1c20", "5b5d63", {dapple = .9, point_k = .9}],
	"white": ["d3cfc8", "ece9e4", "bdb8b0", "8d8783", "dcd9d3", "f4f2ee", {point_k = .18, mealy = .0}],
	"fleabitten": ["cbc8c3", "e8e5e0", "aeaaa5", "6d6965", "b9b6b1", "e4e1dc", {fleck = 1.0, point_k = .3}],
	"palomino": ["bb8437", "e0b973", "8f5f22", "b98747", "ede3cf", "fbf7ec", {point_k = .1, dapple = .35}],
	"buckskin": ["b98d50", "d9bb88", "8a6432", "15100d", "0e0b0a", "1f1712", {dapple = .15}],
	"dun": ["a98658", "ccb189", "80623c", "1a1411", "15110f", "6d5a42", {stripe = 1.0, point_up = .55}],
	"grullo": ["6e6a68", "918c88", "4b4746", "161415", "121112", "4a4645", {stripe = 1.0}],
	"cremello": ["e2cfae", "f3e8d3", "cdb68f", "dcc4a2", "f5efe2", "fffdf6", {point_k = .15, pink = 1.0}],
	"roan_blue": ["2f3236", "5c5f64", "191a1d", "0c0b0c", "0b0b0c", "17171a", {roan = 1.0}],
	"roan_red": ["7d3d24", "a9694a", "4f2112", "5b2512", "5b2a16", "8c4d2c", {roan = 1.0, point_k = .7}],
	"champagne": ["a9835a", "cdb08a", "7d5b3a", "6e4f36", "7f6347", "a78a68", {metal = .7, point_k = .6}],
	"perlino": ["d7bf95", "eddcbd", "bd9f70", "b18a5c", "c79a63", "dcb988", {metal = .4, point_k = .5}],
	"silver": ["3f2a20", "6a4b3a", "261811", "241812", "b9b0a4", "e6dfd3", {dapple = .7, point_k = .8}],
	"unicorn": ["e4dfe6", "fbf8fb", "cbc3d6", "bdb0c6", "e9d9f2", "fff7ff", {point_k = .25, metal = .55, glitter = 1.0, mealy = 0.0}],
}
const NAMES := {"bay": "Bay", "bright_bay": "Bright bay", "dark_bay": "Dark bay", "chestnut": "Chestnut", "liver": "Liver chestnut", "flaxen": "Flaxen chestnut", "black": "Black", "smoky": "Smoky black", "grey": "Dapple grey", "steel": "Steel grey", "white": "White grey", "fleabitten": "Flea-bitten grey", "palomino": "Palomino", "buckskin": "Buckskin", "dun": "Dun", "grullo": "Grullo", "cremello": "Cremello", "roan_blue": "Blue roan", "roan_red": "Strawberry roan", "champagne": "Champagne", "perlino": "Perlino", "silver": "Silver dapple", "unicorn": "Moonlight"}
const PATCHES := ["None", "Tobiano", "Splashed", "Blanket", "Leopard"]
const FACES := {"None": [0, 0, 0, 0], "Star": [1, 0, 0, 0], "Star and snip": [1, 0, 0, 1], "Stripe": [1, 1, 0, 0], "Blaze": [0, 0, 1, 0], "Wide blaze": [0, 0, 1.6, 1.5], "Bald": [0, 0, 2.6, 2]}
const SOCKS := {"none": 0.0, "coronet": .13, "fetlock": .24, "sock": .36, "stocking": .52}
const EYES := {"brown": "2a1206", "amber": "6b3c10", "hazel": "4a3a14", "blue": "5f86a8", "violet": "7a5ac0"}
## breeds: name, the mixture of bodies, size, how fast, jump, turn, stamina, calm (1..10), coats it comes in, long hair on the feet, words
const BREEDS := {
	"thistle": {name = "Thistle Pony", mix = {pony = 1.0}, size = 1.0, stats = [5, 6, 9, 7, 6], feather = .5, coats = ["bay", "chestnut", "grey", "dun", "palomino", "black", "silver", "roan_red"], say = "Small, sure-footed and full of opinions. Turns on a biscuit."},
	"larkmead": {name = "Larkmead Warmblood", mix = {warm = 1.0}, size = 1.0, stats = [7, 9, 7, 7, 7], feather = 0.0, coats = ["bay", "dark_bay", "bright_bay", "chestnut", "black", "grey", "liver"], say = "Big, elastic paces and a jump to match. Good at everything."},
	"thoroughbred": {name = "Thoroughbred", mix = {race = 1.0}, size = 1.0, stats = [10, 7, 5, 8, 4], feather = 0.0, coats = ["bay", "bright_bay", "chestnut", "dark_bay", "grey", "black", "liver"], say = "Born to run, and knows it."},
	"desert": {name = "Desert Arabian", mix = {arab = 1.0}, size = 1.0, stats = [8, 6, 8, 10, 5], feather = 0.0, coats = ["grey", "chestnut", "bay", "white", "fleabitten", "black"], say = "A dished face, a flag of a tail, and never tired."},
	"shire": {name = "Harrow Draught", mix = {draft = 1.0}, size = 1.0, stats = [4, 4, 4, 9, 10], feather = 1.0, coats = ["bay", "black", "grey", "roan_blue", "dark_bay", "chestnut"], say = "A gentle giant with silk on its feet."},
	"cob": {name = "Vanner Cob", mix = {draft = .55, pony = .45}, size = 1.0, stats = [5, 6, 6, 8, 10], feather = 1.0, coats = ["black", "bay", "silver", "roan_blue", "palomino"], patch = 1, say = "Hair everywhere, and patient with everyone."},
	"stock": {name = "Stock Horse", mix = {warm = .55, pony = .3, race = .15}, size = 1.0, stats = [8, 5, 10, 8, 8], feather = 0.0, coats = ["buckskin", "dun", "palomino", "grullo", "bay", "chestnut", "roan_blue", "roan_red"], say = "Low, quick and clever. Reads a barrel like a book."},
	"spotted": {name = "Spotted Rider", mix = {warm = .6, arab = .4}, size = 1.0, stats = [7, 7, 8, 8, 7], feather = 0.0, coats = ["bay", "chestnut", "black", "liver"], patch = 3, say = "No two alike, and every one a character."},
	"golden": {name = "Golden Teke", mix = {race = .7, arab = .3}, size = 1.0, stats = [9, 7, 6, 10, 4], feather = 0.0, coats = ["champagne", "perlino", "cremello", "buckskin", "black"], say = "A coat like poured metal and a heart for long roads."},
	"baroque": {name = "Iberian", mix = {warm = .5, draft = .2, arab = .3}, size = 1.0, stats = [7, 7, 9, 7, 8], feather = .15, coats = ["grey", "white", "bay", "black", "perlino"], say = "Dances before it is taught to."},
	"unicorn": {name = "Unicorn", mix = {arab = .6, warm = .4}, size = 1.04, stats = [10, 10, 10, 10, 10], feather = .8, coats = ["unicorn"], say = "You are not imagining it."},
}
static var _kinds := {}
## what a horse is: its breed, or the two it comes from, mixed
static func kind(l: Dictionary) -> Dictionary:
	var a: Dictionary = BREEDS[l.breed]; var c: String = l.get("cross", ""); if c == "" or c == l.breed or not BREEDS.has(c): return a
	var k: String = l.breed + "+" + c; if _kinds.has(k): return _kinds[k]
	var b: Dictionary = BREEDS[c]; var mix := {}; for q in [a, b]: for t in q.mix: mix[t] = mix.get(t, 0.0) + q.mix[t] * .5
	var st := []; for i in 5: st.append(mini(10, int(ceilf((a.stats[i] + b.stats[i]) * .5))))
	_kinds[k] = {name = "%s × %s" % [a.name, b.name], mix = mix, size = (a.size + b.size) * .5, stats = st, feather = (a.feather + b.feather) * .5, coats = a.coats + b.coats, say = "Something of both, and something nobody expected."}; return _kinds[k]
## a foal of these two: nobody can say before what it will look like
static func child(r: RandomNumberGenerator, a: Dictionary, b: Dictionary) -> Dictionary:
	var l := Horse.fresh(); var p := [a, b]; var of := func(q: Dictionary) -> String: return q.breed if q.get("cross", "") == "" or r.randf() < .5 else q.cross
	var k := [of.call(a), of.call(b)]; var i := r.randi() % 2; l.breed = k[i]; l.cross = k[1 - i] if k[0] != k[1] else ""; l.coat = p[r.randi() % 2].coat; if r.randf() < .22: var cs: Array = BREEDS[k[r.randi() % 2]].coats; l.coat = cs[r.randi() % cs.size()]
	var q: Dictionary = p[r.randi() % 2]; l.patch = q.patch; l.patch_k = clampf(q.patch_k + r.randf_range(-.15, .15), .2, .8); l.face = p[r.randi() % 2].face; l.eye = p[r.randi() % 2].eye; for j in 4: l.socks[j] = p[r.randi() % 2].socks[j]
	l.seed = r.randi() % 1000; l.build = clampf((a.build + b.build) * .5 + r.randf_range(-.25, .25), -.6, .6); l.height = clampf((a.height + b.height) * .5 + r.randf_range(-.02, .02), .95, 1.05); l.horn = (a.horn or b.horn) and (r.randf() < .5 or a.horn and b.horn); l.age = .02; l.tack = Tack.bare(); return l
const MANES := ["Natural", "Long", "Short", "Hogged", "Plaited"]

static func col(h: String) -> Color: return Color(h)
static func rough(coat: String) -> Array: return COATS.get(coat, COATS.bay)
