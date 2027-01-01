class_name PersonAnim
extends RefCounted
## How a person moves: recorded steps matched to the ground, recorded chores, a rider's seat worked out from the horse, and hands that go where they are told.

static var info := {}
static var clips := {}
static var B: PackedInt32Array
static var lock := Mutex.new()
const W := 22 * 4 + 3
var p: Person
var speed := 0.0          # metres a second over the ground
var phase := 0.0
var action := ""          # a chore or gesture on top
var act_t := 0.0
var act_w := 0.0
var act_speed := 1.0
var _act := ""
var talk := 0.0
var smile := .25
var blink := 0.0
var look_at_yaw := 0.0
var look_at_pitch := 0.0
var turn := 0.0
var carry_l := 0.0        # a bucket hangs from this hand
var carry_r := 0.0
var hand_l := Vector3.INF # where the hands go, in the person's own space
var hand_r := Vector3.INF
var hand_w := Vector2.ZERO
var grip := Vector2.ZERO
# the seat
var seated := 0.0
var seat := Vector3.ZERO  # where the seat bones are, person space
var stir_l := Vector3.ZERO
var stir_r := Vector3.ZERO
var rein_l := Vector3.ZERO
var rein_r := Vector3.ZERO
var fold := 0.0           # 0 upright … 1 two-point, over a fence
var rise := 0.0           # posting
var tip := 0.0            # the horse's back tipping under the rider
var roll := 0.0
var sway := 0.0
var one_hand := 0.0
var pat := 0.0
var cheer := 0.0
var lunge := 0.0
var fine := true
var G: Array[Basis] = []
var X: PackedVector3Array
var _q: Array[Quaternion] = []
var _root := Vector3.ZERO
var _t := 0.0
var _bl := 2.0
var _seed := 0.0
var _lw := 0.0
var stepped := 0          # 1 left, 2 right, on the frame the foot lands

static func load_all() -> void:
	lock.lock()
	if info.is_empty():
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Person.DIR + "moves.json")); var raw := FileAccess.get_file_as_bytes(Person.DIR + "moves.bin")
		for k in d.clips: var c: Dictionary = d.clips[k]; clips[k] = {"d": raw.slice(int(c.at), int(c.at) + int(c.n) * W * 4).to_float32_array(), "n": int(c.n), "loop": c.loop, "time": float(c.time), "speed": float(c.speed)}
		for b in d.bones: B.append(Person.idx[b])
		info = d
	lock.unlock()

func _init(x: Person) -> void: p = x; load_all(); _seed = randf() * 100.0; _q.resize(B.size()); reset()
func reset() -> void: G.resize(p.J.size()); X.resize(p.J.size()); _bl = 1.0 + randf() * 3.0

## u 0..1 through a clip; w 1 replaces, less blends into what is there
func _mix(n: String, u: float, w: float, upper := false) -> void:
	var c: Dictionary = clips[n]; var d: PackedFloat32Array = c.d; var m: int = c.n; var f := (fposmod(u, 1.0) * m) if c.loop else clampf(u, 0, 1) * (m - 1); var i := int(f) % m; var k := (i + 1) % m if c.loop else mini(i + 1, m - 1); var fr := f - int(f); var a := i * W; var b := k * W
	for q in B.size():
		if upper and B[q] in _legs(): a += 4; b += 4; continue
		var x := Quaternion(d[a], d[a + 1], d[a + 2], d[a + 3]).slerp(Quaternion(d[b], d[b + 1], d[b + 2], d[b + 3]), fr); a += 4; b += 4
		_q[q] = x if w > .999 else _q[q].slerp(x, w)
	var r := Vector3(d[a], d[a + 1], d[a + 2]).lerp(Vector3(d[b], d[b + 1], d[b + 2]), fr)
	if not upper: _root = r if w > .999 else _root.lerp(r, w)
static var _lg := PackedInt32Array()
static func _legs() -> PackedInt32Array:
	if _lg.is_empty(): for n in ["pelvis", "thigh_l", "calf_l", "foot_l", "ball_l", "thigh_r", "calf_r", "foot_r", "ball_r"]: _lg.append(Person.idx[n])
	return _lg

