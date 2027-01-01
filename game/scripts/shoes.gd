class_name Shoes
extends Node3D
## Twenty-four golden horseshoes, hidden about the valley. Nobody knows who hung them there.
const AT := [[-58, 4], [-96, -46], [-31, -44], [70, 14], [128, 92], [-16, 150], [-128, 118], [-186, 84], [-216, -112], [-300, -150], [-470, -170], [-596, 40], [-470, 226], [-250, 228], [-250, 486], [-70, -150], [-62, -330], [-130, -440], [60, -590], [196, -430], [110, -290], [236, -112], [468, -40], [262, 470]]
const ROUND := [6, 12, 18, 24]
var w: World
var main: Node
var l: Array[Node3D] = []
var ring_t := 0.0
func _init(m: Node) -> void: main = m; w = Game.world
static func shape() -> ArrayMesh:
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 40; var P := []
	for i in n + 1:
		var k := float(i) / n; var a := lerpf(-2.45, 2.45, k); var r := Vector2(.150 + .012 * cos(a), .178); var c := Vector3(sin(a) * r.x, cos(a) * r.y - absf(a) * .006, 0); var out := Vector3(sin(a) / r.x, cos(a) / r.y, 0).normalized(); var wd := .029 * lerpf(1.0, .72, pow(absf(k * 2.0 - 1.0), 3.0)); var q := []
		for e in [[-1, -.6], [-.72, -1], [-.30, -1], [-.16, -.35], [.16, -.35], [.30, -1], [.72, -1], [1, -.6], [1, .6], [.7, 1], [-.7, 1], [-1, .6]]: q.append(c + out * e[0] * wd + Vector3(0, 0, e[1] * .0115))
		P.append(q)
	s.set_smooth_group(0)
	for i in n: for j in 12: var a: Vector3 = P[i][j]; var b: Vector3 = P[i][(j + 1) % 12]; var c: Vector3 = P[i + 1][(j + 1) % 12]; var d: Vector3 = P[i + 1][j]; for v in [a, c, b, a, d, c]: s.add_vertex(v)
	for q in [[P[0], true], [P[n], false]]: for j in range(1, 11): for v in ([q[0][0], q[0][j], q[0][j + 1]] if q[1] else [q[0][0], q[0][j + 1], q[0][j]]): s.add_vertex(v)
	s.generate_normals(); return s.commit()
func build() -> void:
	var mesh := shape(); var m := StandardMaterial3D.new(); m.albedo_color = Color(1.0, .74, .28); m.metallic = .95; m.roughness = .24; m.emission_enabled = true; m.emission = Color(1.0, .60, .14); m.emission_energy_multiplier = .22; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in AT.size():
		if i in Game.S.shoes: continue
		var n := MeshInstance3D.new(); n.mesh = mesh; n.material_override = m; n.scale = Vector3.ONE * 1.45; n.position = place(w, i) + Vector3(0, 1.35, 0); n.set_meta("i", i); n.visibility_range_end = 90.0; add_child(n); l.append(n)
## beside what is there, never inside it, and dry
static func place(w_: World, i: int) -> Vector3:
	var p := Vector2(AT[i][0], AT[i][1])
	for k in 60: var a := k * 2.4; var q := p + Vector2(cos(a), sin(a)) * k * .45; if w_.solids.vacant(q.x, q.y, 1.0) and w_.depth(q.x, q.y) < .05: return w_.places.at(q.x, q.y)
	return w_.places.at(p.x, p.y)
func nearest(p: Vector3, far: float) -> Node3D:
	var b: Node3D = null
	for n in l: var d := Vector2(n.position.x - p.x, n.position.z - p.z).length(); if d < far: far = d; b = n
	return b
func _process(dt: float) -> void:
	if main.phase != "play": return
	var p: Vector3 = main.pl.at(); var n := nearest(p, 60.0); if n == null: return
	var y := w.places.g(n.position.x, n.position.z) + 1.35; n.rotation.y += dt * 1.3; n.position.y = y + .07 * sin(main.clock * 1.7); var d := Vector2(n.position.x - p.x, n.position.z - p.z).length(); ring_t -= dt
	if ring_t < 0.0: ring_t = lerpf(.9, 3.4, clampf(d / 40.0, 0, 1)); Fx.burst("shine", n.position, Vector3.UP, .22); if d < 22.0 and main.contest == null: Sound.play("shimmer", n.position, -16.0, 1.5, 5.0)
	if main.contest == null and d < (2.5 if main.pl.steed else 1.5) and not main.busy(): take(n)
func take(n: Node3D) -> void:
	l.erase(n); Game.S.shoes.append(int(n.get_meta("i"))); Game.earn(30); Game.dirty = true; var k: int = Game.S.shoes.size(); Fx.burst("shine", n.position, Vector3.UP, 1.6); Sound.step("chime", k % 8, -3.0); Sound.play("ring", Vector3.INF, -6.0); main.ctl.rumble(.3, .1, .2); n.queue_free(); main.life.dog.hunt = null if main.life.dog else null; var say := "%d of %d" % [k, AT.size()]
	match k:
		6: Game.S.stock.herbs += 5; Game.S.stock.mash += 5; say += ".  Gran trades six for herbs and warm mash, five of each"
		12: Game.earn(500); say += ".  Twelve of them: 500 coins from a collector in Thistlewick"
		18: Game.earn(1200); say += ".  Eighteen: 1200 coins, and the collector has run out of words"
		24: Game.S.own.append("gold"); say = "All of them! There is a golden bridle and saddle in the tack room now"; Sound.sting("win"); Fx.burst("confetti", main.pl.at() + Vector3(0, 3.5, 0))
	main.hud.note("A golden horseshoe", say)
