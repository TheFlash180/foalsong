class_name Player
extends Walker
## You: on foot or in the saddle. Reads the buttons, and hands them to the girl or to the horse.
signal mounted
signal got_off
var ctl: Controls
var cam: CamRig
var main: Node
var steed: Steed                  # what she sits on
var mode := "foot"                # foot, up, ride, down, still
var frozen := false
var t := 0.0
var from := Transform3D.IDENTITY
var side_ := -1.0
var led: Steed                    # the horse on the rope
var hold := ""                    # what she carries: hay, oats, water, fork, brush …
var carried: Node3D
var auto_ := Vector2.ZERO         # a test or a scene steers
var go := 0.0
var pat_t := 0.0
var last_use := 0.0
func _init(world: World, look: Dictionary) -> void: super(world, look)
func at() -> Vector3: return steed.position if steed and mode == "ride" else position
func heading() -> float: return steed.yaw if steed and mode == "ride" else yaw
func riding() -> bool: return mode == "ride"
func pace() -> float: return steed.speed if mode == "ride" else speed

func _process(dt: float) -> void:
	if w == null or w.water == null or cam == null: return
	var s := ctl.move(); var dir := Vector2.ZERO; if not frozen and main.can_move(): dir = s.rotated(-cam.yaw) if s.length() > .01 else Vector2.ZERO
	var free: bool = not frozen and main.can_move()
	if auto_ != Vector2.ZERO: dir = auto_
	_whole()
	match mode:
		"foot": _stroking(dt); _leading(dt); drive(dt, dir, ctl.strength("go") if free else 0.0)
		"up": _up(dt)
		"down": _down(dt)
		"ride":
			go = ctl.strength("go") if free else 0.0; var slow := ctl.strength("slow") if free else 0.0
			# with the trigger alone the horse simply goes on, straight ahead
			if go > .1 and dir.length() < .15: var f := steed.fwd(); dir = Vector2(f.x, f.z) * .7
			elif slow > .2 and ctl.move().y > .4 and steed.speed < .5: dir = Vector2(ctl.move().x, 0).rotated(-steed.yaw)
			elif dir.length() > .15 and Game.set_.steer != 1.0: var k: float = Game.set_.steer; var a := wrapf(atan2(-dir.x, -dir.y) - steed.yaw, -PI, PI) * k; dir = Vector2(-sin(steed.yaw + a), -cos(steed.yaw + a)) * dir.length()
			steed.drive(dt, dir, go, slow); position = steed.position; yaw = steed.yaw
			if free:
				if ctl.hit("jump"): steed.leap()
				if ctl.hit("trick") and main.contest == null: steed.rear()
				if Game.set_.auto_jump and not steed.air and steed.coil <= 0.0: var o := Hurdle.ahead(steed, 9.0); if o: var need := clampf(o.tall - .16, .34, steed.scope_() - .16); var half := steed.speed * sqrt(2.0 * need / Steed.PULL) + steed.speed * .1; if o.dist(steed) + o.deep * .5 < half + steed.speed * .02 and steed.speed > 3.0: steed.leap()
			if pat_t > 0.0: pat_t -= dt; who.anim.pat = minf(1.0, pat_t * 3.0)
			else: who.anim.pat = 0.0
		"still": speed = 0.0; pose(dt)
	if carried: _carry()
	RenderingServer.global_shader_parameter_set("g_player", Vector4(at().x, at().y, at().z, 1.5 if mode == "ride" else .55))

## the hand that holds the lead rope, in front of her and a little out
var lead_w := 0.0
var lead_side := 1.0            # the horse goes on the side it was on when she took the rope
func _leading(dt: float) -> void:
	if led == null and lead_w <= 0.0 or fond_t > 0.0: return
	# she turned and the horse is on her other side now: she changes hands
	var over := led != null and (global_transform.affine_inverse() * (led.position + led.fwd() * .5 * led.size())).x * lead_side < -.3
	lead_w = move_toward(lead_w, 1.0 if led and not over else 0.0, dt * 4.0); if over and lead_w <= 0.0: lead_side = -lead_side
	var at_ := Vector3(.33 * lead_side, 1.06 + .015 * sin(who.anim.phase * TAU * 2.0), -.20); var k := smoothstep(0.0, 1.0, lead_w)
	if lead_side > 0.0: who.anim.hand_r = at_; who.anim.hand_w = Vector2(0, k); who.anim.grip = Vector2(0, lead_w)
	else: who.anim.hand_l = at_; who.anim.hand_w = Vector2(k, 0); who.anim.grip = Vector2(lead_w, 0)