func play(a: String, sp := 1.0) -> void: action = a; _act = a; act_t = 0.0; act_speed = sp

func update(dt: float) -> void:
	_t += dt; stepped = 0
	if seated < .999: _on_foot(dt)
	if seated > .001: _in_saddle(dt)
	_arms(dt)
	if fine: _face(dt)
	_write()

func _on_foot(dt: float) -> void:
	var v := absf(speed); var ph0 := phase
	var ws: float = clips.walk.speed; var js: float = clips.jog.speed; var rs: float = clips.run.speed
	# each gait covers its own distance in a stride
	var sw := clampf((v - 1.7) / .9, 0, 1); var sr := clampf((v - 3.5) / 1.4, 0, 1)
	var len_w: float = ws * clips.walk.time * lerpf(.62, 1.05, clampf(v / ws, 0, 1.15) / 1.15); var len_j: float = js * clips.jog.time * lerpf(.72, 1.0, clampf(v / js, .4, 1)); var len_r: float = rs * clips.run.time * sqrt(maxf(1.0, v / rs))
	var L := lerpf(lerpf(len_w, len_j, sw), len_r, sr) * (p.J[Person.idx.thigh_l].y / .9)
	phase = fposmod(phase + speed * dt / maxf(L, .2), 1.0)
	_mix("idle", (_t + _seed) / clips.idle.time, 1.0); for q in [4, 5]: _q[q] = _q[q].slerp(Quaternion.IDENTITY, .75)
	if calm > 0.0:
		_root = Vector3(_root.x * (1.0 - calm), _root.y, _root.z * (1.0 - calm))
		for q in B.size(): if Person.names[B[q]].begins_with("spine") or Person.names[B[q]] in ["pelvis", "neck_01", "head"]: _q[q] = _q[q].slerp(Quaternion.IDENTITY, calm)
	var mv := smoothstep(.05, .75, v)
	if mv > .001:
		var q0 := _q.duplicate(); var r0 := _root; _mix("walk", phase, 1.0); if sw > .001: _mix("jog", phase, sw); if sr > .001: _mix("run", phase, sr)
		if mv < .999: for i in _q.size(): _q[i] = q0[i].slerp(_q[i], mv)
		if mv < .999: _root = r0.lerp(_root, mv)
		if ph0 > .8 and phase < .2: stepped = 1
		elif ph0 < .5 and phase >= .5: stepped = 2
	var want := 1.0 if action != "" else 0.0; act_w = move_toward(act_w, want, dt * 4.0)
	if act_w > .001 and _act != "" and clips.has(_act):
		var c: Dictionary = clips[_act]; act_t += dt * act_speed; _mix(_act, act_t / c.time, smoothstep(0, 1, act_w), _act == "wave" and v > .3)
		if not c.loop and act_t > c.time - .22: action = ""
	_solve(Vector3(0, 0, 0))
	# shoulders down and relaxed: the recordings carry them high
	for s in ["_l", "_r"]: var sg := 1.0 if s == "_l" else -1.0; _bend("clavicle" + s, Basis(Vector3.BACK, sg * .17)); _bend("upperarm" + s, Basis(Vector3.BACK, -sg * .13))
	if turn != 0.0: _bend("spine_02", Basis(Vector3.FORWARD, -turn * .10))
	_look()

func _solve(off: Vector3) -> void:
	for q in B.size():
		var i := B[q]; var pr := Person.parents[i]
		if q == 0: G[i] = Basis(_q[0]); X[i] = p.J[i] + _root + off
		else: G[i] = G[pr] * Basis(_q[q]); X[i] = X[pr] + G[pr] * (p.J[i] - p.J[pr])
	for i in range(1, p.J.size()): if not i in B: var pr := Person.parents[i]; G[i] = G[pr]; X[i] = X[pr] + G[pr] * (p.J[i] - p.J[pr])

