class_name Steed
extends Node3D
## A horse that goes somewhere. The same legs for yours, the rivals and the ones in the paddock; who steers calls drive().
signal landed(how: float)
signal refused(o: Hurdle)
signal leapt(q: int)
const PULL := 13.0
var w: World
var h: Horse
var D := {}                        # the saved horse, if it is one of hers
var id := -1
var yaw := 0.0
var speed := 0.0
var vy := 0.0
var air := false
var fly := 0.0                     # how long it has been in the air
var dur := .8
var coil := 0.0                    # gathers itself before it leaves the ground
var leap_rise := .6
var breath := 100.0
var spent := false
var stat := {"speed": 7.0, "jump": 7.0, "agility": 7.0, "stamina": 7.0, "manners": 7.0}
var acc := Vector2.ZERO
var flat_ := 0.0                   # turning rate
var keen := 1.0                    # how quickly it comes round: hers is quicker than the others
var side := 0.0
var stop_t := 0.0                  # refusing
var rear_t := 0.0
var spin_t := 0.0
var bow_t := 0.0
var gy := 0.0
var slope := Vector2.ZERO
var wet := -1.0
var busy := ""                     # eat, drink, lie, led, or nothing
var graze := 0.0
var over: Hurdle                   # what it is jumping
var quality := 0
var mute := false
var top_k := 1.0
var far := 0.0
var ghost := false                 # walks through other horses
var dir2 := Vector2.ZERO
var skip := 0
var held_dt := 0.0
static var all: Array[Steed] = []

func _init(world: World, look: Dictionary, data := {}) -> void: w = world; D = data; h = Horse.new(); add_child(h); h.setup(look); figure(); physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
func _enter_tree() -> void: all.append(self)
func _exit_tree() -> void: all.erase(self)
## what it can do: the breed gives the start, training the rest, and a tired, hungry or sad horse gives less
func figure() -> void:
	var b: Array = Coats.kind(h.look).stats; var ks := ["speed", "jump", "agility", "stamina", "manners"]; var k := 1.0
	if D.size(): k = lerpf(.86, 1.0, clampf((D.food + D.water + D.joy + D.fit) / 280.0, 0, 1))
	for i in 5: stat[ks[i]] = (b[i] * .62 + (D.skill[ks[i]] * .055 if D.size() else 3.0)) * k * lerpf(.55, 1.0, smoothstep(.3, 1.0, h.look.age))
func size() -> float: return h.H / 1.6
func top() -> float: return (10.6 + stat.speed * .62) * lerpf(.7, 1.0, smoothstep(.2, 1.0, h.look.age)) * top_k
## the fastest it can go all day: training for stamina raises it
func easy_() -> float: return minf(7.8 + stat.stamina * .22, top() - .5)
## the highest it can clear, metres
func scope_() -> float: return .62 + stat.jump * .125 + (.25 if h.look.breed == "unicorn" else 0.0)
func fwd() -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))
func put(p: Vector3, y: float) -> void: position = p; position.y = w.level(p.x, p.z); gy = position.y; yaw = y; rotation.y = y; speed = 0.0; air = false; vy = 0.0; stop_t = 0.0; acc = Vector2.ZERO; coil = 0.0; back_t = 0.0; spin_t = 0.0; flat_ = 0.0; side = 0.0; over = null      # nothing it had begun goes on in the new place

## dir: where to, on the flat, its length how much. go: canter and gallop. slow: hold back
func drive(dt: float, dir: Vector2, go := 0.0, slow := 0.0) -> void:
	dt = minf(dt, .05); var n := ceili(dt / .0171); for i in n: _move(dt / n, dir, go, slow)
	pose(dt)

func want_speed(m: float, go: float, slow: float) -> float:
	var s := size(); var q := 0.0
	if m > .12: q = lerpf(1.35, 1.9, clampf((m - .12) / .4, 0, 1)) * s if m < .56 else lerpf(3.4, 4.3, (m - .56) / .44) * sqrt(s)
	if go > .06: q = maxf(q, lerpf(5.6, 7.2, clampf(go / .55, 0, 1)) * sqrt(s) if go < .6 else lerpf(7.4, top(), (go - .6) / .4)); q = minf(q, top())
	if spent: q = minf(q, 7.0 * sqrt(s))
	return q * (1.0 - slow * .82)

