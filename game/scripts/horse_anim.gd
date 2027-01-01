class_name HorseAnim
extends RefCounted
## How a horse moves. The steps are real horses' (assets/horse/gaits.json, tools/make_gaits.py): where each hoof goes and how the leg folds.
## Everything above the cannon bones is worked out so the hoof is exactly there, and the clock runs with the ground: no hoof slides.
## Lengths are the horse's own (before its scale). A turn about +x swings what hangs forwards.

enum {STAND, WALK, TROT, CANTER, GALLOP}
## landing times of each leg (fore left, fore right, hind left, hind right) for the left lead, how long it stands, how far it moves back meanwhile (withers heights), lift, folding
const G := [
	{on = [0.0, .5, .75, .25], duty = .62, sweep = .56, lift = 0.0, fold = 0.0},
	{on = [.25, .75, 0.0, .5], duty = .62, sweep = .56, lift = .85, fold = .8},
	{on = [.5, 0.0, 0.0, .5], duty = .43, sweep = .58, lift = .80, fold = .85},
	{on = [.56, .30, .27, 0.0], duty = .34, sweep = .66, lift = .62, fold = .72},
	{on = [.54, .41, .13, 0.0], duty = .225, sweep = .74, lift = .85, fold = .92},
]
const SRC := ["walk", "walk", "trot", "gallop", "gallop"]
static var T := {}                 # name: {F: PackedFloat32Array of 64*5, H: ..}
static var KEYS := {}
var h: Horse
var J: PackedVector3Array
var I: Dictionary
var gb: Array[Basis] = []
var gp: PackedVector3Array
var hgt := 1.6                     # withers, in the horse's own measure

# --- what it is asked to do (set by whoever drives it) ---
var speed := 0.0                   # metres a second over the ground
var gait := STAND
var lead := 1.0                    # 1 left, -1 right
var slope := Vector2.ZERO          # rise of the ground: sideways (to its right), forwards
var turn := 0.0                    # bend of the body, radians, + to the left
var lean := 0.0
var neck := 0.0                    # 0 carried as it stands, + up, - down (-1 grazing)
var neck_yaw := 0.0
var flex := 0.0                    # chin in (dressage)
var ears := Vector2(.2, .2)        # each: -1 flat back .. 1 forward
var mouth := 0.0
var shut := 0.0                    # eyes
var tail_up := 0.0
var jump := -1.0                   # -1 not; 0 leaves the ground .. 1 lands
var crouch := 0.0                  # before the jump
var rear := 0.0
var piaffe := 0.0                  # steps on the spot
var collect := 0.0                 # higher, shorter steps
var paw := 0.0
var lie := 0.0
var side := 0.0                    # sideways steps, metres a second, + right
# --- inside ---
var ph := 0.0
var w := PackedFloat32Array([1, 0, 0, 0, 0])
var amp := 1.0
var struck: Array[int] = []        # legs that landed since last asked
var down := [true, true, true, true]
var breath := 0.0
var tail_v := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var tail_a := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var flick := 0.0
var flick_in := 2.0
var ear_now := Vector2(.2, .2)
var body_y := 0.0
var body_p := 0.0                  # pitch of the body, + nose up
var body_r := 0.0
var bob := 0.0
var idle := 0.0
var hip := 0.0
var rest_leg := 0.0
var t := 0.0
var seat_v := 0.0
var last_y := 0.0
var phase_seat := 0.0
var hooves: PackedVector3Array = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var fine := true                   # near: all of it. far: no hair, ears or tail

static func load_all() -> void:
	if T.size(): return
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/horse/gaits.json"))
	for g in d:
		var o := {}
		for p in ["F", "H"]:
			var a := PackedFloat32Array(); for r in d[g][p]: a.append_array(PackedFloat32Array(r))
			o[p] = a; o["duty" + p] = float(d[g]["duty" + p]); o["sweep" + p] = float(d[g]["sweep" + p]); o["mid" + p] = (float(d[g][p][0][0]) + float(d[g][p][int(round(d[g]["duty" + p] * 64.0))][0])) * .5
		T[g] = o