## turn a bone and everything hanging from it, about its own joint
func _bend(n: String, r: Basis) -> void:
	var i: int = Person.idx[n]; var c := X[i]
	if below.is_empty(): _family()
	for k in below[i]: G[k] = r * G[k]; X[k] = c + r * (X[k] - c)
## for each bone: itself and all that hangs from it. Worked out once, it is asked for some forty times a picture for each rider
static var below: Array[PackedInt32Array] = []
func _family() -> void:
	for i in p.J.size():
		var l := PackedInt32Array()
		for k in range(i, p.J.size()):
			var a := k
			while a > i: a = Person.parents[a]
			if a == i: l.append(k)
		below.append(l)

func _look() -> void:
	if absf(look_at_yaw) + absf(look_at_pitch) < .01: return
	var y := clampf(look_at_yaw, -1.3, 1.3); var h := clampf(look_at_pitch, -.7, .6); _bend("spine_03", Basis(Vector3.UP, y * .2)); _bend("neck_01", Basis(Vector3.UP, y * .35) * Basis(G[Person.idx.head].x, h * .4)); _bend("head", Basis(Vector3.UP, y * .4) * Basis(G[Person.idx.head].x, h * .5))

## two bones reach for a place; the elbow or knee points toward `pole`
func reach(a: String, b: String, c: String, to: Vector3, pole: Vector3, w := 1.0) -> void:
	var i: int = Person.idx[a]; var j: int = Person.idx[b]; var k: int = Person.idx[c]; var A := X[i]; to = X[k].lerp(to, w); var l1 := p.J[i].distance_to(p.J[j]); var l2 := p.J[j].distance_to(p.J[k]); var d := to - A; var L := clampf(d.length(), absf(l1 - l2) + .02, l1 + l2 - .004); d = d.normalized() if d.length() > .001 else Vector3.DOWN
	var n := (pole - d * pole.dot(d)); if n.length() < .001: return
	n = n.normalized(); var ca := clampf((l1 * l1 + L * L - l2 * l2) / (2.0 * l1 * L), -1, 1); var el := A + d * l1 * ca + n * l1 * sqrt(1.0 - ca * ca); var en := A + d * L
	_bend(a, _arc(X[j] - A, el - A)); _bend(b, _arc(X[k] - X[j], en - X[j]))
static func _arc(a: Vector3, b: Vector3) -> Basis:
	a = a.normalized(); b = b.normalized(); return Basis.IDENTITY if a.dot(b) > .999999 else Basis(Quaternion(a, b))
func _set_rot(n: String, b: Basis, w := 1.0) -> void:
	var i: int = Person.idx[n]; var t := b.orthonormalized()
	if w < .999: t = Basis(Quaternion(G[i].orthonormalized()).slerp(Quaternion(t), w))
	_bend(n, t * G[i].inverse())

