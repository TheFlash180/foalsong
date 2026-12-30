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
	match mode:
		"foot": drive(dt, dir, ctl.strength("go") if free else 0.0)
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

func _carry() -> void:
	var h := who.anim.at("hand_r"); carried.global_position = who.global_transform * h.origin - Vector3(0, carried.get_meta("drop", .32), 0)
func take(what: String, node: Node3D) -> void:
	put_down(); hold = what; carried = node; if node: main.add_child(node); who.anim.carry_r = 1.0
func put_down() -> void:
	if carried: carried.queue_free(); carried = null
	hold = ""; who.anim.carry_r = 0.0

func sit(s: Steed) -> void:
	steed = s; mode = "ride"; s.busy = ""; s.graze = 0.0; position = s.position; if who.get_parent() != s.h: s.h.mount(who)
	mounted.emit()
func get_on(s: Steed) -> void:
	if mode != "foot": return
	put_down(); led = null; steed = s; mode = "up"; t = 0.0; from = global_transform; s.busy = "held"; s.graze = 0.0; skip_ = s; who.anim.speed = 0.0; who.anim.play("hop", 1.0); Sound.play("leather", s.position + Vector3.UP, -6.0)
	var l := s.global_transform.affine_inverse() * position; side_ = -1.0 if l.x < 0.0 else 1.0; from = Transform3D(Basis(Vector3.UP, s.yaw + PI * .5 * side_), s.position + s.global_basis.x * side_ * .62 * s.size() + s.fwd() * .1); from.origin.y = w.level(from.origin.x, from.origin.z)
func _up(dt: float) -> void:
	t += dt; var k := clampf(t / .75, 0, 1); var seat := steed.h.global_transform * steed.h.tack.seat(); var q0 := from.origin; var q1 := seat - Vector3(0, .82, 0); var e := smoothstep(.18, 1.0, k)
	position = q0.lerp(q1, e) + Vector3(0, sin(e * PI) * .34, 0); yaw = lerp_angle(from.basis.get_euler().y, steed.yaw, smoothstep(.4, 1.0, k)); rotation.y = yaw; who.anim.speed = 0.0; who.anim.update(dt); steed.drive(dt, Vector2.ZERO)
	if k >= 1.0: skip_ = null; sit(steed); Sound.play("saddle", steed.position + Vector3.UP, -3.0)
func get_off() -> void:
	if mode != "ride" or steed.air or steed.speed > 2.5: return
	var s := steed; var seat := s.h.global_transform * s.h.tack.seat(); s.h.mount(null); who.get_parent().remove_child(who); add_child(who); who.transform = Transform3D.IDENTITY; who.scale = Vector3.ONE * 1.0; who.anim.seated = 0.0; who.anim.reset(); mode = "down"; t = 0.0; position = seat - Vector3(0, .82, 0); yaw = s.yaw; rotation.y = yaw; s.speed = 0.0; skip_ = s
	var side := -1.0
	for q in [-1.0, 1.0]: var p: Vector3 = s.position + s.global_basis.x * q * .85 * s.size(); if w.solids.vacant(p.x, p.z, .3) or w.solids.push(p, .3).z == 0.0: side = q; break
	var o: Vector3 = s.position + s.global_basis.x * side * .85 * s.size(); o.y = w.level(o.x, o.z); from = Transform3D(Basis.IDENTITY, o); s.busy = "held"
func _down(dt: float) -> void:
	t += dt; var k := clampf(t / .5, 0, 1); var a := steed.h.global_transform * steed.h.tack.seat() - Vector3(0, .82, 0); position = a.lerp(from.origin, smoothstep(0, 1, k)) + Vector3(0, sin(k * PI) * .12, 0); who.anim.speed = 0.0; who.anim.update(dt)
	if k >= 1.0: var s := steed; mode = "foot"; skip_ = null; steed = null; s.busy = "wait"; position = from.origin; got_off.emit()
