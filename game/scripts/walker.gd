class_name Walker
extends Node3D
## A person who goes somewhere on their own feet: the girl, Gran, the people at the shows.
var w: World
var who: Person
var yaw := 0.0
var speed := 0.0
var goal := Vector3.INF
var goal_run := 0.0
var face_to := INF
var clock := 0.0
var arrive := Callable()
static var all: Array[Walker] = []
func _init(world: World, look: Dictionary) -> void: w = world; who = Person.new(); add_child(who); who.setup(look); physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
func _enter_tree() -> void: all.append(self)
func _exit_tree() -> void: all.erase(self)
func put(p: Vector3, y: float) -> void: position = p; position.y = w.level(p.x, p.z); yaw = y; rotation.y = y; speed = 0.0; goal = Vector3.INF
func fwd() -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))
func drive(dt: float, dir: Vector2, run := 0.0) -> void:
	dt = minf(dt, .05); var m := minf(dir.length(), 1.0); var want := 0.0
	if m > .12: want = lerpf(1.0, 3.1, (m - .12) / .88); if run > .1: want = lerpf(3.4, 6.0, run)
	if m > .12:
		var d := wrapf(atan2(-dir.x, -dir.y) - yaw, -PI, PI); yaw = wrapf(yaw + clampf(d * 11.0, -9.0, 9.0) * dt, -PI, PI)
		if absf(d) > 1.4: want *= .3
	elif face_to != INF: yaw = wrapf(yaw + clampf(wrapf(face_to - yaw, -PI, PI) * 6.0, -5, 5) * dt, -PI, PI)
	var deep := w.depth(position.x, position.z) if w.level(position.x, position.z) < w.water_y else 0.0; if deep > .3: want = minf(want, 1.6)
	speed = move_toward(speed, want, dt * (9.0 if want > speed else 14.0)); var x := position + fwd() * speed * dt
	for i in 2:
		var r := w.solids.push(Vector3(x.x, position.y, x.z), .28, 1.6); x.x = r.x; x.z = r.y
	for s in Steed.all:
		if not s.visible or s == skip_: continue
		var f := s.fwd() * .55 * s.size(); for q in [f, Vector3.ZERO, -f]: var c: Vector3 = s.position + q; var d := Vector2(x.x - c.x, x.z - c.z); var rr := .28 + .40 * s.size(); if d.length() < rr and d.length() > .001 and absf(s.position.y - position.y) < 2.0: var o := d.normalized() * rr; x.x = c.x + o.x; x.z = c.z + o.y
	if w.depth(x.x, x.z) > 1.1 and w.level(x.x, x.z) < 3.0 and w.depth(x.x, x.z) > w.depth(position.x, position.z): x = position; speed = 0.0
	x.x = clampf(x.x, -745, 745); x.z = clampf(x.z, -745, 745); position.x = x.x; position.z = x.z; position.y = lerpf(position.y, w.level(x.x, x.z), 1.0 - exp(-dt * 20.0)); pose(dt)
var skip_: Steed
func pose(dt: float) -> void:
	rotation.y = yaw; var cam := get_viewport().get_camera_3d() if is_inside_tree() else null; var d2 := cam.global_position.distance_to(global_position) if cam else 0.0; visible = d2 < 160.0; if not visible: return
	var a := who.anim; a.fine = d2 < 26.0; a.speed = speed; a.update(dt)
	if a.stepped and d2 < 25.0: var on := w.ground(position.x, position.z); Sound.play("step_stone" if w.places.inside(position) else "step_dirt" if on.r + on.g > .5 else "step_grass", position, -20.0 + speed * 1.6, 1.0, 3.0); if speed > 3.0 and on.r + on.g > .4: Fx.burst("puff", position, Vector3.UP, .35, Color(.62, .48, .34))
## walks by itself to a place
func tick(dt: float) -> void:
	clock += dt
	if goal == Vector3.INF: drive(dt, Vector2.ZERO); return
	var d := Vector2(goal.x - position.x, goal.z - position.z)
	if d.length() < .35:
		goal = Vector3.INF; drive(dt, Vector2.ZERO)
		if arrive.is_valid(): var f := arrive; arrive = Callable(); f.call()
	else: drive(dt, d.normalized() * (.5 if goal_run <= 0.0 else 1.0), goal_run)
