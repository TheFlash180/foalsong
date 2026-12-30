class_name Bench
extends Node
## The speed test: the same four views for everybody, in all four qualities. Written beside speed.txt; it never leaves the
## computer by itself.
const FILE := "user://speed_test.txt"
const LOOK := 4.5               # seconds for each view
const SETTLE := .8              # the card tells what it did a few pictures later
const VIEWS := ["yard", "meadow", "show", "race"]
var main: Node
var done := 0.0                # 0 to 1
var out := ""                  # the report
var short := []                # for the screen: [quality, pictures a second, slowest 1 in 100]
var stop := false
var hurry := 1.0                # the tests do not need to wait
func _init(m: Node) -> void: main = m; name = "Bench"; process_mode = Node.PROCESS_MODE_ALWAYS

func _view(v: String, k: float) -> void:
	var c: Camera3D = main.cam.cam; var w: World = Game.world; c.fov = 64.0; var a: Vector3; var b: Vector3
	match v:
		"yard": a = Vector3(20 - k * 24.0, 2.4, 30 - k * 10.0); b = Vector3(-28, 3, -20)
		"meadow": a = Vector3(-60 - k * 40.0, 2.2, 90 + k * 20.0); b = Vector3(-200, 6, 160)
		"show": a = Vector3(372 + k * 20.0, 2.6, -150); b = Vector3(425, 2, -205)
		_: a = Vector3(-420 + k * 50.0, 2.6, 330); b = Vector3(-300, 3, 380)
	a.y += w.height(a.x, a.z); b.y += w.height(b.x, b.z); c.look_at_from_position(a, b)

func run() -> bool:
	var g: Gfx = main.gfx; var mine := g.level; var was_scale := g.auto_scale; var was_wait := g.wait; g.wait = 1e9; g.auto_scale = 1.0; var hour := Game.world.hour; Game.world.set_time(10.0, 0.0)
	var held: Callable = main.cam.held; var rows := ""; var at := 0.0; var all := 4.0 * VIEWS.size()
	for q in 4:
		g.level = q; g.apply(); _free(); await _calm(); var qs := PackedFloat32Array(); var line := ""
		for v in VIEWS:
			var r := await _measure(LOOK, v); at += 1.0; done = at / all
			if stop: break
			qs.append_array(r.ms); line += "   %6d %6.1f %6.1f" % [roundi(1000.0 / r.avg), r.low, r.gpu]
		if stop: break
		var s := stats(qs); short.append([Gfx.NAMES[q], roundi(1000.0 / s.avg), s.low]); rows += "%-7s %3d%%%s\n" % [Gfx.NAMES[q], roundi(get_viewport().scaling_3d_scale * 100.0), line]
	g.level = mine; g.auto_scale = was_scale; g.wait = maxf(was_wait, 5.0); g.apply(); main.cam.held = held; Game.world.set_time(hour); done = 1.0
	if stop: return false
	var z := get_window().size
	out = "Foalsong %s, speed test\n%s (%s), %s, %d threads, %s\nWindow %d x %d, V-Sync off for the test\n\n" % [ProjectSettings.get_setting("application/config/version"), RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_driver_name(), OS.get_processor_name(), OS.get_processor_count(), OS.get_name(), z.x, z.y]
	out += "For each view: pictures a second, slowest 1 in 100 (ms), graphics card (ms)\n%-12s   %-20s   %-20s   %-20s   %-20s\n" % ["", "The yard", "The meadow", "The show", "The racecourse"] + rows
	if not Game.testing: var f := FileAccess.open(FILE, FileAccess.WRITE); if f: f.store_string(out); f.close()
	return true

## after a change of quality the first pictures are slow, whatever the card: they don't count
func _calm() -> void:
	main.cam.held = func(_c: Camera3D, _d: float) -> void: _view("yard", 0.0)
	var t0 := Time.get_ticks_msec(); var n := 0
	while not stop and (n < 8 or Time.get_ticks_msec() - t0 < 1500 * hurry): n += 1; await get_tree().process_frame
## changing the quality puts the limits back: not during the test
func _free() -> void: DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
static func stats(ms: PackedFloat32Array) -> Dictionary:
	if ms.is_empty(): return {"avg": 1.0, "low": 1.0}
	var s := ms.duplicate(); s.sort(); var t := 0.0; for x in ms: t += x
	return {"avg": maxf(t / ms.size(), .001), "low": s[mini(ms.size() - 1, int(ms.size() * .99))]}
func _measure(secs: float, v: String) -> Dictionary:
	var ms := PackedFloat32Array(); var gpu := 0.0; var n := 0; var t0 := Time.get_ticks_usec(); var was := t0; var rid := get_viewport().get_viewport_rid(); secs *= hurry; var k := [0.0]
	main.cam.held = func(_c: Camera3D, _d: float) -> void: _view(v, k[0])
	while not stop:
		await get_tree().process_frame; var now := Time.get_ticks_usec(); var t := (now - t0) / 1e6; k[0] = clampf(t / secs, 0, 1)
		if t > SETTLE * hurry: ms.append((now - was) / 1000.0); gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid); n += 1
		was = now
		if t >= secs and n > 2: break
	var s := stats(ms); return {"ms": ms, "avg": s.avg, "low": s.low, "gpu": gpu / maxi(n, 1)}
