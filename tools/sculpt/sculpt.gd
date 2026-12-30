extends RefCounted
## Clay modelling for the bake: shapes melt into one another (smooth unions of distance fields),
## then the surface is extracted (surface nets), coloured, skinned and thinned out.
## Slow, so it only runs in tools/sculpt/bake.gd; the game loads the results from models/.

enum { CONE, BALL, BOX, CYL, RING }
enum { ADD, CARVE, PAINT }

class Clay:
	var kind := 0
	var op := 0
	var inv := Transform3D.IDENTITY
	var scale := 1.0
	var plain := true # no transform
	var a := Vector3.ZERO
	var b := Vector3.ZERO
	var len2 := 1.0
	var ra := 0.0
	var rb := 0.0
	var k := 0.0
	var color := Color.WHITE
	var tinted := true
	var bone := 0
	var mat := 1.0
	var reach := 0.0 # bounding sphere
	var centre := Vector3.ZERO

	func dist(q: Vector3) -> float:
		var p := q if plain else inv * q
		var d := 0.0
		match kind:
			CONE:
				var pa := p - a
				var h := clampf(pa.dot(b) / len2, 0.0, 1.0)
				d = (pa - b * h).length() - lerpf(ra, rb, h)
			BALL:
				var e := (p - a) / b
				var k0 := e.length()
				if k0 < 1e-4:
					d = -minf(b.x, minf(b.y, b.z))
				else:
					d = k0 * (k0 - 1.0) / (e / b).length()
			BOX:
				var e := (p - a).abs() - b
				d = e.max(Vector3.ZERO).length() + minf(maxf(e.x, maxf(e.y, e.z)), 0.0) - ra
			CYL: # ra radius, rb half height, b.x rounding, b.y taper towards the top
				var e := p - a
				var x := Vector2(e.x, e.z).length() - (ra - b.x) + b.y * (e.y + rb)
				var y := absf(e.y) - (rb - b.x)
				d = Vector2(maxf(x, 0.0), maxf(y, 0.0)).length() + minf(maxf(x, y), 0.0) - b.x
			RING:
				var e := p - a
				d = Vector2(Vector2(e.x, e.z).length() - ra, e.y).length() - rb
		return d * scale

var kit: MeshKit
var xf := Transform3D.IDENTITY
var mat := 1.0
var blend := 0.03 # how softly shapes melt
var soft := 0.035 # how softly bones share the skin

var _part: Array[Clay] = []
var _cell := 0.02
var _tris := 2000
var _all: Array = [] # every part so far, for the ambient occlusion


func _init(k: MeshKit) -> void:
	kit = k


## Starts a new lump of clay, meshed with cells of this size and thinned to this many triangles.
func part(cell: float, tris: int) -> void:
	flush()
	_cell = cell
	_tris = tris


func _add(kind: int, color: Color, bone: int, k: float) -> Clay:
	var c := Clay.new()
	c.kind = kind
	c.color = color.srgb_to_linear()
	c.bone = bone
	c.k = blend if k < 0.0 else k
	c.mat = mat
	c.plain = xf.is_equal_approx(Transform3D.IDENTITY)
	if not c.plain:
		c.inv = xf.affine_inverse()
		var s := xf.basis.get_scale().abs()
		c.scale = minf(s.x, minf(s.y, s.z))
	_part.append(c)
	return c


func _bound(c: Clay, centre: Vector3, r: float) -> Clay:
	var s := xf.basis.get_scale().abs()
	c.centre = xf * centre
	c.reach = r * maxf(s.x, maxf(s.y, s.z))
	return c


func cone(a: Vector3, b: Vector3, ra: float, rb: float, color: Color, bone := 0, k := -1.0) -> Clay:
	var c := _add(CONE, color, bone, k)
	c.a = a
	c.b = b - a
	c.len2 = maxf(c.b.length_squared(), 1e-8)
	c.ra = ra
	c.rb = rb
	return _bound(c, (a + b) * 0.5, a.distance_to(b) * 0.5 + maxf(ra, rb))


## A chain of cones through points, `r` holding one radius per point.
func limb(points: Array, r: Array, color: Color, bone := 0, k := -1.0) -> void:
	for i in points.size() - 1:
		cone(points[i], points[i + 1], r[i], r[i + 1], color, bone, k)


func ball(a: Vector3, r: Vector3, color: Color, bone := 0, k := -1.0) -> Clay:
	var c := _add(BALL, color, bone, k)
	c.a = a
	c.b = r
	return _bound(c, a, maxf(r.x, maxf(r.y, r.z)))