func _move(dt: float, dir: Vector2, go: float, slow: float) -> void:
	var m := minf(dir.length(), 1.0); var x := position; var was := speed; var f := fwd(); far += speed * dt
	if stop_t > 0.0: stop_t -= dt; go = 0.0; m = 0.0
	if rear_t > 0.0 or bow_t > 0.0: go = 0.0; m = 0.0
	if air: _air(dt, dir, m); return
	if back_t > 0.0 and stop_t <= 0.0: back_t -= dt; go = 0.0; slow = 1.0; m = 0.0
	var want := want_speed(m, go, slow)
	if slow > .15 and was < .4 and go < .1: want = -1.25 * slow if m < .35 or dir.normalized().dot(Vector2(f.x, f.z)) < -.3 else want
	# heading
	var rate := 0.0; var hard_ := 0.0
	if m > .12 and want >= 0.0:
		var d := wrapf(atan2(-dir.x, -dir.y) - yaw, -PI, PI); var grip = (6.3 + stat.agility * .50) * (1.0 + slow * .5); var most := minf(2.7 * clampf(keen, .6, 1.4), grip * keen / maxf(absf(speed), 1.2)); rate = clampf(d * 4.2, -most, most); hard_ = clampf((absf(d) - 1.0) / 1.2, 0, 1) if keen > 1.0 else 0.0
		if absf(d) > 1.2: want *= lerpf(1.0, .35, clampf((absf(d) - 1.2) / 1.4, 0, 1)); if absf(d) > 2.2 and speed < 1.0: want = minf(want, .5)
	elif want < 0.0 and m > .12: rate = clampf(dir.x * cos(yaw) - dir.y * sin(yaw), -1, 1) * -.7
	flat_ = lerpf(flat_, rate, 1.0 - exp(-dt * (7.0 if absf(speed) < 5.0 else 5.0) * maxf(1.0, minf(keen, 1.4))))
	if spin_t > 0.0: spin_t -= dt; flat_ = 5.2 * signf(spin_t) if spin_t > 0.0 else flat_; want = 0.0
	yaw = wrapf(yaw + flat_ * dt, -PI, PI); f = fwd()
	# pace
	if wet > .25: want = minf(want, lerpf(7.5, 2.2, clampf(wet - .25, 0, 1)))
	var up = (2.6 + stat.speed * .16) * (1.0 if want < 7.5 else .82); var dn := 4.0 + slow * 5.5 + (3.0 if want < 1.0 else 0.0); dn += hard_ * 5.0; if stop_t > 0.0: dn = 16.0      # it sits down and comes round
	if slope.y > .05: want *= 1.0 - clampf(slope.y * .55, 0, .4)
	speed = move_toward(speed, want, (up if want > speed else dn) * dt)
	# breath
	var hard := clampf((speed - easy_()) / maxf(top() - easy_(), 1.0), 0, 1); var burn = hard * (9.4 - stat.stamina * .62); breath = clampf(breath - burn * dt + (0.0 if hard > 0.0 else 7.5 if speed < 5.0 else 3.0) * dt * (.7 + stat.stamina * .05), 0, 100)
	if breath <= 0.0: spent = true
	elif breath > 32.0: spent = false
	x += f * speed * dt; if absf(side) > .01: x += Vector3(-f.z, 0, f.x) * side * dt
	x = _hold(x, dt)
	if coil > 0.0: coil -= dt; if coil <= 0.0: _go()
	position = x; _ground(dt)

var slip := 0.0
var way_ := 0.0
var way_t := 0.0
## to which side it fits past what it stands against: the near one if it can. It does not change its mind for a moment
func _room(x: Vector3, f: Vector3, s: float, near: float) -> float:
	if w.clock < way_t and way_ != 0.0: return way_
	way_ = near; way_t = w.clock + .8
	for sg in [near, -near]:
		var free := true; for q in [[1.15, .34], [-.62, .38]]: var c: Vector3 = x + f * (q[0] + .1) * s + Vector3(-f.z, 0, f.x) * sg * .95; c.y = position.y; if w.solids.push(c, q[1] * s, 1.7).z > 0.0: free = false
		if free: way_ = sg; break
	return way_
