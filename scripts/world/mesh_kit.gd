class_name MeshKit
extends RefCounted
## Builds meshes in code: blobs, tapered tubes, bevelled boxes, lathed and lofted shapes, with
## vertex colours. COLOR.a says what a vertex is made of: 0 glows, METAL shines, 1 is matte;
## in between, WOOD, LEATHER and MASONRY get a texture painted by the shaders.
## CUSTOM0 holds two bones, the weight of the second one and the ambient occlusion.

const FLAME := 0.15 # weapons
const ICE := 0.4 # weapons
const METAL := 0.7
const LEATHER := 0.87
const MASONRY := 0.93 # scenery
const WOOD := 0.93 # weapons

var verts := PackedVector3Array()
var norms := PackedVector3Array()
var cols := PackedColorArray()
var skin := PackedByteArray()
var idx := PackedInt32Array()

var bone := 0
var xf := Transform3D.IDENTITY
var glow := false
var metal := false
var matter := 1.0


func on(b: int) -> MeshKit:
	bone = b
	return self


func _v(p: Vector3, n: Vector3, c: Color) -> int:
	verts.append(xf * p)
	norms.append((xf.basis.inverse().transposed() * n).normalized())
	var l := c.srgb_to_linear()
	l.a = 0.0 if glow else METAL if metal else matter
	cols.append(l)
	skin.append_array([bone * 8, bone * 8, 0, 255])
	return verts.size() - 1


## Adds a triangle, flipping it if needed so its front faces along its normals.
func _tri(a: int, b: int, c: int) -> void:
	var g := (verts[b] - verts[a]).cross(verts[c] - verts[a])
	if g.length_squared() < 1e-14:
		return
	if g.dot(norms[a] + norms[b] + norms[c]) > 0.0:
		idx.append_array([a, c, b])
	else:
		idx.append_array([a, b, c])


func ball(c: Vector3, r: Vector3, color: Color, segs := 16, rings := 10) -> MeshKit:
	var base := verts.size()
	for y in rings + 1:
		var t := PI * y / rings
		for x in segs + 1:
			var a := TAU * x / segs
			var n := Vector3(sin(t) * cos(a), cos(t), sin(t) * sin(a))
			_v(c + n * r, n / r, color)
	_grid(base, segs, rings)
	return self


func _grid(base: int, segs: int, rings: int) -> void:
	for y in rings:
		for x in segs:
			var i := base + y * (segs + 1) + x
			_tri(i, i + 1, i + segs + 1)
			_tri(i + 1, i + segs + 2, i + segs + 1)


## The part of a ball within `angle` radians of the direction `d`: eyelids, irises, domes.
func cap(c: Vector3, r: float, d: Vector3, angle: float, color: Color, segs := 14, rings := 4) -> MeshKit:
	var up := d.normalized()
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.8 else Vector3.FORWARD).normalized()
	var fwd := up.cross(side)
	var base := verts.size()
	for y in rings + 1:
		var t := angle * y / rings
		for x in segs + 1:
			var a := TAU * x / segs
			var n := up * cos(t) + (side * cos(a) + fwd * sin(a)) * sin(t)
			_v(c + n * r, n, color)
	_grid(base, segs, rings)
	return self


## Tapered cylinder from a to b, with flat caps. A zero radius makes a cone.
func tube(a: Vector3, b: Vector3, ra: float, rb: float, color: Color, segs := 12, caps := true) -> MeshKit:
	var up := (b - a).normalized()
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.8 else Vector3.FORWARD).normalized()
	var fwd := up.cross(side)
	var slope := (ra - rb) / maxf(a.distance_to(b), 0.001)
	var base := verts.size()
	for x in segs + 1:
		var ang := TAU * x / segs
		var n := side * cos(ang) + fwd * sin(ang)
		_v(a + n * ra, n + up * slope, color)
		_v(b + n * rb, n + up * slope, color)
	for x in segs:
		var i := base + x * 2
		_tri(i, i + 1, i + 2)
		_tri(i + 1, i + 3, i + 2)
	if caps:
		for e in 2:
			var r := ra if e == 0 else rb
			if r < 0.005:
				continue
			var p := a if e == 0 else b
			var n := -up if e == 0 else up
			var m := _v(p, n, color)
			for x in segs + 1:
				var ang := TAU * x / segs
				_v(p + (side * cos(ang) + fwd * sin(ang)) * r, n, color)
			for x in segs:
				_tri(m, m + 1 + x, m + 2 + x)
	return self


## A smooth pipe through `points`, with one radius per point.
func pipe(points: Array, radii: Array, color: Color, segs := 10) -> MeshKit:
	var base := verts.size()
	var side := Vector3.ZERO
	for i in points.size():
		var d: Vector3 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		side = d.cross(Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.FORWARD).normalized() if i == 0 else (side - d * side.dot(d)).normalized()
		var fwd := d.cross(side)
		for x in segs + 1:
			var a := TAU * x / segs
			var n := side * cos(a) + fwd * sin(a)
			_v(points[i] + n * maxf(radii[i], 0.0005), n, color)
	_grid(base, segs, points.size() - 1)
	return self