## a hand on its neck, long and calm. Her side of the neck, and only as far as her arm reaches
var fond_: Steed
var fond_t := 0.0
func stroke(s: Steed) -> void: fond_ = s; fond_t = 2.0
func _stroking(dt: float) -> void:
	if fond_t <= 0.0: return
	fond_t -= dt
	if speed > .4 or not is_instance_valid(fond_) or fond_ == led or fond_t <= 0.0: fond_t = 0.0; who.anim.hand_w = Vector2.ZERO; face_to = INF; skip_ = null; return
	var h := fond_.h; var k := fond_.size(); var l := fond_.global_transform.affine_inverse() * global_position; var sg := -1.0 if l.x < 0.0 else 1.0; var on := smoothstep(0.0, .5, fond_t) * smoothstep(2.0, 1.5, fond_t)
	var p: Vector3; var ahead := l.z < -.9 * k and absf(l.x) < .45 * k; var behind := l.z > .4 * k and absf(l.x) < .45 * k
	# a step closer for as long as it lasts: to its shoulder, if that is free
	if not ahead and not behind and absf(l.x) < 1.3 * k and absf(l.z) < 1.5 * k:
		var to := fond_.global_transform * Vector3(sg * lerpf(.28 + .41 * k, .34 + .25 * k, on), 0, clampf(l.z, -.42 * k, .1 * k)); var q := w.solids.push(Vector3(to.x, position.y, to.z), .24)
		if q.z < .01: skip_ = fond_; position.x = move_toward(position.x, to.x, dt * .9); position.z = move_toward(position.z, to.z, dt * .9)
	face_to = fond_.yaw + sg * PI * .5 - sg * .30 if not ahead and not behind else fond_.yaw + (PI if ahead else 0.0)
	var z := -.42 + .10 * sin(fond_t * 4.2); p = h.global_transform * (h.anim.by("head", Vector3(0, -.16, -.34)) if ahead else Vector3(0, h.back_y(.5) - .06, .62) if behind else Vector3(sg * .20, h.back_y(z) - .10, z)); var at_ := who.global_transform.affine_inverse() * p; var sh := who.anim.at("upperarm_r").origin; var v := at_ - sh
	who.anim.hand_r = sh + v.limit_length(.54); who.anim.hand_w = Vector2(0, on * clampf((.95 - v.length()) / .2, 0.0, 1.0))

func _carry() -> void:
	var h := who.anim.at("hand_r"); carried.global_position = who.global_transform * h.origin - Vector3(0, carried.get_meta("drop", .32), 0)
func take(what: String, node: Node3D) -> void:
	put_down(); hold = what; carried = node; if node: main.add_child(node); who.anim.carry_r = 1.0
## feed nobody ate goes back on the shelf
func put_down() -> void:
	if Life.FEED.has(hold): Game.S.stock[hold] = int(Game.S.stock.get(hold, 0)) + 1; Game.dirty = true
	if carried: carried.queue_free(); carried = null
	hold = ""; who.anim.carry_r = 0.0

func sit(s: Steed) -> void:
	if steed and steed != s: stand()
	if led == s: led = null
	skip_ = null; who.anim.climb = 1.0; steed = s; mode = "ride"; s.busy = ""; s.graze = 0.0; position = s.position; if who.get_parent() != s.h: s.h.mount(who)
	mounted.emit()
func get_on(s: Steed) -> void:
	if mode != "foot": return
	fond_t = 0.0; lead_w = 0.0; who.anim.grip = Vector2.ZERO; who.anim.hand_w = Vector2.ZERO; put_down(); led = null; steed = s; mode = "up"; t = 0.0; from = global_transform; s.busy = "held"; s.graze = 0.0; skip_ = s; who.anim.speed = 0.0; Sound.play("leather", s.position + Vector3.UP, -6.0)
	var l := s.global_transform.affine_inverse() * position; side_ = -1.0 if l.x < 0.0 else 1.0; from = Transform3D(Basis(Vector3.UP, s.yaw + PI * .5 * side_), s.position + s.global_basis.x * side_ * .62 * s.size() + s.fwd() * .1); from.origin.y = w.level(from.origin.x, from.origin.z)