func _init(x: Horse) -> void: h = x; load_all(); reset(); t = randf() * 60.0; flick_in = randf() * 4.0

func reset() -> void:
	J = h.J; I = HorseMesh.idx; gb.resize(J.size()); gp.resize(J.size()); hgt = J[I.scapL].y * 1.11
	for i in J.size(): gb[i] = Basis.IDENTITY; gp[i] = J[i]

static func rx(a: float) -> Basis: return Basis(Vector3.RIGHT, a)

## one leg's table: k 0..1 since it landed. -> forward, height, hoof, pastern, cannon
func _step(g: int, fore: bool, k: float) -> PackedFloat32Array:
	var s: Dictionary = T[SRC[g]]; var p := "F" if fore else "H"; var a: PackedFloat32Array = s[p]; var d0: float = s["duty" + p]; var d: float = G[g].duty
	var u := k / d * d0
	if k >= d:      # leaves and meets the ground as fast as the ground goes by
		var z := (k - d) / (1.0 - d); var m := minf((1.0 - d) * d0 / d / (1.0 - d0), 2.8); u = d0 + (1.0 - d0) * (z * z * (3.0 - 2.0 * z) + m * z * (1.0 - z) * (1.0 - 2.0 * z))
	var x := u * 64.0; var i := int(x) % 64; var f := x - floorf(x); var j := (i + 1) % 64; i *= 5; j *= 5
	var o := PackedFloat32Array([0, 0, 0, 0, 0]); for q in 5: o[q] = lerpf(a[i + q], a[j + q], f)
	var k2: float = G[g].sweep / s["sweep" + p]; o[0] = (o[0] - s["mid" + p]) * k2 + (.02 if fore else -.01) + (.05 if g == GALLOP and fore else 0.0)
	o[1] *= G[g].lift; for q in [2, 3, 4]: o[q] *= G[g].fold
	return o

## how far one stride goes at this gait and speed, in metres
func stride(g: int) -> float: return maxf(.1, G[g].sweep * amp / G[g].duty * hgt * h.scale.x)