## walls, water, the edge of the world, other horses
func _hold(x: Vector3, dt: float) -> Vector3:
	var s := size(); var f := fwd(); var lift := 1.15 if air else 0.0; var aside := 0.0; x += Vector3(-f.z, 0, f.x) * slip * dt
	for q in ([[.95, .36], [-.62, .40]] if h.look.age > .5 else [[.5, .3], [-.35, .3]]):
		var c: Vector3 = x + f * q[0] * s; c.y = position.y + lift; var r := w.solids.push(c, q[1] * s, 1.7)
		if r.z > 0.0:
			var o := Vector3(r.x - c.x, 0, r.y - c.z); x += o; var into := -o.normalized().dot(f) * signf(speed + .001)
			if into > .5 and q[0] > 0.0 and speed > 2.4 and not air and stop_t <= 0.0 and coil <= 0.0: _balk()
			if into > .35 and not air: speed = move_toward(speed, speed * (1.0 - into * .6), absf(speed) * dt * 9.0 + dt)
			if into > .35 and into < .996 and q[0] > 0.0 and speed > .05 and speed < 2.0 and not air and stop_t <= 0.0: aside = _room(x, f, s, signf(o.x * -f.z + o.z * f.x)) * .9      # past a post or a door frame: it steps to the side
			if into > .35 and into < .995 and q[0] > 0.0 and speed > .2 and not air and stop_t <= 0.0: yaw -= clampf((o.x * -f.z + o.z * f.x) * 40.0, -1.0, 1.0) * dt * 1.6      # round a tree, not into it
			elif q[0] > 0.0 and absf(speed) > .5: yaw += clampf(o.x * -f.z + o.z * f.x, -.1, .1) * -.9      # slides along
	slip = lerpf(slip, aside, 1.0 - exp(-dt * (6.0 if aside != 0.0 else 9.0)))
	# it has eyes of its own: a tree or a post ahead is gone round, if nobody is steering hard
	if speed > 3.0 and not air and h.look.age > .5 and absf(flat_) < 1.0 and Hurdle.ahead(self, 13.0) == null:
		for k in [.35, .7]:
			var c = x + f * (1.2 * s + speed * k); c.y = position.y; var r := w.solids.push(c, .55 * s, 1.7)
			if r.z > 0.0:
				var o := Vector2(r.x - c.x, r.y - c.z); var sd := o.x * -f.z + o.y * f.x; if o.length() > .001: yaw -= (signf(sd) if absf(sd) > .02 else 1.0) * dt * (.85 if k < .5 else .5)
				break
	if not ghost: for o in all:
		if o == self or o.ghost or not o.visible: continue
		var d := Vector2(x.x - o.position.x, x.z - o.position.z); var rr := .78 * (s + o.size()); if d.length_squared() < rr * rr and d.length() > .01: var pu := d.normalized() * (rr - d.length()) * minf(1.0, dt * 6.0); x.x += pu.x; x.z += pu.y
	if w.depth(x.x + f.x * s, x.z + f.z * s) > 1.25 and w.level(x.x + f.x * s, x.z + f.z * s) < 3.0 and w.depth(x.x + f.x * s, x.z + f.z * s) > w.depth(position.x, position.z): x.x = position.x; x.z = position.z; speed = minf(speed, .4)
	x.x = clampf(x.x, -745, 745); x.z = clampf(x.z, -745, 745); return x

## it came to a fence and nobody asked it to jump: it stops, and steps back
var back_t := 0.0
func _balk() -> void:
	var o := Hurdle.ahead(self, 3.2); if o == null: return
	if felt(): Game.main.ctl.rumble(.5, .5, .22)
	stop_t = .7; back_t = 1.5; speed = 0.0; refused.emit(o); if not mute: Sound.play("snort", position + Vector3(0, 1.6, 0), 0.0); Fx.burst("dust", position + fwd(), Vector3.UP, .8, dust())

func _ground(dt: float) -> void:
	var f := fwd(); var s := size(); var a := w.level(position.x + f.x * .7 * s, position.z + f.z * .7 * s); var b := w.level(position.x - f.x * .7 * s, position.z - f.z * .7 * s); var y := (a + b) * .5
	var r := Vector3(-f.z, 0, f.x); var c := w.level(position.x + r.x * .4, position.z + r.z * .4) - w.level(position.x - r.x * .4, position.z - r.z * .4)
	gy = y; position.y = lerpf(position.y, y, 1.0 - exp(-dt * 22.0)) if absf(position.y - y) < .8 else y; slope = slope.lerp(Vector2(clampf(c / .8, -.5, .5), clampf((a - b) / (1.4 * s), -.7, .7)), 1.0 - exp(-dt * 9.0)); wet = w.depth(position.x, position.z) if w.level(position.x, position.z) < w.water_y else -1.0