## on her own feet at once, whatever she was doing. Everything that takes her off a horse without the climb comes through here:
## where it was copied instead, one copy forgot to take her out of the saddle, and a player walked off without a body
func stand() -> void:
	var s := steed; if s: position = beside(side_) if mode != "up" or t > STEP else position; yaw = s.yaw + side_ * PI * .5
	for o in Steed.all: if o.h.rider == who: o.h.mount(null)
	if who.get_parent() != self:
		if who.get_parent(): who.get_parent().remove_child(who)
		add_child(who)
	who.transform = Transform3D.IDENTITY; who.anim.climb = 1.0; who.anim.seated = 0.0; who.anim.reset(); who.anim.speed = 0.0; who.anim.pat = 0.0
	mode = "foot"; skip_ = null; steed = null; pat_t = 0.0; speed = 0.0; rotation.y = yaw
	if s and s.busy in ["", "held"]: s.busy = "wait"
## halfway up or down: be there. Before anything that moves her or her horse somewhere else
func settle() -> void:
	if fond_t > 0.0: fond_t = 0.0; who.anim.hand_w = Vector2.ZERO; face_to = INF; skip_ = null
	if mode == "up" and steed: sit(steed)
	elif mode == "down": stand()
## should all else fail, she is put right within a frame, and it is written down
var healed := 0                     # the robot tests want this to stay 0
func _whole() -> void:
	var on := mode == "ride" or mode == "down" or (mode == "up" and t > STEP + .1)
	if on and (steed == null or not is_instance_valid(steed) or who.get_parent() != steed.h or steed.h.rider != who): healed += 1; push_warning("rider put right: " + mode); if steed and is_instance_valid(steed): steed.h.mount(who)
	if on and steed == null or not on and mode != "up" and (who.get_parent() != self or steed != null): healed += 1; push_warning("walker put right: " + mode); var m := mode; stand(); mode = "still" if m == "still" else "foot"
const STEP := .30                  # walks up to the saddle
const CLIMB := 1.15
func beside(sd: float) -> Vector3: var o: Vector3 = steed.position + steed.global_basis.x.normalized() * sd * .66 * steed.size(); o.y = w.level(o.x, o.z); return o
func _up(dt: float) -> void:
	t += dt
	if t < STEP:
		var k := smoothstep(0.0, 1.0, t / STEP); var o := beside(side_); position = from.origin.lerp(o, k); yaw = lerp_angle(from.basis.get_euler().y, steed.yaw + side_ * PI * .5, k); rotation.y = yaw; who.anim.speed = from.origin.distance_to(o) / STEP; who.anim.update(dt); steed.drive(dt, Vector2.ZERO); return
	if who.get_parent() != steed.h: who.anim.climb_side = side_; who.anim.climb = 0.0; steed.h.mount(who); Sound.play("leather", steed.position + Vector3.UP, -4.0)
	var c := clampf((t - STEP) / CLIMB, 0.0, 1.0); who.anim.climb = c; position = beside(side_).lerp(steed.position, smoothstep(.15, .9, c)); yaw = steed.yaw; steed.drive(dt, Vector2.ZERO)
	if c >= 1.0: skip_ = null; who.anim.climb = 1.0; sit(steed); Sound.play("saddle", steed.position + Vector3.UP, -3.0)
func get_off() -> void:
	if mode != "ride" or steed.air or steed.speed > 2.5: return
	var s := steed; mode = "down"; t = 0.0; s.speed = 0.0; skip_ = s; s.busy = "held"; side_ = -1.0
	for q in [-1.0, 1.0]: var p := beside(q); if w.solids.vacant(p.x, p.z, .3) or w.solids.push(p, .3).z == 0.0: side_ = q; break
	who.anim.climb_side = side_; Sound.play("leather", s.position + Vector3.UP, -6.0)
func _down(dt: float) -> void:
	t += dt; var k := clampf(t / .95, 0, 1); who.anim.climb = minf(1.0 - k, .999); position = steed.position.lerp(beside(side_), smoothstep(.1, .85, k)); yaw = steed.yaw; steed.drive(minf(dt, .05), Vector2.ZERO)
	if k >= 1.0:
		stand(); who.anim.update(0.0); got_off.emit()