func update(dt: float) -> void:
	t += dt; breath += dt * (1.6 + w[CANTER] * 5.0 + w[GALLOP] * 9.0 + maxf(0, seat_v) * 0.0)
	var tw := PackedFloat32Array([0, 0, 0, 0, 0]); tw[gait] = 1.0; var rate := dt * (3.2 if gait > STAND else 4.0)
	var sum := 0.0
	for i in 5: w[i] = move_toward(w[i], tw[i], rate); sum += w[i]
	for i in 5: w[i] /= sum
	# --- the clock: it runs exactly as fast as the ground goes by
	var nominal: float = [1.0, 1.65, 3.6, 5.8, 12.5][gait] * sqrt(hgt * h.scale.x / 1.6); amp = lerpf(amp, clampf(pow(maxf(absf(speed), .05) / nominal, .55), .42, 1.12) if gait > STAND else .6, 1.0 - exp(-dt * 6.0))
	var len := 0.0; var mv := 1.0 - w[STAND]
	for i in range(1, 5): len += w[i] * stride(i)
	var rate2 := absf(speed) / maxf(len / maxf(mv, .01), .2) if mv > .01 else 0.0; rate2 = maxf(rate2, piaffe * 1.0); if absf(side) > .05: rate2 = maxf(rate2, .75)
	var was := ph; ph = fposmod(ph + rate2 * dt * signf(speed if absf(speed) > .02 else 1.0), 1.0)
	# --- body
	var a2 := TAU * ph; var L := lead; var sw := w[WALK]; var tr := w[TROT]; var ca := w[CANTER]; var ga := w[GALLOP]; var air := jump >= 0.0
	var y := sw * (-.010 + .009 * cos(a2 * 2.0 + .6)) + tr * (-.012 + .024 * -cos(a2 * 2.0 - 1.5)) * lerpf(amp, 1.2, collect) + ca * (-.010 + .034 * sin(a2 - 4.3 + .0)) + ga * (-.030 + .030 * sin(a2 - 4.0))
	var p := ca * .062 * cos(a2 - .35) + ga * .050 * cos(a2 - .45) + tr * .006 * sin(a2 * 2.0) + sw * .008 * sin(a2 * 2.0)
	var r := sw * .022 * sin(a2 + .5) + tr * .008 * sin(a2) + ca * .018 * L
	y -= crouch * .07; p += crouch * -.03
	var gp_ := atan(slope.y) * .82; var gr := atan(slope.x) * .35
	if air:
		var u := jump; p += lerpf(.34, -.36, smoothstep(.02, .98, u)) * jump_k; y += .02
	# leaving the ground and coming down: what would change at once is carried over and fades
	var flip := air != was_air; was_air = air; fade *= exp(-dt * 11.0); give = Vector2.ZERO if fine and dt > .2 else give * exp(-dt * 11.0)
	if flip: fade = 1.0; give.x = last_p - p; legs0 = legs1.duplicate()
	p += give.x; last_p = p
	p += rear * .92; y += rear * .30 * hgt * .5
	body_y = lerpf(body_y, y * hgt, 1.0 - exp(-dt * 30.0)); body_p = p + gp_; body_r = lerpf(body_r, r + gr + lean, 1.0 - exp(-dt * 12.0))
	# standing: weight shifts, one hind foot rests
	idle = fposmod(t * .045, 1.0); var st := w[STAND] * (1.0 - rear) * (1.0 - lie)
	hip = lerpf(hip, st * (.5 if idle < .42 else (-.5 if idle > .52 and idle < .94 else 0.0)), 1.0 - exp(-dt * 1.5))
	_pose(dt, st, a2, was)
	if fine: _tail(dt, a2)
	_send()

var was_air := false
var fade := 0.0
var give := Vector2.ZERO           # pitch and the bend of the back still to be made up
var last_p := 0.0
var last_tuck := 0.0
var legs0 := []
var legs1 := []
var off := [[Vector3.ZERO, Vector3.ZERO], [Vector3.ZERO, Vector3.ZERO], [Vector3.ZERO, Vector3.ZERO], [Vector3.ZERO, Vector3.ZERO]]
var sag := 0.0
var sag_to := 0.0
var jump_k := 1.0                  # how much of an arc

