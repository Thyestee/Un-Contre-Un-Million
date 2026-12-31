extends RefCounted
## Thins a finished model by collapsing its cheapest edges (quadric errors). Unlike
## SurfaceTool.generate_lod(), it never lets a whole limb vanish: a closed shape keeps at
## least four faces. Only shapes too small to be seen from afar are dropped.

const CREASE := 0.15 # sharper than this, the normals split

var pos: Array[Vector3] = []
var src: PackedInt32Array # vertex of the kit whose colour and bones are kept
var quad: Array[PackedFloat64Array] = []
var faces: Array[PackedInt32Array] = [] # around each point
var tri: PackedInt32Array
var alive := 0
var care: PackedFloat32Array # small shapes (eyes, teeth, bones) count more than their size


static func run(kit: MeshKit, target: int, height: float) -> void:
	new()._run(kit, target, height)


func _run(kit: MeshKit, target: int, height: float) -> void:
	_weld(kit, height)
	for round_ in 80:
		if alive <= target:
			break
		var edges := []
		for p in pos.size():
			for q in _around(p):
				if q > p:
					edges.append(_cost(kit, p, q))
		edges.sort_custom(func(a, b): return a[0] < b[0])
		var touched := {}
		var before := alive
		var share := maxi(edges.size() / 6, 20)
		for e in edges.slice(0, maxi(share, 200) if round_ < 60 else edges.size()):
			if alive <= target:
				break
			if touched.has(e[1]) or touched.has(e[2]):
				continue
			var ring := _around(e[1])
			ring.merge(_around(e[2]))
			if _collapse(e[1], e[2], e[3], e[4]):
				for r in ring:
					touched[r] = true
		if alive == before and round_ >= 60:
			break
	_write(kit)


func _weld(kit: MeshKit, height: float) -> void:
	var where := {}
	var to := PackedInt32Array()
	for i in kit.verts.size():
		var key := (kit.verts[i] / height * 6000.0).round()
		if not where.has(key):
			where[key] = pos.size()
			pos.append(kit.verts[i])
			src.append(i)
		to.append(where[key])
	# Shapes, to drop the ones nobody can see from afar
	var root := PackedInt32Array(range(pos.size()))
	var find := func(x: int) -> int:
		while root[x] != x:
			root[x] = root[root[x]]
			x = root[x]
		return x
	for i in range(0, kit.idx.size(), 3):
		for k in [1, 2]:
			root[find.call(to[kit.idx[i + k]])] = find.call(to[kit.idx[i]])
	var box := {}
	for p in pos.size():
		var r: int = find.call(p)
		box[r] = box[r].expand(pos[p]) if box.has(r) else AABB(pos[p], Vector3.ZERO)
	for p in pos.size():
		care.append(clampf(height * 0.16 / maxf(box[find.call(p)].size.length(), 0.001), 1.0, 5.0) ** 2)
		faces.append(PackedInt32Array())
		var q := PackedFloat64Array()
		q.resize(10)
		quad.append(q)
	for i in range(0, kit.idx.size(), 3):
		var t := [to[kit.idx[i]], to[kit.idx[i + 1]], to[kit.idx[i + 2]]]
		if t[0] == t[1] or t[1] == t[2] or t[0] == t[2]:
			continue
		if box[find.call(t[0])].size.length() < height * 0.018 and kit.cols[kit.idx[i]].a > 0.35:
			continue
		var n := (pos[t[2]] - pos[t[0]]).cross(pos[t[1]] - pos[t[0]])
		var id := tri.size() / 3
		for v: int in t:
			tri.append(v)
			faces[v].append(id)
			_plane(v, n.normalized(), pos[t[0]], n.length())
		alive += 1
	# Open rims hold their shape
	for f in tri.size() / 3:
		for k in 3:
			var a := tri[f * 3 + k]
			var b := tri[f * 3 + (k + 1) % 3]
			var shared := 0
			for g in faces[a]:
				if g in faces[b]:
					shared += 1
			if shared == 1:
				var n := (pos[tri[f * 3 + 2]] - pos[tri[f * 3]]).cross(pos[tri[f * 3 + 1]] - pos[tri[f * 3]])
				var side := (pos[b] - pos[a]).cross(n).normalized()
				for v in [a, b]:
					_plane(v, side, pos[a], (pos[b] - pos[a]).length_squared() * 3.0)


func _plane(v: int, n: Vector3, at: Vector3, w: float) -> void:
	var d := -n.dot(at)
	var q := quad[v]
	var e := [n.x, n.y, n.z, d]
	var k := 0
	for i in 4:
		for j in range(i, 4):
			q[k] += e[i] * e[j] * w
			k += 1
	quad[v] = q


func _around(p: int) -> Dictionary:
	var out := {}
	for f in faces[p]:
		for k in 3:
			out[tri[f * 3 + k]] = true
	out.erase(p)
	return out