## getting on and off: 0 stands beside the horse, 1 sits. Foot in the iron, up, the other leg over its back, down into the saddle
var climb := 1.0
var calm := 0.0                     # stands still to be looked at
var climb_side := -1.0             # which side she gets on from, -1 its left
var face := 0.0                    # how far she is turned from where the horse looks
func _climbing() -> void:
	var k := climb; var d := climb_side; var s0 := seat; var tall := p.J[Person.idx.pelvis].y; var near := stir_l if d < 0.0 else stir_r; var away := stir_r if d < 0.0 else stir_l; var out := d * (absf(near.x) + .30)
	var a := smoothstep(.16, .50, k); var b := smoothstep(.50, .80, k); var c := smoothstep(.80, 1.0, k); var dip := sin(smoothstep(0.0, .22, k) * PI) * .07
	var up := Vector3(d * .27, s0.y + .19, s0.z - .02); seat = Vector3(out, tall - .085 - dip, s0.z + .05).lerp(up, a).lerp(Vector3(0, s0.y + .12, s0.z + .02), b).lerp(s0, c)
	face = d * PI * .5 * (1.0 - smoothstep(.42, .82, k)); fold = lerpf(0.0, .42, sin(smoothstep(.1, .85, k) * PI)); rise = 0.0
	var ground := Vector3(out - d * .02, -.085, s0.z); var e := smoothstep(0.0, .17, k); var n := (ground + Vector3(0, 0, -.11)).lerp(near, e) + Vector3(0, sin(e * PI) * .16, 0)
	# the other leg: pushes off, follows up, swings over behind the saddle
	var w := [[.0, ground + Vector3(0, 0, .11)], [.20, ground + Vector3(0, 0, .11)], [.50, Vector3(d * .46, s0.y - .46, s0.z + .30)], [.64, Vector3(d * .12, s0.y + .14, s0.z + .66)], [.78, Vector3(-d * .46, s0.y - .12, s0.z + .42)], [1.0, away]]; var f: Vector3 = away
	for i in w.size() - 1: if k >= w[i][0] and k < w[i + 1][0]: f = (w[i][1] as Vector3).lerp(w[i + 1][1], smoothstep(w[i][0], w[i + 1][0], k))
	var h := 1.0 - smoothstep(.62, .95, k); var g1 := Vector3(d * .05, s0.y + .20, s0.z - .30); var g2 := Vector3(d * .06, s0.y + .17, s0.z + .16)
	if d < 0.0: stir_l = n; stir_r = f; rein_l = rein_l.lerp(g1, h); rein_r = rein_r.lerp(g2, h)
	else: stir_r = n; stir_l = f; rein_r = rein_r.lerp(g1, h); rein_l = rein_l.lerp(g2, h)

func _in_saddle(dt: float) -> void:
	face = 0.0
	if climb < 1.0: _climbing()
	# upright, relaxed, a straight line from ear to hip to heel; forward and up over fences and at a gallop
	for q in B.size(): _q[q] = Quaternion.IDENTITY
	_root = Vector3.ZERO; var up := rise * .10 + fold * .13; var hip := seat + Vector3(sway * .03, up + .085, fold * .05 - rise * .045); var pel: int = Person.idx.pelvis; _solve(hip - p.J[pel])
	var fc := Basis(Vector3.UP, face)
	if face != 0.0: _bend("pelvis", fc)
	var lean := -.06 - fold * .72 - rise * .22 + tip * .75 - lunge * .3; _bend("pelvis", fc * (Basis(Vector3.RIGHT, lean * .55 + tip * .2) * Basis(Vector3.BACK, roll * .5)) * fc.inverse()); _bend("spine_01", Basis(fc * Vector3.RIGHT, lean * .25 - .05)); _bend("spine_02", Basis(Vector3.BACK, -roll * .35) * Basis(Vector3.RIGHT, lean * .15 + .03)); _bend("spine_03", Basis(Vector3.RIGHT, lean * .05 + fold * .10)); _bend("neck_01", Basis(Vector3.RIGHT, -lean * .5 + .05)); _bend("head", Basis(Vector3.RIGHT, -lean * .42 - .04) * Basis(Vector3.BACK, -roll * .2)); _look()
	for s in ["_l", "_r"]:
		var sg := -1.0 if s == "_l" else 1.0; var st := stir_l if s == "_l" else stir_r; var ank := st + Vector3(0, .105, .075)
		reach("thigh" + s, "calf" + s, "foot" + s, ank, fc * Vector3(sg * .42, .35, -1.0)); _set_rot("foot" + s, fc * Basis(Vector3.UP, -sg * .22) * Basis(Vector3.RIGHT, .16))
		var hand := rein_l if s == "_l" else rein_r
		if cheer > 0.0 and s == "_r": hand = hand.lerp(X[Person.idx.upperarm_r] + Vector3(.16 + .05 * sin(_t * 9.0), .46, -.10), cheer)
		if pat > 0.0 and s == "_r": hand = hand.lerp(seat + Vector3(.17, .10 + .03 * sin(_t * 11.0), -.62), pat)
		if one_hand > 0.0 and s == "_r": hand = hand.lerp(seat + Vector3(.24, .22, -.05), one_hand)
		reach("upperarm" + s, "lowerarm" + s, "hand" + s, hand, fc * Vector3(sg * .28, -1.0, .55)); var f := (X[Person.idx["hand" + s]] - X[Person.idx["lowerarm" + s]]).normalized()
		_hand(s, f, Vector3(-sg * .9, -.25, 0) if not (cheer > .5 and s == "_r") else Vector3(-1, 0, -.4)); _curl(s, 1.0)