## Surface of revolution around `axis`: `profile` lists radius, height along the axis.
func lathe(at: Vector3, axis: Vector3, profile: PackedVector2Array, color: Color, segs := 20) -> MeshKit:
	var up := axis.normalized()
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.8 else Vector3.FORWARD).normalized()
	var fwd := up.cross(side)
	for i in profile.size() - 1:
		var p := profile[i]
		var q := profile[i + 1]
		var slope := Vector2(q.y - p.y, p.x - q.x).normalized()
		# Smooth across gentle bends, crisp across sharp ones.
		var np := slope
		var nq := slope
		if i > 0:
			var o := profile[i - 1]
			var before := Vector2(p.y - o.y, o.x - p.x).normalized()
			if before.dot(slope) > 0.6:
				np = (before + slope).normalized()
		if i + 2 < profile.size():
			var o := profile[i + 2]
			var next := Vector2(o.y - q.y, q.x - o.x).normalized()
			if next.dot(slope) > 0.6:
				nq = (next + slope).normalized()
		var base := verts.size()
		for e in 2:
			var c := p if e == 0 else q
			var n2 := np if e == 0 else nq
			for x in segs + 1:
				var a := TAU * x / segs
				var n := side * cos(a) + fwd * sin(a)
				_v(at + up * c.y + n * c.x, n * n2.x + up * n2.y, color)
		_grid(base, segs, 1)
	return self


## Box with bevelled edges: the bevels blend the normals of the faces, which reads as rounded.
func box(c: Vector3, size: Vector3, color: Color, rot := Basis.IDENTITY, bevel := -1.0) -> MeshKit:
	var h := size * 0.5
	var b := bevel if bevel >= 0.0 else minf(minf(h.x, h.y), h.z) * 0.22
	b = minf(b, 0.12)
	var at := {}
	for sx in 2:
		for sy in 2:
			for sz in 2:
				var s := Vector3(sx * 2 - 1, sy * 2 - 1, sz * 2 - 1)
				for axis in 3:
					var p := s * (h - Vector3.ONE * b)
					p[axis] = s[axis] * h[axis]
					var n := Vector3.ZERO
					n[axis] = s[axis]
					at[Vector4i(sx, sy, sz, axis)] = _v(c + rot * p, rot * n, color)
	for axis in 3:
		var u := (axis + 1) % 3
		var w := (axis + 2) % 3
		for s in 2:
			var q := []
			for k in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var key := Vector4i(0, 0, 0, axis)
				key[axis] = s
				key[u] = k[0]
				key[w] = k[1]
				q.append(at[key])
			_quad(q)
		if b > 0.0: # the four edges parallel to this axis
			for su in 2:
				for sw in 2:
					var q := []
					for k in [[0, u], [1, u], [1, w], [0, w]]:
						var key := Vector4i(0, 0, 0, k[1])
						key[axis] = k[0]
						key[u] = su
						key[w] = sw
						q.append(at[key])
					_quad(q)
	if b > 0.0:
		for i in 8:
			_tri(at[Vector4i(i & 1, i >> 1 & 1, i >> 2, 0)], at[Vector4i(i & 1, i >> 1 & 1, i >> 2, 1)], at[Vector4i(i & 1, i >> 1 & 1, i >> 2, 2)])
	return self


func _quad(q: Array) -> void:
	_tri(q[0], q[1], q[2])
	_tri(q[0], q[2], q[3])