func box(a: Vector3, half: Vector3, round_: float, color: Color, bone := 0, k := -1.0) -> Clay:
	var c := _add(BOX, color, bone, k)
	c.a = a
	c.b = half - Vector3.ONE * round_
	c.ra = round_
	return _bound(c, a, half.length())


func cyl(a: Vector3, r: float, half: float, round_: float, color: Color, bone := 0, k := -1.0, taper := 0.0) -> Clay:
	var c := _add(CYL, color, bone, k)
	c.a = a
	c.ra = r
	c.rb = half
	c.b = Vector3(round_, taper, 0)
	return _bound(c, a, Vector2(r - minf(taper, 0.0) * half * 2.0, half).length())


func ring(a: Vector3, r: float, thick: float, color: Color, bone := 0, k := -1.0) -> Clay:
	var c := _add(RING, color, bone, k)
	c.a = a
	c.ra = r
	c.rb = thick
	return _bound(c, a, r + thick)


## Turns a shape into a hole. Without a colour the hole keeps the colour of the clay.
static func carve(c: Clay, tinted := true) -> void:
	c.op = CARVE
	c.tinted = tinted


## Turns a shape into a stain.
static func paint(c: Clay) -> void:
	c.op = PAINT


static func _field(p: Vector3, list: Array[Clay]) -> float:
	var d := 1e3
	for c in list:
		if c.op == ADD:
			var e := c.dist(p)
			var h := c.k - absf(d - e)
			d = minf(d, e)
			if h > 0.0:
				d -= h * h / (c.k * 4.0)
		elif c.op == CARVE:
			var e := -c.dist(p)
			var h := c.k - absf(d - e)
			d = maxf(d, e)
			if h > 0.0:
				d += h * h / (c.k * 4.0)
	return d


static func _grad(p: Vector3, list: Array[Clay], e: float) -> Vector3:
	var a := _field(p + Vector3(e, -e, -e), list)
	var b := _field(p + Vector3(-e, -e, e), list)
	var c := _field(p + Vector3(-e, e, -e), list)
	var d := _field(p + Vector3(e, e, e), list)
	return Vector3(a - b - c + d, -a - b + c + d, -a + b - c + d) / (4.0 * e)


func flush() -> void:
	if _part.is_empty():
		return
	var list := _part
	_part = []
	_all.append(list)
	var lo := Vector3.ONE * 1e3
	var hi := -lo
	for c in list:
		if c.op == ADD:
			lo = lo.min(c.centre - Vector3.ONE * (c.reach + _cell * 2.0))
			hi = hi.max(c.centre + Vector3.ONE * (c.reach + _cell * 2.0))
	const B := 5 # cells per block
	var n := Vector3i(((hi - lo) / (_cell * B)).ceil()) + Vector3i.ONE
	var sx := n.x * B + 1
	var sy := n.y * B + 1
	var sz := n.z * B + 1
	var f := PackedFloat32Array()
	f.resize(sx * sy * sz)
	f.fill(1.0)
	var busy: Array[Vector3i] = []
	var near := _cell * B * 0.87 * 1.4
	for bz in n.z:
		for by in n.y:
			for bx in n.x:
				var centre := lo + (Vector3(bx, by, bz) + Vector3.ONE * 0.5) * _cell * B
				var d := _field(centre, list)
				if absf(d) < near:
					busy.append(Vector3i(bx, by, bz))
				elif d < 0.0:
					for z in B + 1:
						for y in B + 1:
							for x in B + 1:
								f[(bx * B + x) + sx * ((by * B + y) + sy * (bz * B + z))] = -1.0
	# Only the clay close to a block matters inside it.
	for b in busy:
		var centre := lo + (Vector3(b) + Vector3.ONE * 0.5) * _cell * B
		var local: Array[Clay] = []
		for c in list:
			if centre.distance_to(c.centre) < c.reach + near * 2.0 + c.k * 2.0:
				local.append(c)
		for z in B + 1:
			for y in B + 1:
				for x in B + 1:
					var g := b * B + Vector3i(x, y, z)
					f[g.x + sx * (g.y + sy * g.z)] = _field(lo + Vector3(g) * _cell, local)

	var from_v := kit.verts.size()
	var from_i := kit.idx.size()
	var at := {}
	var corners := [0, 1, sx, sx + 1, sx * sy, sx * sy + 1, sx * sy + sx, sx * sy + sx + 1]
	var spots := PackedVector3Array()
	for b in busy:
		for z in B:
			for y in B:
				for x in B:
					var g := b * B + Vector3i(x, y, z)
					var i := g.x + sx * (g.y + sy * g.z)
					var inside := 0
					for c in 8:
						if f[i + corners[c]] < 0.0:
							inside += 1
					if inside == 0 or inside == 8:
						continue
					var sum := Vector3.ZERO
					var count := 0
					for c in 8:
						for axis in 3:
							if c >> axis & 1:
								continue
							var o: int = c | 1 << axis
							var fa := f[i + corners[c]]
							var fb := f[i + corners[o]]
							if (fa < 0.0) == (fb < 0.0):
								continue
							var p := Vector3(c & 1, c >> 1 & 1, c >> 2)
							p[axis] += fa / (fa - fb)
							sum += p
							count += 1
					at[i] = spots.size()
					spots.append(lo + (Vector3(g) + sum / count) * _cell)
	for i in spots.size():
		_vertex(spots[i], list)
	var steps := [1, sx, sx * sy]
	for i in at:
		for axis in 3:
			var s: int = steps[axis]
			if (f[i] < 0.0) == (f[i + s] < 0.0):
				continue
			var u: int = steps[(axis + 1) % 3]
			var w: int = steps[(axis + 2) % 3]
			if at.has(i - u) and at.has(i - w) and at.has(i - u - w):
				kit._quad([from_v + at[i], from_v + at[i - u], from_v + at[i - u - w], from_v + at[i - w]])
	kit.simplify(_tris, from_v, from_i)
	_occlude(from_v)