func _error(q: PackedFloat64Array, p: Vector3) -> float:
	return q[0] * p.x * p.x + q[4] * p.y * p.y + q[7] * p.z * p.z + q[9] \
		+ 2.0 * (q[1] * p.x * p.y + q[2] * p.x * p.z + q[3] * p.x + q[5] * p.y * p.z + q[6] * p.y + q[8] * p.z)


func _cost(kit: MeshKit, a: int, b: int) -> Array:
	var q := quad[a].duplicate()
	for i in 10:
		q[i] += quad[b][i]
	var at := pos[a]
	var best := INF
	var spots := [pos[a], pos[b], (pos[a] + pos[b]) * 0.5]
	var m := Basis(Vector3(q[0], q[1], q[2]), Vector3(q[1], q[4], q[5]), Vector3(q[2], q[5], q[7]))
	var size := absf(q[0] + q[4] + q[7])
	if absf(m.determinant()) > size * size * size * 1e-4:
		var o := m.inverse() * -Vector3(q[3], q[6], q[8])
		if o.distance_to(spots[2]) < pos[a].distance_to(pos[b]) * 1.5:
			spots.append(o)
	for o: Vector3 in spots:
		var e := _error(q, o)
		if e < best:
			best = e
			at = o
	var len2 := pos[a].distance_squared_to(pos[b])
	var ca := kit.cols[src[a]]
	var cb := kit.cols[src[b]]
	var tint := Vector3(ca.r - cb.r, ca.g - cb.g, ca.b - cb.b).length_squared()
	best = absf(best) + len2 * len2 * (0.02 + tint * 0.6)
	best *= maxf(care[a], care[b])
	return [best, a, b, at, src[a] if at.distance_to(pos[a]) <= at.distance_to(pos[b]) else src[b]]


func _collapse(a: int, b: int, at: Vector3, from: int) -> bool:
	var seen := {}
	var gone := []
	for v in [a, b]:
		for f in faces[v]:
			var t := [tri[f * 3], tri[f * 3 + 1], tri[f * 3 + 2]]
			if a in t and b in t:
				if v == a:
					gone.append(f)
				continue
			var i := t.find(v)
			var x: int = t[(i + 1) % 3]
			var y: int = t[(i + 2) % 3]
			var key := Vector2i(mini(x, y), maxi(x, y))
			if seen.has(key): # would fold the shape flat
				return false
			seen[key] = true
			var was := (pos[x] - pos[v]).cross(pos[y] - pos[v])
			var now := (pos[x] - at).cross(pos[y] - at)
			if now.length_squared() < 1e-16 or was.normalized().dot(now.normalized()) < 0.25:
				return false
	if gone.size() > 2:
		return false
	for f in gone:
		for k in 3:
			var v := tri[f * 3 + k]
			var list := faces[v]
			list.remove_at(list.find(f))
			faces[v] = list
		tri[f * 3] = -1
		alive -= 1
	for f in faces[b]:
		for k in 3:
			if tri[f * 3 + k] == b:
				tri[f * 3 + k] = a
	faces[a] = faces[a] + faces[b]
	faces[b] = PackedInt32Array()
	pos[a] = at
	src[a] = from
	for i in 10:
		quad[a][i] += quad[b][i]
	return true


func _write(kit: MeshKit) -> void:
	var out := MeshKit.new()
	var normals := {}
	var smooth := {}
	for f in tri.size() / 3:
		if tri[f * 3] >= 0:
			normals[f] = (pos[tri[f * 3 + 2]] - pos[tri[f * 3]]).cross(pos[tri[f * 3 + 1]] - pos[tri[f * 3]])
	# Around a point, faces that join smoothly share one vertex: every one more costs frame time.
	var group := {}
	for v in pos.size():
		for f in faces[v]:
			if group.has([v, f]):
				continue
			var n := Vector3.ZERO
			var line := [f]
			group[[v, f]] = f
			while not line.is_empty():
				var g: int = line.pop_back()
				n += normals[g]
				for h in faces[v]:
					if not group.has([v, h]) and normals[g].normalized().dot(normals[h].normalized()) > CREASE:
						group[[v, h]] = f
						line.append(h)
			smooth[[v, f]] = n.normalized()
	var made := {}
	for f in normals:
		for k in 3:
			var v := tri[f * 3 + k]
			var key := [v, group[[v, f]]]
			var n: Vector3 = smooth[key]
			if not made.has(key):
				made[key] = out.verts.size()
				out.verts.append(pos[v])
				out.norms.append(n)
				out.cols.append(kit.cols[src[v]])
				# One bone per point: mixing two costs a fifth of the frame, and nobody sees it from afar.
				var s := kit.skin.slice(src[v] * 4, src[v] * 4 + 4)
				out.skin.append_array([s[1], s[1], 0.0, s[3]] if s[2] > 0.5 else [s[0], s[0], 0.0, s[3]])
			out.idx.append(made[key])
	kit.verts = out.verts
	kit.norms = out.norms
	kit.cols = out.cols
	kit.skin = out.skin
	kit.idx = out.idx
