class_name Hen
extends Node3D
## Pecks, struts, and runs when a horse comes by.
var w: World
var t := 0.0
var goal := Vector3.ZERO
var yaw := 0.0
var head: Node3D
var legs := []
var k := 0.0
static var _m := {}
func _init(world: World, i: int) -> void:
	w = world; var c: Color = [Color(.72, .36, .18), Color(.93, .90, .84), Color(.22, .18, .17), Color(.80, .52, .26)][i % 4]; var b := _ball(Vector3(.105, .10, .15), c); b.position = Vector3(0, .24, 0); add_child(b); var tl := _ball(Vector3(.035, .10, .06), c.darkened(.25)); tl.position = Vector3(0, .33, .14); tl.rotation.x = .5; add_child(tl)
	for s in [-1.0, 1.0]: var wi := _ball(Vector3(.025, .065, .10), c.darkened(.12)); wi.position = Vector3(s * .095, .25, .01); add_child(wi); var l := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = .008; cy.bottom_radius = .008; cy.height = .15; cy.radial_segments = 5; l.mesh = cy; l.material_override = _mat(Color(.90, .62, .20)); var n := Node3D.new(); n.position = Vector3(s * .04, .16, 0); l.position.y = -.075; n.add_child(l); add_child(n); legs.append(n)
	head = Node3D.new(); head.position = Vector3(0, .30, -.10); add_child(head); var ne := _ball(Vector3(.045, .09, .05), c); ne.position = Vector3(0, .05, -.02); head.add_child(ne); var h := _ball(Vector3(.042, .045, .05), c); h.position = Vector3(0, .13, -.04); head.add_child(h); var co := _ball(Vector3(.010, .028, .04), Color(.84, .12, .12)); co.position = Vector3(0, .18, -.04); head.add_child(co); var be := _ball(Vector3(.012, .012, .03), Color(.93, .66, .22)); be.position = Vector3(0, .125, -.095); head.add_child(be); var wa := _ball(Vector3(.012, .022, .012), Color(.84, .12, .12)); wa.position = Vector3(0, .095, -.08); head.add_child(wa)
	for s in [-1.0, 1.0]: var e := _ball(Vector3(.007, .007, .007), Color(.05, .03, .02)); e.position = Vector3(s * .036, .14, -.06); head.add_child(e)
	for q in find_children("*", "GeometryInstance3D", true, false): q.visibility_range_end = 45.0
	if i == 0: scale = Vector3.ONE * 1.2
func _mat(c: Color) -> StandardMaterial3D:
	if not _m.has(c): var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = .85; _m[c] = m
	return _m[c]
func _ball(r: Vector3, c: Color) -> MeshInstance3D: var q := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 1.0; s.height = 2.0; s.radial_segments = 12; s.rings = 7; q.mesh = s; q.scale = r; q.material_override = _mat(c); return q
func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d(); if cam == null or cam.global_position.distance_squared_to(global_position) > 2500.0: return
	t -= dt; var sp := .35; var pl: Player = Game.main.pl; var o := pl.at(); var d := Vector2(position.x - o.x, position.z - o.z)
	if d.length() < (3.2 if pl.steed else 1.5):
		var v := d.normalized() * 4.0; goal = position + Vector3(v.x, 0, v.y); t = 1.0; sp = 2.4
		if randf() < dt * 1.5: Sound.play("cluck", position, -6.0, 1.2)
	elif t < 0.0: t = randf_range(2, 7); goal = Vector3(-13 + randf_range(-8, 9), 0, -31 + randf_range(-6, 8)) if randf() < .5 else position; if randf() < .3: Sound.play("cluck", position, -12.0)
	var g := Vector2(goal.x - position.x, goal.z - position.z)
	if g.length() > .15: yaw = lerp_angle(yaw, atan2(-g.x, -g.y), 1.0 - exp(-dt * 6.0)); var m := g.normalized() * sp * dt; position.x += m.x; position.z += m.y; var r := w.solids.push(position, .12, .4); position.x = r.x; position.z = r.y; k += dt * (9.0 + sp * 6.0); for i in 2: legs[i].rotation.x = sin(k + i * PI) * .6
	else: k += dt * 2.0; for l in legs: l.rotation.x = 0.0
	head.rotation.x = lerpf(head.rotation.x, 0.0 if g.length() > .15 else (-1.7 if fmod(k, 3.0) < 1.4 and sin(k * 9.0) > -.4 else .1), 1.0 - exp(-dt * 14.0)); head.position.z = -.10 + (sin(k) * .02 if g.length() > .15 else 0.0); rotation.y = yaw; position.y = w.height(position.x, position.z)