## the hand along f, its palm toward m
func _hand(s: String, f: Vector3, m: Vector3, w := 1.0) -> void:
	var h: int = Person.idx["hand" + s]; var rf := (p.J[Person.idx["middle_01" + s]] - p.J[h]).normalized(); var ra := (p.J[Person.idx["index_01" + s]] - p.J[Person.idx["pinky_01" + s]]); var sg := 1.0 if s == "_l" else -1.0; var rp := rf.cross(ra).normalized() * sg; rp = (rp - rf * rp.dot(rf)).normalized(); m = (m - f * m.dot(f)).normalized()
	_set_rot("hand" + s, Basis(f, m, f.cross(m)) * Basis(rf, rp, rf.cross(rp)).inverse(), w)
func _curl(s: String, k: float) -> void:
	if not fine: return
	var h: int = Person.idx["hand" + s]; var sg := 1.0 if s == "_l" else -1.0; var ax := (X[Person.idx["index_01" + s]] - X[Person.idx["pinky_01" + s]]).normalized() * sg
	for n in ["index_01", "middle_01", "ring_01", "pinky_01"]: for j in 3: _bend(n.replace("1", str(j + 1)) + s, Basis(ax, -k * [.95, 1.35, .8][j]))
	var fd := (X[Person.idx["middle_01" + s]] - X[h]).normalized(); _bend("thumb_01" + s, Basis(fd, -sg * k * .5)); _bend("thumb_02" + s, Basis(ax, -k * .5))

func _arms(_dt: float) -> void:
	for s in ["_l", "_r"]:
		var sg := -1.0 if s == "_l" else 1.0; var c := carry_l if s == "_l" else carry_r; var g := grip.x if s == "_l" else grip.y; var w := hand_w.x if s == "_l" else hand_w.y; var to := hand_l if s == "_l" else hand_r
		if c > .01 and seated < .5: var sh := X[Person.idx["upperarm" + s]]; reach("upperarm" + s, "lowerarm" + s, "hand" + s, Vector3(sh.x + sg * .11, sh.y - .515, sh.z - .03 + sin(phase * TAU) * .02), Vector3(sg * .3, 0, 1), c); _hand(s, Vector3(0, -1, 0), Vector3(-sg, 0, 0), c); g = maxf(g, c)
		if w > .01 and to != Vector3.INF: reach("upperarm" + s, "lowerarm" + s, "hand" + s, to, Vector3(sg * .55, -1.0, .35), w)
		if g > .01: _curl(s, g)
		elif seated < .5 and fine: _curl(s, .22)

func _face(dt: float) -> void:
	_bl -= dt
	if _bl < 0.0: _bl = randf_range(1.8, 5.5)
	blink = 1.0 - smoothstep(0.0, .09, absf(_bl - .1)) if _bl < .2 else 0.0; var o := talk * maxf(0.0, .45 + .55 * sin(_t * 17.0 + sin(_t * 7.3) * 2.0)); var h: Array = [blink, smile, o, smile * .25 + talk * .3 * sin(_t * 2.1)]
	for n in ["head", "lashes", "brows", "teeth"]:
		var m: MeshInstance3D = p.parts.get(n); if m and m.mesh and m.mesh.get_blend_shape_count() > 0: for i in 4: m.set_blend_shape_value(i, h[i])

func _write() -> void:
	var sk := p.sk
	for i in range(1, p.J.size()):
		var pr := Person.parents[i]; var inv := G[pr].inverse() if pr > 0 else Basis.IDENTITY; sk.set_bone_pose_rotation(i, (inv * G[i]).orthonormalized().get_rotation_quaternion())
		if pr == 0: sk.set_bone_pose_position(i, X[i])
func at(n: String) -> Transform3D: var i: int = Person.idx[n]; return Transform3D(G[i], X[i])