func _vertex(p: Vector3, list: Array[Clay]) -> void:
	var local: Array[Clay] = []
	for c in list:
		if p.distance_to(c.centre) < c.reach + _cell * 4.0 + c.k * 2.0 + soft * 3.0:
			local.append(c)
	var g := Vector3.UP
	for step in 3: # settle on the real surface
		g = _grad(p, local, _cell * 0.3)
		p -= g * _field(p, local) / maxf(g.length_squared(), 0.05)
	g = _grad(p, local, _cell * 0.5)
	var nearest := 1e3
	for c in local:
		if c.op == ADD:
			nearest = minf(nearest, c.dist(p))
	var color := Color(0, 0, 0, 0)
	var total := 0.0
	var bones := {}
	var m := 0.0
	for c in local:
		if c.op != ADD:
			continue
		var d := c.dist(p) - nearest
		var w := exp(-d / (_cell * 0.35))
		color += c.color * w
		m += c.mat * w
		total += w
		bones[c.bone] = maxf(bones.get(c.bone, 0.0), exp(-d / soft))
	color /= maxf(total, 1e-6)
	m /= maxf(total, 1e-6)
	for c in local:
		if c.op == CARVE and c.tinted:
			color = color.lerp(c.color, 1.0 - smoothstep(0.0, _cell * 0.8, absf(c.dist(p))))
		elif c.op == PAINT:
			color = color.lerp(c.color, 1.0 - smoothstep(-_cell * 0.4, _cell * 0.4, c.dist(p)))
	color.a = 0.0 if m < 0.2 else MeshKit.METAL if m < 0.85 else 1.0
	var b0 := 0
	var w0 := -1.0
	var b1 := 0
	var w1 := -1.0
	for b in bones:
		if bones[b] > w0:
			b1 = b0
			w1 = w0
			b0 = b
			w0 = bones[b]
		elif bones[b] > w1:
			b1 = b
			w1 = bones[b]
	if w1 < 0.02:
		b1 = b0
		w1 = 0.0
	kit.verts.append(p)
	kit.norms.append(g.normalized())
	kit.cols.append(color)
	kit.skin.append_array([b0 * 8, b1 * 8, int(255.0 * w1 / (w0 + w1)), 255])


## Darkens creases, armpits, and whatever another part presses against.
func _occlude(from_v: int) -> void:
	var r := _cell * 7.0
	for i in range(from_v, kit.verts.size()):
		var p := kit.verts[i]
		var n := kit.norms[i]
		var hidden := 0.0
		for step in 3:
			var h: float = r * [0.25, 0.55, 1.0][step]
			var d := h
			for list: Array[Clay] in _all:
				var local: Array[Clay] = []
				for c in list:
					if (p + n * h).distance_to(c.centre) < c.reach + h:
						local.append(c)
				if not local.is_empty():
					d = minf(d, _field(p + n * h, local))
			hidden += (h - maxf(d, 0.0)) / h * [0.5, 0.35, 0.3][step]
		kit.skin[i * 4 + 3] = int(255.0 * clampf(1.0 - hidden * 0.95, 0.12, 1.0))