func _pose(dt: float, st: float, a2: float, was: float) -> void:
	var sw := w[WALK]; var tr := w[TROT]; var ca := w[CANTER]; var ga := w[GALLOP]; var L := lead; var air := jump >= 0.0
	var piv := Vector3(0, hgt * .74, J[I.pelvis].z if rear > .01 else lerpf(J[I.chest].z, J[I.pelvis].z, .45))
	var B := Basis(Vector3.UP, 0.0) * Basis(Vector3.BACK, -body_r + hip * .05) * rx(body_p)
	var o := piv + Vector3(0, body_y - lie * hgt * .52, rear * .18 * hgt); gb[0] = Basis.IDENTITY; gp[0] = Vector3.ZERO
	gb[1] = B; gp[1] = o + B * (J[1] - piv)
	# the back rounds in the canter and gallop: the pelvis tucks as the hind legs come under
	var tuck := ca * .10 * sin(a2 + .9) + ga * .19 * sin(a2 + .9) + crouch * .20 + flex * .05
	if air: tuck += lerpf(-.16, .30, smoothstep(.1, .8, jump)) * jump_k
	if fade == 1.0: give.y = last_tuck - tuck
	tuck += give.y; last_tuck = tuck
	_child(I.pelvis, Basis(Vector3.UP, -turn * .35 + sw * .035 * sin(a2 - .4)) * Basis(Vector3.BACK, sw * .045 * cos(a2 + .4) + tr * .02 * sin(a2) + hip * .09) * rx(-tuck))
	_child(I.chest, Basis(Vector3.UP, turn * .35 - sw * .02 * sin(a2)) * rx(-tuck * -.12 + sin(breath) * .0015))
	# --- neck: nods in the walk, rows in the canter
	var nod := sw * (.055 * sin(a2 * 2.0 - .9)) + ca * -.085 * cos(a2 - .55) + ga * -.12 * cos(a2 - .75) + tr * .012 * sin(a2 * 2.0) + sin(t * .7) * .01 * st
	var up := neck; if air: up += lerpf(.12, -.30, sin(clampf(jump, 0, 1) * PI)) * jump_k
	var stretch := -.26 * ga * clampf(amp, 0, 1); var low := maxf(0.0, -up); var each := nod * .5 + stretch * .3 + maxf(up, 0.0) * .20 + flex * .05 - gp_comp()
	var ny := (neck_yaw + turn * .9) * .25
	# grazing: the neck folds at its root and the head hangs from it
	_child(I.neck1, Basis(Vector3.UP, ny) * rx(each * 1.15 - low * .92)); _child(I.neck2, Basis(Vector3.UP, ny) * rx(each - low * .52)); _child(I.neck3, Basis(Vector3.UP, ny) * rx(each * .85 - low * .24)); _child(I.neck4, Basis(Vector3.UP, ny) * rx(each * .6 - flex * .22 - low * .02))
	_child(I.head, Basis(Vector3.UP, ny * .6) * rx(-each * 1.9 - flex * .42 + maxf(up, 0.0) * .1 + low * .98 - body_p * .25))
	_child(I.jaw, rx(.135 - mouth * .40))
	if fine:
		ear_now = ear_now.lerp(ears, 1.0 - exp(-dt * 7.0))
		for q in 2:
			var e: float = ear_now[q]; var sg := -1.0 if q == 0 else 1.0; _child(I.earL if q == 0 else I.earR, Basis(Vector3.UP, sg * lerpf(1.5, -.12, clampf(e * .5 + .5, 0, 1))) * rx(lerpf(.95, -.12, clampf(e * .5 + .5, 0, 1))))
	# --- legs. how low the body must come for every standing hoof to be reached
	var tg: Array = []; var need := 0.0; var on := [0.0, 0.0, 0.0, 0.0]
	for q in 4:
		var fore := q < 2; var left := q % 2 == 0; var src: int = q if L > 0.0 else [1, 0, 3, 2][q]; var v := PackedFloat32Array([0, 0, 0, 0, 0]); var stands := st
		for g in range(1, 5):
			if w[g] < .002: continue
			var k := fposmod(ph - G[g].on[src], 1.0); var s := _step(g, fore, k); var x := w[g]; for e in 5: v[e] += s[e] * x * (amp if e == 0 else lerpf(.55, 1.0, amp) if e == 1 else lerpf(.7, 1.0, amp))
			stands += x * smoothstep(0.0, .05, k) * (1.0 - smoothstep(G[g].duty - .07, G[g].duty, k))
		if collect > 0.0: v[1] *= 1.0 + collect * .5; v[4] *= 1.0 + collect * .2
		if speed < -.02: v[0] = v[0]
		var hj := J[I["hoof" + ("F" if fore else "H") + ("L" if left else "R")]]; var c := Vector3(hj.x, 0, hj.z)
		c.z -= v[0] * hgt * (1.0 - piaffe) + 0.0; var hh := v[1] * hgt; var ang := Vector3(v[2], v[3], v[4])
		if absf(side) > .05: var sd := sin(TAU * (ph + .5 * float(q == 0 or q == 3))); c.x += sd * .10 * signf(side); hh += maxf(0, cos(TAU * (ph + .5 * float(q == 0 or q == 3)))) * .05
		if st > .01 and not fore: var rl := clampf(hip * 2.0 * (1.0 if left else -1.0), 0, 1) * st; hh += rl * .012; ang += Vector3(-.75, -.5, -.05) * rl; c.z -= rl * .10; stands -= rl
		if paw > 0.0 and q == 0: var pk := sin(t * 5.5) * .5 + .5; c.z -= (.25 - pk * .3) * paw * hgt * .6; hh += maxf(0.0, cos(t * 5.5)) * .16 * paw; ang += Vector3(-.5, -.6, -.7) * paw * maxf(0.0, cos(t * 5.5)); stands -= paw
		c.x -= turn * .03 * (1.0 if fore else -1.0); c.y = slope.x * c.x - slope.y * c.z + hh
		if air or rear > .01 or lie > .01:
			var a := _air(fore, left, hj); var m: float = a[3]; c = c.lerp(a[0], m); ang = ang.lerp(a[1], m); stands *= 1.0 - m
		if fade == 1.0 and legs0.size() == 4: off[q] = [legs0[q][0] - c, legs0[q][1] - ang]
		if fade > .01: c += off[q][0] * fade; ang += off[q][1] * fade
		on[q] = clampf(stands, 0, 1) * (1.0 - fade); tg.append([c, ang])
	legs1 = tg
	# struck the ground?
	if w[STAND] < .9 and not air:
		for q in 4: var src2: int = q if L > 0.0 else [1, 0, 3, 2][q]; var k3 := fposmod(ph - G[maxi(gait, 1)].on[src2], 1.0); var k0 := fposmod(was - G[maxi(gait, 1)].on[src2], 1.0); if k3 < k0 - .5: struck.append(q)
	for pass_ in 2:
		for q in 4:
			var fore := q < 2; var s := "L" if q % 2 == 0 else "R"; var a: Vector3 = tg[q][1]; var c: Vector3 = tg[q][0]
			var ih: int = I[("hoofF" if fore else "hoofH") + s]; var ip: int = I[("pastF" if fore else "pastH") + s]; var ic: int = I[("cannonF" if fore else "cannonH") + s]; var ib: int = I[("fore" if fore else "tib") + s]; var ia: int = I[("hum" if fore else "fem") + s]
			var gs: float = atan(slope.y) * on[q]; var hb := rx(a.x + gs); var hp := c + hb * Vector3(0, J[ih].y, 0); var pb := rx(a.y + gs * .3); var pp := hp - pb * (J[ih] - J[ip]); var cb := rx(a.z); var cp := pp - cb * (J[ip] - J[ic])
			var root := _shoulder(fore, s, clampf((J[ih].z - c.z) / hgt, -.6, .6), a.z); var l1 := J[ia].distance_to(J[ib]); var l2 := J[ib].distance_to(J[ic]); var far := root.distance_to(cp); var mx := (l1 + l2) * .995
			if pass_ == 0:
				if far > mx: var dx := Vector2(root.x - cp.x, root.z - cp.z).length(); var yy := sqrt(maxf(mx * mx - dx * dx, .01)); need = maxf(need, (root.y - cp.y - yy) * on[q])
				continue
			gb[ih] = hb; gp[ih] = hp; gb[ip] = pb; gp[ip] = pp; gb[ic] = cb; gp[ic] = cp; hooves[q] = c
			if far > mx * .93:      # nearly straight, or too far: the leg gives softly and the hoof comes along
				var m0 := mx * .93; var to := m0 + (mx - m0) * (1.0 - exp(-(far - m0) / (mx - m0))); var pull := (root - cp).normalized() * (far - to); for i in [ih, ip, ic]: gp[i] += pull
				cp += pull; far = to; hooves[q] += pull
			var d := (cp - root) / maxf(far, .001); var ca2 := clampf((l1 * l1 + far * far - l2 * l2) / (2.0 * l1 * far), -1.0, 1.0); var rest := J[ib] - J[ia]; var bend := Vector3(0, 0, 1.0 if fore else -1.0); bend = (bend - d * bend.dot(d)).normalized()
			var kn := root + (d * ca2 + bend * sqrt(1.0 - ca2 * ca2)) * l1; gb[ia] = Basis(Quaternion(rest.normalized(), (kn - root).normalized())); gp[ia] = root; gb[ib] = Basis(Quaternion((J[ic] - J[ib]).normalized(), (cp - kn).normalized())); gp[ib] = kn
		# the body sinks a little, and slowly: never from one picture to the next, or horse and rider jerk at every step
		if pass_ == 0:
			sag_to = lerpf(sag_to, minf(need, .16 * hgt) if not air else 0.0, 1.0 - exp(-dt * 7.0)); sag = lerpf(sag, sag_to, 1.0 - exp(-dt * 7.0))
			for i in gp.size(): gp[i].y -= sag