## ask it to jump. What stands before it decides how high; how well it was judged decides how it goes
func leap() -> bool:
	if air or coil > 0.0 or stop_t > 0.0 or rear_t > 0.0 or speed < 1.6 or wet > .5: return false
	over = Hurdle.ahead(self, 11.0); quality = 0; var rise := .5
	if over:
		var hh := over.tall; rise = clampf(hh - .16, .34, scope_() - .16); dur = 2.0 * sqrt(2.0 * rise / PULL); var d := over.dist(self) + over.deep * .5; var half := speed * dur * .5 + speed * .10; var err := d - half; var help: float = .55 + .75 * float(Game.set_.level_help) + stat.manners * .03
		if d > half + 3.4: over = null; rise = .5
		else: quality = 3 if absf(err) < .5 else 2 if absf(err) < 1.15 else 1; flight = clampf(speed * (1.0 + clampf(err, -help, help) / maxf(half, .5)), 1.6, 19.0) if absf(err) < help * 1.8 else speed
	if over == null: dur = 2.0 * sqrt(2.0 * rise / PULL); flight = speed
	leap_rise = rise; coil = .10; leapt.emit(quality); return true
var flight := 0.0
func _go() -> void:
	if felt(): Game.main.ctl.rumble(.35, .20, .10)
	coil = 0.0; air = true; fly = 0.0; vy = sqrt(2.0 * PULL * leap_rise); speed = flight if flight > 0.0 else speed; if not mute: Sound.play("takeoff", position, -4.0)
func _air(dt: float, dir: Vector2, m: float) -> void:
	fly += dt; vy -= PULL * dt; var f := fwd(); if m > .2: yaw += clampf(wrapf(atan2(-dir.x, -dir.y) - yaw, -PI, PI), -1, 1) * .35 * dt
	var was := position; var x := _hold(position + f * speed * dt, dt); x.y = position.y + vy * dt; position = x; var g := w.level(x.x, x.z); wet = -1.0
	for o in Hurdle.all: o.cross(self, was)
	if x.y <= g and vy < 0.0:
		if felt(): Game.main.ctl.rumble(.25, clampf(absf(vy) * .10, .25, .85), .14)
		position.y = g; air = false; gy = g; landed.emit(absf(vy)); var fast := absf(vy) > 6.5; speed *= .93 if not fast else .8; if over: over.done(self); over = null
		if not mute: Sound.play("land", position, -3.0 + absf(vy)); Fx.burst("dust", position + f * .5, Vector3.UP, .8, dust())

func dust() -> Color: var c := w.ground(position.x, position.z); return Color(.80, .66, .44) if c.g > .4 else Color(.60, .46, .33) if c.r > .4 else Color(.42, .50, .28)
func stride() -> int: var v := absf(speed) / sqrt(size()); var g := h.anim.gait; return 0 if v < .12 else 1 if v < (2.6 if g > 1 else 2.9) else 2 if v < (4.9 if g > 2 else 5.2) else 3 if v < (8.3 if g > 3 else 8.8) else 4

