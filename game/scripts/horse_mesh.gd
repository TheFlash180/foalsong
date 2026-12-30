class_name HorseMesh
extends RefCounted
## Builds a horse's body from the breeds in assets/horse/horse.bin: any mixture of them, at any age. What is built is kept, so that twins cost nothing.

const DIR := "res://assets/horse/"
static var head := {}
static var types: Array = []
static var names: Array[String] = []
static var parents: PackedInt32Array
static var idx := {}
static var _v := {}
static var _n := {}
static var _uv: PackedVector2Array
static var _uv2: PackedVector2Array
static var _rest: PackedFloat32Array
static var _tan: PackedFloat32Array
static var _bi: PackedInt32Array
static var _bw: PackedFloat32Array
static var _ix: PackedInt32Array
static var _made := {}
static var lock := Mutex.new()

static func load_all() -> void:
	if head.size(): return
	var h: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "horse.json")); types = h.types
	for i in h.bones.size(): names.append(h.bones[i].n); parents.append(int(h.bones[i].p)); idx[h.bones[i].n] = i
	var f := FileAccess.open(DIR + "horse.bin", FileAccess.READ); var all := f.get_buffer(f.get_length())
	var fl := func(k: String) -> PackedFloat32Array: return all.slice(int(h.off[k][0]), int(h.off[k][0]) + int(h.off[k][1]) * 4).to_float32_array()
	var il := func(k: String) -> PackedInt32Array: return all.slice(int(h.off[k][0]), int(h.off[k][0]) + int(h.off[k][1]) * 4).to_int32_array()
	for t in types: _v[t] = fl.call("v_" + t); _n[t] = fl.call("n_" + t)
	_rest = fl.call("rest"); _tan = fl.call("tan"); _bw = fl.call("bw"); _bi = il.call("bi"); _ix = il.call("ix"); _uv = _v2(fl.call("uv")); _uv2 = _v2(fl.call("uv2")); head = h

static func _v2(a: PackedFloat32Array) -> PackedVector2Array:
	var o := PackedVector2Array(); o.resize(a.size() / 2)
	for i in o.size(): o[i] = Vector2(a[i * 2], a[i * 2 + 1])
	return o

## mix: {"warm": .6, "arab": .4}; the shares are made to add up to one
static func key(mix: Dictionary) -> String:
	var k := ""; for t in types: k += "%s%.2f " % [t.left(1), mix.get(t, 0.0)] if mix.get(t, 0.0) > .004 else ""
	return k

static func shares(mix: Dictionary) -> Dictionary:
	var s := 0.0; for t in mix: s += maxf(0.0, mix[t])
	var o := {}; for t in mix: if mix[t] > .004: o[t] = mix[t] / maxf(s, .001)
	return o if o.size() else {"warm": 1.0}

## -> {parts: {name: ArrayMesh}, joints: PackedVector3Array, back: [heights along the back], ...}
static func build(mix_: Dictionary) -> Dictionary:
	lock.lock(); load_all(); var mix := shares(mix_); var k := key(mix)
	if _made.has(k): var r: Dictionary = _made[k]; lock.unlock(); return r
	var n := int(head.verts); var V := PackedVector3Array(); var N := PackedVector3Array(); V.resize(n); N.resize(n)
	var ts := mix.keys(); var a: PackedFloat32Array = _v[ts[0]]; var an: PackedFloat32Array = _n[ts[0]]; var wa: float = mix[ts[0]]
	if ts.size() == 1:
		for i in n: V[i] = Vector3(a[i * 3], a[i * 3 + 1], a[i * 3 + 2]); N[i] = Vector3(an[i * 3], an[i * 3 + 1], an[i * 3 + 2])
	else:
		for i in n: V[i] = Vector3(a[i * 3], a[i * 3 + 1], a[i * 3 + 2]) * wa; N[i] = Vector3(an[i * 3], an[i * 3 + 1], an[i * 3 + 2]) * wa
		for q in range(1, ts.size()):
			var b: PackedFloat32Array = _v[ts[q]]; var bn: PackedFloat32Array = _n[ts[q]]; var wb: float = mix[ts[q]]
			for i in n: V[i] += Vector3(b[i * 3], b[i * 3 + 1], b[i * 3 + 2]) * wb; N[i] += Vector3(bn[i * 3], bn[i * 3 + 1], bn[i * 3 + 2]) * wb
		for i in n: N[i] = N[i].normalized()
	var J := PackedVector3Array(); J.resize(names.size())
	for t in ts: var jj: Array = head.joints[t]; for i in J.size(): J[i] += Vector3(jj[i][0], jj[i][1], jj[i][2]) * mix[t]
	var out := {"joints": J, "parts": {}, "mix": mix}
	for p in head.parts: out.parts[p] = _part(p, V, N, J)
	# the line of the back, for whoever sits on it
	var bk := PackedVector2Array(); var bn2: int = head.parts.body[3]; var z0 := J[idx.neck1].z; var z1 := J[idx.tail1].z
	for i in 24:
		var z := lerpf(z0, z1, i / 23.0); var y := 0.0
		for q in bn2: var p3 := V[q]; if absf(p3.z - z) < .035 and absf(p3.x) < .035: y = maxf(y, p3.y)
		bk.append(Vector2(z, y))
	out["back"] = bk; _made[k] = out; lock.unlock(); return out

static func _part(p: String, V: PackedVector3Array, N: PackedVector3Array, _J: PackedVector3Array) -> ArrayMesh:
	var q: Array = head.parts[p]; var i0 := int(q[0]); var ic := int(q[1]); var v0 := int(q[2]); var vc := int(q[3])
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = V.slice(v0, v0 + vc); A[Mesh.ARRAY_NORMAL] = N.slice(v0, v0 + vc); A[Mesh.ARRAY_TEX_UV] = _uv.slice(v0, v0 + vc); A[Mesh.ARRAY_TANGENT] = _tan.slice(v0 * 4, (v0 + vc) * 4)
	A[Mesh.ARRAY_BONES] = _bi.slice(v0 * 4, (v0 + vc) * 4); A[Mesh.ARRAY_WEIGHTS] = _bw.slice(v0 * 4, (v0 + vc) * 4)
	var ix := _ix.slice(i0, i0 + ic); for i in ic: ix[i] -= v0
	A[Mesh.ARRAY_INDEX] = ix; var flags := 0
	A[Mesh.ARRAY_CUSTOM0] = _rest.slice(v0 * 3, (v0 + vc) * 3); flags |= Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	if p != "body":
		var c := PackedFloat32Array(); c.resize(vc * 2); for i in vc: c[i * 2] = _uv2[v0 + i].x; c[i * 2 + 1] = _uv2[v0 + i].y
		A[Mesh.ARRAY_CUSTOM1] = c; flags |= Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
	if p == "body":
		var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, null, p, flags); im.generate_lods(60.0, 25.0, []); return im.get_mesh()
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, flags); return m