func gp_comp() -> float: return clampf(body_p, -.5, .5) * .18

func _shoulder(fore: bool, s: String, fwd: float, can: float) -> Vector3:
	if fore:
		var i: int = I["scap" + s]; _child(i, rx(clampf(fwd * .55 - minf(can, 0.0) * .06, -.35, .35))); var k: int = I["hum" + s]; return gp[i] + gb[i] * (J[k] - J[i])
	var f: int = I["fem" + s]; return gp[I.pelvis] + gb[I.pelvis] * (J[f] - J[I.pelvis])

func _child(i: int, b: Basis) -> void: var p := HorseMesh.parents[i]; gb[i] = gb[p] * b; gp[i] = gp[p] + gb[p] * (J[i] - J[p])

## legs that are off the ground for good: over a fence, rearing, lying. -> where the sole is, angles, -, how much of it
func _air(fore: bool, left: bool, hj: Vector3) -> Array:
	var c := Vector3(hj.x, 0, hj.z); var a := Vector3.ZERO; var m := 0.0
	if lie > .01:
		m = lie; c = Vector3(hj.x * (1.5 if fore else 1.7), .05, hj.z + (-.02 if fore else -.42)); a = Vector3(-2.2, -2.0, -2.0) if fore else Vector3(-1.5, -1.3, -1.25); return [c, a, 0, m]
	if rear > .01:
		m = smoothstep(.0, .35, rear) if fore else 0.0; var k := sin(t * 6.0 + (0.0 if left else 1.6)) * .5 + .5; var P := gp[1] + gb[1] * (Vector3(hj.x, hgt * .42 + k * .16, J[I.humL].z - .22 - k * .12) - J[1]); c = P; a = Vector3(-1.7 + k * .6, -1.6 + k * .5, -1.5 + k * .7); return [c, a, 0, m]
	var u := jump; var B := gb[1]; var o := gp[1] - J[1]
	if fore:
		# folds up tight at once, reaches out to land
		var fold := smoothstep(-.02, .22, u) * (1.0 - smoothstep(.62, .95, u)); var reach := smoothstep(.62, .98, u); var lag := .03 if left == (lead > 0.0) else -.01
		var fz := J[I.foreL].z; var tight := Vector3(hj.x, hgt * .40, fz - .02 + lag); var out := Vector3(hj.x, 0.02, hj.z - (.24 + lag * 2.0) * hgt); var up := Vector3(hj.x, hgt * .16, hj.z - .10 * hgt)
		var P := up.lerp(tight, fold).lerp(out, reach); c = o + J[1] + B * (P - J[1]); if reach > 0.0: c.y = lerpf(c.y, -.01, smoothstep(.85, 1.0, u))
		a = Vector3(-.9, -.8, -.6).lerp(Vector3(-2.35, -2.15, -1.85), fold).lerp(Vector3(.12, .10, .16), reach); a += Vector3.ONE * body_p * (1.0 - reach); m = smoothstep(-.02, .10, u) * (1.0 - smoothstep(.97, 1.0, u) * .4)
	else:
		# pushes off behind, then hocks up, then under for the landing
		var trail := 1.0 - smoothstep(.05, .42, u); var under := smoothstep(.68, 1.0, u); var tuck := Vector3(hj.x, hgt * .34, hj.z + .10 * hgt); var back := Vector3(hj.x, .06, hj.z + .52 * hgt); var land := Vector3(hj.x, hgt * .10, hj.z - .26 * hgt)
		var P := tuck.lerp(back, trail).lerp(land, under); c = o + J[1] + B * (P - J[1]); a = Vector3(-1.5, -1.25, -.95).lerp(Vector3(-1.35, -1.0, -.62), trail).lerp(Vector3(-.1, -.05, .35), under); a += Vector3.ONE * body_p * .6; m = 1.0
	return [c, a, 0, m]

