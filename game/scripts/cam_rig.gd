class_name CamRig
extends Node3D
## The camera: looks where you ask, swings in behind a moving horse by itself, and never goes through a wall.
var p: Player
var ctl: Controls
var cam: Camera3D
var yaw := 0.0
var pitch := -.16
var dist := 4.0
var shake := 0.0
var idle := 9.0
var sens := 1.0
var pad_sens := 1.0
var invert := false
var invert_x := false
var rush := 1.0
var auto := 1.0
var target := Vector3.ZERO
var held: Callable              # a scene may take the camera
var clock := 0.0
var fov := 62.0
var shake_scale := .7
var near_ := 1.0                # how close a wall lets it be, 1 = as far as it likes
var zoom := 1.0
var tight := 0.0                # a contest keeps it behind the horse
var lead := Vector3.ZERO        # looks a little ahead: the next fence
func _init(player: Player, controls: Controls) -> void: p = player; ctl = controls; player.cam = self; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
func _ready() -> void: cam = Camera3D.new(); cam.far = 5000; cam.near = .06; cam.fov = fov; add_child(cam); cam.current = true; process_priority = 10; snap()
func snap() -> void: yaw = p.heading(); pitch = -.16 - .10 * tight; dist = _far(); target = _aim(); slip = Vector2.ZERO; aim_was = Vector2(target.x, target.z); near_ = 1.0; over = 0.0; lead = Vector3.ZERO; swing = 0.0
func _far() -> float: return ((3.7 + p.steed.size() * .9 + clampf(p.steed.speed / 14.0, 0, 1) * 1.3) if p.steed else 3.0) * zoom
func _aim() -> Vector3: return p.at() + Vector3(0, (1.62 * p.steed.size() + .25 + .22 * tight) if p.steed else 1.32, 0)
func _process(dt: float) -> void:
	clock += dt; if p.w == null or p.w.water == null: return
	if held.is_valid(): held.call(cam, dt); return
	var m := ctl.take_mouse() if p.main.can_look() else Vector2.ZERO; if not p.main.can_look(): ctl.take_mouse()
	var l := ctl.look() if p.main.can_look() else Vector2.ZERO; var d := Vector2(-m.x, -m.y) * .0024 * sens; l = l * (.35 + .65 * l.length()); d += Vector2(-l.x * 2.9, -l.y * 1.9) * pad_sens * dt
	if invert: d.y = -d.y
	if invert_x: d.x = -d.x
	if d.length() > .0004: idle = 0.0
	else: idle += dt
	yaw = wrapf(yaw + d.x, -PI, PI); pitch = clampf(pitch + d.y, -1.15, .5)
	if ctl.hit("recentre") and p.main.can_look(): idle = 9.0; back_t = .5
	back_t -= dt; var v := p.pace(); var wait := lerpf(1.3, .35, tight) if ctl.pad else lerpf(2.2, .7, tight)
	if (idle > wait and absf(v) > .6 and auto > 0.0) or back_t > 0.0:
		var goal := p.heading(); if lead != Vector3.ZERO and p.steed: var q := lead - p.at(); if q.length() > 3.0: goal = lerp_angle(goal, atan2(-q.x, -q.z), .42 * tight)
		var k := (clampf(absf(v) / 6.0, .15, 1.0) * (1.15 if p.steed else .55) * auto * (1.0 + tight * 1.0)) if back_t <= 0.0 else 9.0
		# the stick says where to go in the picture, so the picture must not turn away under it: to the side it comes round slowly, and towards her not at all
		var s := ctl.move() if p.main.can_move() else Vector2.ZERO; var turn := wrapf(goal - yaw, -PI, PI)
		if back_t > 0.0: yaw = lerp_angle(yaw, goal, 1.0 - exp(-dt * k)); swing = 0.0
		else:
			var off := absf(atan2(s.x, -s.y)) if s.length() > .2 else 0.0; var most := lerpf(6.0, lerpf(.32, .95, tight), smoothstep(.15, .7, off)) * smoothstep(2.3, 1.7, off) * auto
			swing = lerpf(swing, clampf(turn * k * smoothstep(0.0, 1.0, idle - wait + .2), -most, most), 1.0 - exp(-dt * 7.0)); yaw = wrapf(yaw + swing * dt, -PI, PI)
		pitch = lerpf(pitch, -.15 - .10 * tight, 1.0 - exp(-dt * .8 * auto))
	else: swing = 0.0
	dist = lerpf(dist, _far(), 1.0 - exp(-dt * 2.5)); var aim := _aim(); if target.distance_to(aim) > 12.0: target = aim; slip = Vector2.ZERO
	# it goes exactly with the horse: a camera that trails behind shakes whenever one picture takes longer than the next. Only a sudden change of place is made up for gently
	var here := Vector2(aim.x, aim.z); var hop := here - aim_was; aim_was = here
	if hop.length() > absf(v) * dt * 1.5 + .12: slip -= hop
	slip *= exp(-dt * 7.0); target.x = here.x + slip.x; target.z = here.y + slip.y; target.y = lerpf(target.y, aim.y, 1.0 - exp(-dt * (5.0 if p.steed and not p.steed.air else 7.0)))
	var w := p.w; var inn: bool = w.places.inside(target)
	# with a wall right behind her there is no room back there: it rises and looks down over her instead
	var flat := target + Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch).z * dist; var least := .36 if p.steed == null else .45; var room: float = w.solids.clear(target, flat, .16, .12); over = lerpf(over, smoothstep(least + .12, least - .08, room), 1.0 - exp(-dt * 9.0))
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lerpf(pitch, -1.28, over)); var out := b.z * dist; var at := target + out
	var free := clampf(w.solids.clear(target, at, .14, .12), lerpf(least, .25, over), 1.0)
	near_ = lerpf(near_, free, 1.0 - exp(-dt * ((22.0 if inn else 9.0) if free < near_ else 2.0))); at = target + out * near_; at.y = maxf(at.y, w.level(at.x, at.z) + .35)
	if w.depth(at.x, at.z) > 0.0: at.y = maxf(at.y, w.water_y + .35)
	if w.places.inside(at): at.y = minf(at.y, w.level(at.x, at.z) + 3.1)
	shake = maxf(0.0, shake - dt * 1.6); var sh := shake * shake * shake_scale * .35; var j := Vector3(sin(clock * 47.0), sin(clock * 53.0 + 1.0), 0) * sh
	cam.position = at + b * j * .5; cam.basis = Basis.looking_at((target - cam.position).normalized(), Vector3.UP) * Basis.from_euler(j * .12)
	var fast := clampf((absf(v) - 7.0) / 8.0, 0, 1) if p.steed else 0.0; cam.fov = lerpf(cam.fov, fov + fast * 13.0 * rush, 1.0 - exp(-dt * 2.5))
var back_t := 0.0
var swing := 0.0                # how fast it is coming round
var over := 0.0
var slip := Vector2.ZERO
var aim_was := Vector2.ZERO
