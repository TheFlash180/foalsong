class_name Solids
extends RefCounted
## What cannot be walked or ridden through: round things and turned boxes on the flat, each with a foot and a top. Kept in squares of eight metres.
const C := 8.0
var cells := {}
var all := {}
var next := 1

func ring(x: float, z: float, r: float, y0 := -99.0, y1 := 999.0) -> int: return _put([x, z, r, -1.0, 1.0, 0.0, y0, y1], r)
## hx, hz: half its width and depth. turn as a node's rotation.y
func box(x: float, z: float, hx: float, hz: float, turn := 0.0, y0 := -99.0, y1 := 999.0) -> int: return _put([x, z, hx, hz, cos(turn), sin(turn), y0, y1], sqrt(hx * hx + hz * hz))
func wall(a: Vector2, b: Vector2, thick := .12, y0 := -99.0, y1 := 999.0) -> int: var m := (a + b) * .5; var d := b - a; return box(m.x, m.y, d.length() * .5, thick, -d.angle(), y0, y1)
func _put(q: Array, r: float) -> int:
	var id := next; next += 1; var ks := []; q.append(id); var s := PackedFloat32Array(q)
	for i in range(int(floor((q[0] - r) / C)), int(floor((q[0] + r) / C)) + 1): for j in range(int(floor((q[1] - r) / C)), int(floor((q[1] + r) / C)) + 1):
		var k := Vector2i(i, j); ks.append(k); if cells.has(k): cells[k].append(s)
		else: cells[k] = [s]
	all[id] = [ks, s]; return id
func remove(id: int) -> void:
	if not all.has(id): return
	for k in all[id][0]: cells[k].erase(all[id][1])
	all.erase(id)
## pushes a round thing of this size out of everything it touches. The z of the answer is how hard it ran into something, w what (its id)
func push(p: Vector3, r: float, tall := 1.6) -> Vector4:
	var x := p.x; var z := p.z; var hit := 0.0; var what := 0.0
	for turn in 2:
		var i0 := int(floor((x - r) / C)); var i1 := int(floor((x + r) / C)); var j0 := int(floor((z - r) / C)); var j1 := int(floor((z + r) / C))
		for i in range(i0, i1 + 1): for j in range(j0, j1 + 1):
			var l = cells.get(Vector2i(i, j)); if l == null: continue
			for s: PackedFloat32Array in l:
				if p.y > s[7] - .12 or p.y + tall < s[6]: continue
				var dx := x - s[0]; var dz := z - s[1]
				if s[3] < 0.0:
					var m := r + s[2]; var d2 := dx * dx + dz * dz; if d2 >= m * m: continue
					var d := sqrt(maxf(d2, 1e-6)); var o := m - d; x += dx / d * o; z += dz / d * o; if o > hit: hit = o; what = s[8]
				else:
					var u := dx * s[4] - dz * s[5]; var v := dx * s[5] + dz * s[4]; var cu := clampf(u, -s[2], s[2]); var cv := clampf(v, -s[3], s[3]); var eu := u - cu; var ev := v - cv; var d2 := eu * eu + ev * ev
					if d2 >= r * r: continue
					var o := 0.0; var nu := 0.0; var nv := 0.0
					if d2 > 1e-8: var d := sqrt(d2); o = r - d; nu = eu / d; nv = ev / d
					elif s[2] - absf(u) < s[3] - absf(v): nu = signf(u) if u != 0.0 else 1.0; o = s[2] - absf(u) + r
					else: nv = signf(v) if v != 0.0 else 1.0; o = s[3] - absf(v) + r
					x += (nu * s[4] + nv * s[5]) * o; z += (-nu * s[5] + nv * s[4]) * o; if o > hit: hit = o; what = s[8]
	return Vector4(x, z, hit, what)
## how far along a line of sight nothing solid stands, 0 to 1
func clear(a: Vector3, b: Vector3, r := .2, step := .35) -> float:
	var n := int(ceil(a.distance_to(b) / step))
	for i in range(1, n + 1): var k := float(i) / n; var p := a.lerp(b, k); if push(p - Vector3(0, .1, 0), r, .2).z > 0.0: return float(i - 1) / n
	return 1.0
func vacant(x: float, z: float, r: float) -> bool: return push(Vector3(x, 0, z), r, 90.0).z == 0.0