## the tail: each piece hangs, lags behind, swishes at flies
func _tail(dt: float, a2: float) -> void:
	flick_in -= dt; if flick_in < 0.0: flick_in = randf_range(2.0, 7.0) if w[STAND] > .5 else randf_range(4, 12); flick = 1.0
	flick = move_toward(flick, 0.0, dt * 1.1); var fl := sin(flick * TAU * 1.5) * flick
	var lift := tail_up * .75 + w[GALLOP] * .75 + w[CANTER] * .42 + w[TROT] * .28 + (.35 if jump >= 0.0 else 0.0); var wag := w[WALK] * .06 * sin(a2) + w[TROT] * .05 * sin(a2) + turn * .3
	var d := minf(dt, .033)
	for i in 6:
		# x: lifted out behind (a turn about -x), y: to the side
		var want := Vector2(lift * [1.0, .35, -.02, -.12, -.10, -.05][i] + bobv * [.0, .05, .09, .12, .14, .16][i], wag * .4 + fl * [.10, .22, .30, .32, .3, .25][i]); var acc: Vector2 = (want - tail_a[i]) * [160.0, 120.0, 85.0, 62.0, 48.0, 38.0][i] - tail_v[i] * [17.0, 13.0, 9.5, 7.5, 6.5, 5.5][i]
		tail_v[i] += acc * d; tail_a[i] += tail_v[i] * d; _child(I["tail%d" % (i + 1)], Basis(Vector3.BACK, tail_a[i].y) * rx(-tail_a[i].x))
	var yn := gp[I.pelvis].y; bobv = lerpf(bobv, clampf((yn - last_y) / maxf(dt, .004), -1.5, 1.5), 1.0 - exp(-dt * 16.0)); last_y = yn
