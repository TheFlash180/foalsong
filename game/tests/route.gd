extends Node
## what the endurance ride meets on its way: water too deep, fences
func _ready() -> void:
	var w = Game.world; var R := []
	for l in [0, 2]:
		R = [Vector2(300, -120), Vector2(240, -60), Vector2(200, 20), Vector2(180, 110), Vector2(120, 200), Vector2(20, 205), Vector2(-90, 208)]
		R.append_array([Vector2(-60, 130), Vector2(-150, 90), Vector2(-160, 0), Vector2(-150, -70)] if l else [Vector2(-90, 130), Vector2(-150, 60), Vector2(-150, -40)]); R.append_array([Vector2(-60, -120), Vector2(40, -110), Vector2(120, -170), Vector2(220, -210), Vector2(290, -170)])
		for q in range(1, R.size()):
			var wet := 0.0; var hit := []; var a: Vector2 = R[q - 1]
			for k in range(0, int(a.distance_to(R[q]))): var p := a.move_toward(R[q], k); wet = maxf(wet, w.depth(p.x, p.y)); var c := Vector3(p.x, w.level(p.x, p.y), p.y); if w.solids.push(c, .4, 1.7).z > 0.0: hit.append(Vector2i(p))
			print(l, " ", a, " -> ", R[q], "  wet %.2f " % wet, hit)
	var s := ""
	for z in range(-260, 261, 20):
		s += "%5d " % z
		for x in range(-260, 340, 20): var p := Vector3(x, w.level(x, z), z); s += "~" if w.depth(x, z) > 1.0 else "-" if w.depth(x, z) > .1 else "#" if w.solids.push(p, 6.0, 1.7).z > 0.0 else "."
		s += "\n"
	print(s); get_tree().quit()