## the look of it
func pose(dt: float) -> void:
	var a := h.anim; rotation.y = yaw; var cam := get_viewport().get_camera_3d() if is_inside_tree() else null; var d2 := cam.global_position.distance_to(global_position) if cam else 0.0; visible = d2 < 420.0
	a.fine = d2 < 45.0; if rear_t > 0.0: rear_t -= dt
	if bow_t > 0.0: bow_t -= dt
	# far off, it is drawn anew less often
	held_dt += dt; skip += 1; if d2 > 60.0 and skip % (2 if d2 < 130.0 else 4) != 0: return
	dt = held_dt; held_dt = 0.0
	a.speed = speed; a.side = side; var g := stride(); if spin_t > 0.0: g = 1; a.speed = 2.2
	if absf(flat_) > .35 and g == 0: g = 1; a.speed = .9
	if absf(side) > .05 and g == 0: g = 1
	if g >= 3 and a.gait < 3: a.lead = 1.0 if flat_ >= 0.0 else -1.0
	elif g >= 3 and absf(flat_) > .45 and signf(flat_) != a.lead and air: a.lead = signf(flat_)
	a.gait = g; a.slope = slope if not air else Vector2(0, 0); a.turn = lerpf(a.turn, clampf(flat_ * (.42 if speed < 6.0 else .55), -.6, .6), 1.0 - exp(-dt * 6.0)); a.lean = lerpf(a.lean, clampf(-flat_ * speed * .016, -.24, .24), 1.0 - exp(-dt * 6.0))
	a.crouch = lerpf(a.crouch, 1.0 if coil > 0.0 else 0.0, 1.0 - exp(-dt * 26.0)); a.jump = clampf(fly / maxf(dur, .1), 0.0, 1.0) if air else -1.0; a.jump_k = clampf(leap_rise * .8, .35, 1.0); a.rear = move_toward(a.rear, 1.0 if rear_t > .45 else 0.0, dt * 2.6)
	a.neck = lerpf(a.neck, (-1.0 if graze > .5 else -.75 if bow_t > .4 else .35 if stop_t > 0.0 else .12 if spent else 0.0), 1.0 - exp(-dt * 2.6)); a.mouth = maxf(0.0, sin(Time.get_ticks_msec() * .009 + id)) * .3 if graze > .5 and speed < .1 else .15 if spent else 0.0
	if absf(speed) > 7.0: a.ears = Vector2(-.2, -.2)
	elif stop_t > 0.0: a.ears = Vector2(-1, -1)
	elif randf() < dt * .5: a.ears = Vector2(randf_range(-.4, .9), randf_range(-.4, .9))
	acc = acc.lerp(Vector2(flat_ * speed * .06, 0.0), 1.0 - exp(-dt * 5.0))
	var r := h.rider
	if r:
		var p := r.anim; p.fold = lerpf(p.fold, .75 + .2 * leap_rise if air else .34 if coil > 0.0 else clampf((speed - 8.0) / 5.0, 0, 1) * .52, 1.0 - exp(-dt * (13.0 if air or coil > 0.0 else 4.0))); var two = h.look.tack.saddle == "western" if h.look.has("tack") else false
		p.rise = lerpf(p.rise, maxf(0.0, sin(a.ph * TAU)) * .085 if g == 2 and not two else 0.0, 1.0 - exp(-dt * 18.0)); p.look_at_yaw = lerpf(p.look_at_yaw, clampf(flat_ * .5, -.7, .7), 1.0 - exp(-dt * 5.0))
	h.update(dt, acc)
	for l in a.struck: _step(l, g, d2)
	a.struck.clear()

func _step(l: int, g: int, d2: float) -> void:
	var c := h.global_transform * a_hoof(l); var on := w.ground(c.x, c.z); var deck := w.level(c.x, c.z) > w.height(c.x, c.z) + .05; var k := "hoof_water" if wet > .05 else "hoof_wood" if deck else "hoof_stone" if w.places and w.places.inside(c) else "hoof_sand" if on.g > .4 else "hoof_dirt" if on.r > .45 else "hoof_grass"
	if d2 < 70.0 and not mute: Sound.play(k, c, [-20, -13, -9, -6, -3][g] - (0.0 if d2 < 12.0 else 3.0), randf_range(.92, 1.08) / sqrt(size()), 5.0)
	if felt(): var hard := {"hoof_stone": 1.35, "hoof_wood": 1.5, "hoof_dirt": 1.1, "hoof_water": .7}.get(k, .85) as float; Game.main.ctl.hum([0.0, .05, .10, .15, .20][g] * hard, [0.0, 0.0, .05, .12, .20][g] * hard, .07)
	if d2 > 60.0: return
	if wet > .05:
		Fx.burst("splash", Vector3(c.x, w.water_y, c.z), Vector3.UP, .35 + g * .14)
		if l == 0: Fx.ripple(Vector3(c.x, w.water_y + .02, c.z), 1.0 + g * .4)
	elif g >= 3 and (on.r > .35 or on.g > .35) or g >= 4 and randf() < .5: Fx.burst("puff" if on.r + on.g > .4 else "turf", c, -fwd() * .6 + Vector3.UP, .6 + g * .16, dust())
## the one she sits on: what it does is felt in the controller
func felt() -> bool: return not mute and Game.main != null and Game.main.pl != null and Game.main.pl.steed == self and Game.main.ctl != null
func a_hoof(l: int) -> Vector3: return h.anim.hooves[l]
func rear() -> void:
	if not air and absf(speed) < 3.0 and rear_t <= 0.0: rear_t = 1.7; speed = 0.0; if not mute: Sound.play("neigh", position + Vector3(0, 1.8, 0), -2.0, 1.0 / size())