## Flat polygon extruded by `depth` along Z of `t`, with bevelled edges in the colour `edge`.
func plate(points: PackedVector2Array, depth: float, color: Color, t := Transform3D.IDENTITY, edge := Color(0, 0, 0, 0), bevel := 0.0) -> MeshKit:
	var rim := color if edge.a == 0.0 else edge
	var inner := points
	if bevel > 0.0:
		var shrunk := Geometry2D.offset_polygon(points, -bevel, Geometry2D.JOIN_MITER)
		if shrunk.size() == 1 and shrunk[0].size() == points.size():
			inner = PackedVector2Array()
			for p in points: # same order as the outline
				var best := shrunk[0][0]
				for q in shrunk[0]:
					if q.distance_squared_to(p) < best.distance_squared_to(p):
						best = q
				inner.append(best)
	var tris := Geometry2D.triangulate_polygon(inner)
	var hd := depth * 0.5
	var od := 0.0 if bevel > 0.0 else hd # a bevelled plate comes to an edge
	for s in [-1.0, 1.0]:
		var base := verts.size()
		for p in inner:
			_v(t * Vector3(p.x, p.y, hd * s), t.basis * Vector3(0, 0, s), color)
		for i in range(0, tris.size(), 3):
			_tri(base + tris[i], base + tris[i + 1], base + tris[i + 2])
	var clockwise := Geometry2D.is_polygon_clockwise(points)
	for i in points.size():
		var j := (i + 1) % points.size()
		var d := (points[j] - points[i]).normalized()
		var n := Vector3(-d.y, d.x, 0) if clockwise else Vector3(d.y, -d.x, 0)
		if bevel > 0.0:
			for s in [-1.0, 1.0]:
				var m: Vector3 = t.basis * (n * hd + Vector3(0, 0, s * bevel)).normalized()
				var q := []
				for v in [Vector3(inner[i].x, inner[i].y, hd * s), Vector3(inner[j].x, inner[j].y, hd * s), Vector3(points[j].x, points[j].y, od), Vector3(points[i].x, points[i].y, od)]:
					q.append(_v(t * v, m, rim))
				_quad(q)
		else:
			var q := []
			for v in [Vector3(points[i].x, points[i].y, -hd), Vector3(points[j].x, points[j].y, -hd), Vector3(points[j].x, points[j].y, hd), Vector3(points[i].x, points[i].y, hd)]:
				q.append(_v(t * v, t.basis * n, rim))
			_quad(q)
	return self


## Straight double-edged blade along +Y of `t`: a diamond section with a fuller, ending in a point.
func blade(t: Transform3D, length: float, width: float, thick: float, color: Color, edge: Color, tip := 0.18, groove := Color(0, 0, 0, 0)) -> MeshKit:
	var rows := [[0.0, 1.0], [0.5, 0.94], [1.0 - tip, 0.86], [1.0 - tip * 0.4, 0.52], [1.0, 0.0]]
	for side in [-1.0, 1.0]:
		for face in [-1.0, 1.0]:
			for part in 2: # flat of the blade, then its sharp edge
				var base := verts.size()
				var n: Vector3 = Vector3(0, 0, face) if part == 0 else Vector3(side * thick * 1.2, 0, face * width * 0.35).normalized()
				for r in rows:
					var w: float = width * r[1]
					var x0 := 0.0 if part == 0 else w * 0.62
					var x1 := w * 0.62 if part == 0 else w
					for x in [x0, x1]:
						_v(t * Vector3(x * side, r[0] * length, face * thick * (1.0 if x <= w * 0.62 + 1e-5 and x < w else 0.0) * (0.0 if r[1] == 0.0 else 1.0)), t.basis * n, color if part == 0 else edge)
				for i in rows.size() - 1:
					_quad([base + i * 2, base + i * 2 + 1, base + i * 2 + 3, base + i * 2 + 2])
	if groove.a > 0.0:
		box(t * Vector3(0, length * 0.4, 0), Vector3(width * 0.34, length * 0.66, thick * 2.3), groove, t.basis, 0.002)
	return self


## Unit disc on the ground (y = 0).
func disc(segs := 20, color := Color.BLACK) -> MeshKit:
	var m := _v(Vector3.ZERO, Vector3.UP, color)
	for x in segs + 1:
		_v(Vector3(cos(TAU * x / segs), 0, sin(TAU * x / segs)), Vector3.UP, color)
	for x in segs:
		_tri(m, m + 1 + x, m + 2 + x)
	return self


func commit(skinned := false) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var flags := 0
	if skinned:
		arrays[Mesh.ARRAY_CUSTOM0] = skin
		flags = Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	return mesh


## Keeps about `tris` triangles, starting from vertex `from_v` and index `from_i` when given.
func simplify(tris: int, from_v := 0, from_i := 0) -> void:
	@warning_ignore("integer_division")
	if (idx.size() - from_i) / 3 <= tris:
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts.slice(from_v)
	var part := PackedInt32Array()
	for i in range(from_i, idx.size()):
		part.append(idx[i] - from_v)
	arrays[Mesh.ARRAY_INDEX] = part
	var st := SurfaceTool.new()
	st.create_from_arrays(arrays)
	var lod := st.generate_lod(1e9, tris * 3)
	var map := {}
	var kit := MeshKit.new()
	for i in lod:
		if not map.has(i):
			map[i] = kit.verts.size() + from_v
			var v := i + from_v
			kit.verts.append(verts[v])
			kit.norms.append(norms[v])
			kit.cols.append(cols[v])
			kit.skin.append_array(skin.slice(v * 4, v * 4 + 4))
	verts.resize(from_v)
	norms.resize(from_v)
	cols.resize(from_v)
	skin.resize(from_v * 4)
	idx.resize(from_i)
	verts.append_array(kit.verts)
	norms.append_array(kit.norms)
	cols.append_array(kit.cols)
	skin.append_array(kit.skin)
	for i in lod:
		idx.append(map[i])
