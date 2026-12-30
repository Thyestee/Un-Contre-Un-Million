class_name MeshKit
extends RefCounted
## Builds low-poly meshes in code: rounded blobs, tapered tubes and boxes, with vertex colours.
## Every vertex can carry a bone index and joint position, read by the enemy shader.

var verts := PackedVector3Array()
var norms := PackedVector3Array()
var cols := PackedColorArray()
var bones := PackedFloat32Array()
var uv2s := PackedVector2Array()
var idx := PackedInt32Array()

var bone := 0
var pivot := Vector3.ZERO
var xf := Transform3D.IDENTITY
var glow := false
var alpha := 1.0
var tag := Vector2.ZERO


func joint(b: int, p: Vector3) -> MeshKit:
	bone = b
	pivot = p
	return self


func _v(p: Vector3, n: Vector3, c: Color) -> int:
	verts.append(xf * p)
	norms.append((xf.basis.inverse().transposed() * n).normalized())
	var l := c.srgb_to_linear()
	l.a = 0.0 if glow else alpha
	cols.append(l)
	bones.append_array([pivot.x, pivot.y, pivot.z, float(bone)])
	uv2s.append(tag)
	return verts.size() - 1


## Adds a triangle, flipping it if needed so its front faces along its normals.
func _tri(a: int, b: int, c: int) -> void:
	var g := (verts[b] - verts[a]).cross(verts[c] - verts[a])
	if g.length_squared() < 1e-12:
		return
	if g.dot(norms[a] + norms[b] + norms[c]) > 0.0:
		idx.append_array([a, c, b])
	else:
		idx.append_array([a, b, c])


func ball(c: Vector3, r: Vector3, color: Color, segs := 10, rings := 6) -> MeshKit:
	var base := verts.size()
	for y in rings + 1:
		var t := PI * y / rings
		for x in segs + 1:
			var a := TAU * x / segs
			var n := Vector3(sin(t) * cos(a), cos(t), sin(t) * sin(a))
			_v(c + n * r, n / r, color)
	for y in rings:
		for x in segs:
			var i := base + y * (segs + 1) + x
			_tri(i, i + 1, i + segs + 1)
			_tri(i + 1, i + segs + 2, i + segs + 1)
	return self


## Tapered cylinder from a to b, with flat caps. A zero radius makes a cone.
func tube(a: Vector3, b: Vector3, ra: float, rb: float, color: Color, segs := 7, caps := true) -> MeshKit:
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


func box(c: Vector3, size: Vector3, color: Color, rot := Basis.IDENTITY) -> MeshKit:
	var h := size * 0.5
	for axis in 3:
		for s in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = s
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = 1.0
			var w := Vector3.ZERO
			w[(axis + 2) % 3] = 1.0
			var base := verts.size()
			for k in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				_v(c + rot * ((n + u * k[0] + w * k[1]) * h), rot * n, color)
			_tri(base, base + 1, base + 2)
			_tri(base, base + 2, base + 3)
	return self


## Flat polygon with a front and a back, extruded by `depth` along Z of `t`. Used for blades and shields.
func plate(points: PackedVector2Array, depth: float, color: Color, t := Transform3D.IDENTITY, edge := Color(0, 0, 0, 0)) -> MeshKit:
	var rim := color if edge.a == 0.0 else edge
	var tris := Geometry2D.triangulate_polygon(points)
	for s in [-1.0, 1.0]:
		var base := verts.size()
		for p in points:
			_v(t * Vector3(p.x, p.y, depth * 0.5 * s), t.basis * Vector3(0, 0, s), color)
		for i in range(0, tris.size(), 3):
			_tri(base + tris[i], base + tris[i + 1], base + tris[i + 2])
	var clockwise := Geometry2D.is_polygon_clockwise(points)
	for i in points.size():
		var p := points[i]
		var q := points[(i + 1) % points.size()]
		var d := (q - p).normalized()
		var n := t.basis * (Vector3(-d.y, d.x, 0) if clockwise else Vector3(d.y, -d.x, 0))
		var base := verts.size()
		for v in [Vector3(p.x, p.y, -depth * 0.5), Vector3(q.x, q.y, -depth * 0.5), Vector3(q.x, q.y, depth * 0.5), Vector3(p.x, p.y, depth * 0.5)]:
			_v(t * v, n, rim)
		_tri(base, base + 1, base + 2)
		_tri(base, base + 2, base + 3)
	return self


## Unit disc on the ground (y = 0).
func disc(segs := 20, color := Color.BLACK) -> MeshKit:
	var m := _v(Vector3.ZERO, Vector3.UP, color)
	for x in segs + 1:
		_v(Vector3(cos(TAU * x / segs), 0, sin(TAU * x / segs)), Vector3.UP, color)
	for x in segs:
		_tri(m, m + 1 + x, m + 2 + x)
	return self


func commit(with_bones := false, with_tags := false) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var flags := 0
	if with_bones:
		arrays[Mesh.ARRAY_CUSTOM0] = bones
		flags = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	if with_tags:
		arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	return mesh