var bobv := 0.0

func _send() -> void:
	var s := h.sk; var par := HorseMesh.parents
	for i in J.size():
		var p := par[i]
		if p < 0: s.set_bone_pose_position(i, gp[i]); s.set_bone_pose_rotation(i, gb[i].get_rotation_quaternion()); continue
		var q := gb[p].inverse(); s.set_bone_pose_position(i, q * (gp[i] - gp[p])); s.set_bone_pose_rotation(i, (q * gb[i]).get_rotation_quaternion())
	if fine:
		var bl := Vector3(0, .10, 1.0) * clampf(absf(speed) / 9.0, 0, 1.4); h.mane.set_shader_parameter("blow", bl); h.tailm.set_shader_parameter("blow", bl * .5); h.mane.set_shader_parameter("bounce", clampf(-bobv * .5, -1, 1)); h.eye.set_shader_parameter("shut", maxf(shut, 1.0 if fposmod(t, 4.3) < .13 else 0.0))

## where a point of a bone's resting place is now, in the horse's node
## a point near a bone, measured from the bone
func by(bone: String, o: Vector3) -> Vector3: return at(bone, J[I[bone]] + o)
func at(bone: String, p: Vector3) -> Vector3: var i: int = I[bone]; return gp[i] + gb[i] * (p - J[i])
