extends Arena
## The sewers: blocks of old masonry between vaulted tunnels, canals of sludge, a round hall. Some
## tunnels have caved in, some blocks have given way to chambers; one can always go everywhere.

const PITCH := 26.0
const HALF := 7.4
const ROOF := 8.2
const BRICK := Color("7e7a68")
const BRICK_D := Color("5f5e52")
const RUST := Color("8a5636")
const SLIME := Color("a6d84a")


var _blocks := {} # cell -> [middle, half sizes]
var _shut := {} # tunnels walled up, by pair of crossings


func _build() -> void:
	plaza = 0.0
	var kinds := [_model(_pier.bind(0)), _model(_pier.bind(1)), _model(_pier.bind(2))]
	var arch := _model(_arch)
	var chambers := []
	for i in range(-3, 4):
		for j in range(-3, 4):
			var c := Vector2(i, j) * PITCH
			if (i == 0 and j == 0) or (c.abs() + Vector2(4, 4)).length() > 90.0:
				continue
			if c.length() > 30.0 and _rng.randf() < 0.16 and not chambers.has(Vector2i(i - 1, j)) and not chambers.has(Vector2i(i, j - 1)):
				chambers.append(Vector2i(i, j))
				continue
			var half := Vector2(_rng.randf_range(5.6, 8.6), _rng.randf_range(5.6, 8.6))
			if c.length() < 30.0:
				half = Vector2(7.4, 7.4)
			c += Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * (Vector2(8.7, 8.7) - half)
			_blocks[Vector2i(i, j)] = [c, half]
			var quarter := _rng.randi() % 4
			var s := half / HALF
			_stamp(kinds[_rng.randi() % 3], c.x, c.y, PI / 2.0 * quarter, 0.0, Vector3(s.x, 1, s.y) if quarter % 2 == 0 else Vector3(s.y, 1, s.x))
			_wall(c.x, c.y, half.x + 0.35, half.y + 0.35, 0.0, 20.0, 0.4)
			_leanable(c.x, c.y, half.x + 0.4, half.y + 0.4, 0.0)
	_cave_in()
	for at: Vector2i in _blocks:
		for step in [Vector2i(1, 0), Vector2i(0, 1)]:
			if _blocks.has(at + step) and not _shut.has([at, at + step]) and Vector2(at + step).length() > 1.0:
				_vault(arch, at, at + step)
	for at: Vector2i in _blocks: # torches
		if _rng.randf() < 0.55:
			var side := Vector2.from_angle(PI / 2.0 * (_rng.randi() % 4)).round()
			var b: Array = _blocks[at]
			var p: Vector2 = b[0] + side * (b[1] + Vector2(0.4, 0.4))
			_torch(p.x, p.y, side)
	var turn := _rng.randf() * TAU
	var pillars := _rng.randi_range(6, 9)
	for i in pillars: # the hall
		var a := turn + TAU * i / pillars
		_pillar(cos(a) * 10.5, sin(a) * 10.5)
	for at: Vector2i in chambers:
		_chamber(Vector2(at) * PITCH)
	_canals()
	var shell := _model(_outer)
	for i in 72:
		var a := TAU * i / 72.0
		_stamp(shell, cos(a) * 89.6, sin(a) * 89.6, -a + PI / 2.0)
		if i % 6 == 3:
			_outfall(a)
	_lean(["barrel", "crate", "barrels", "sacks", "rubble", "glowcaps", "bones", "skulls", "moss", "crates", "ladder", "coffin", "cobweb", "moss", "puddle"], 0.4)
	_sprinkle(["rubble", "barrel", "crates", "campfire", "brazier"], 40, 20.0, 1.0)
	_sprinkle(["puddle", "puddle", "moss", "bones", "pebbles", "glowcaps", "chains", "skulls", "chains", "reeds", "pebbles"], 520, 8.0)
	_ceiling()
	_grate(0, 0)
	var lit := 0
	for i in 60:
		var c := (Vector2(_rng.randi_range(-3, 2), _rng.randi_range(-3, 2)) + Vector2(0.5, 0.5)) * PITCH
		if lit < 9 and c.length() < 80.0 and c.length() > 25.0 and _near_grate(c):
			lit += 1
			_grates.append(c)
			_grate(c.x, c.y)


var _grates := []

func _near_grate(c: Vector2) -> bool:
	return _grates.all(func(g: Vector2): return g.distance_to(c) > 20.0)


## Walls up some tunnels between two blocks, as long as every crossing can still be reached.
func _cave_in() -> void:
	var plug := _model(func():
		_kit.matter = MeshKit.MASONRY
		_kit.box(Vector3(0, ROOF / 2, 0), Vector3(1.0, ROOF, 3.4), BRICK.darkened(0.1))
		_kit.matter = 1.0)
	var pairs := []
	for at: Vector2i in _blocks:
		for step in [Vector2i(1, 0), Vector2i(0, 1)]:
			if _blocks.has(at + step):
				pairs.append([at, at + step])
	for i in 60:
		if _shut.size() >= 11:
			break
		var pair: Array = pairs[_rng.randi() % pairs.size()]
		if _shut.has(pair) or minf(Vector2(pair[0]).length(), Vector2(pair[1]).length()) < 1.5:
			continue
		_shut[pair] = true
		if not _connected():
			_shut.erase(pair)
			continue
		var across: bool = pair[0].y == pair[1].y
		var a: Array = _blocks[pair[0]]
		var b: Array = _blocks[pair[1]]
		var from: float = a[0].x + a[1].x if across else a[0].y + a[1].y
		var to: float = b[0].x - b[1].x if across else b[0].y - b[1].y
		var mid: float = (a[0].y + b[0].y) / 2.0 if across else (a[0].x + b[0].x) / 2.0
		var c := Vector2((from + to) / 2.0, mid) if across else Vector2(mid, (from + to) / 2.0)
		var yaw := 0.0 if across else PI / 2.0
		_stamp(plug, c.x, c.y, yaw, 0.0, Vector3(to - from + 0.6, 1, 1))
		_wall(c.x, c.y, (to - from) / 2.0 + 0.4, 1.7, yaw, 20.0, 0.1)
		for s in [-1.0, 1.0]: # what fell from the vault
			for k in 3:
				var p := c + (Vector2(0, s * 2.6) if across else Vector2(s * 2.6, 0)) + (Vector2(k - 1, 0) if across else Vector2(0, k - 1)) * (to - from) * 0.3
				_prop("rubble", p.x, p.y, INF, _rng.randf_range(1.0, 1.7))


## Can every crossing be reached from the hall? Crossing (i, j) is the corner after block (i, j).
func _connected() -> bool:
	var seen := {Vector2i(0, 0): true}
	var todo := [Vector2i(0, 0)]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for step in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + step
			if seen.has(n) or (Vector2(n) + Vector2(0.5, 0.5)).length() * PITCH > 84.0:
				continue
			var low := Vector2i(maxi(c.x, n.x), maxi(c.y, n.y)) # the two blocks on either side of this tunnel
			var pair := [low, low + Vector2i(0, 1)] if step.x != 0 else [low, low + Vector2i(1, 0)]
			if not _shut.has(pair):
				seen[n] = true
				todo.append(n)
	for i in range(-4, 4):
		for j in range(-4, 4):
			if (Vector2(i, j) + Vector2(0.5, 0.5)).length() * PITCH <= 84.0 and not seen.has(Vector2i(i, j)):
				return false
	return true


## The rib between two neighbours, as wide as the tunnel.
func _vault(arch: Mesh, from: Vector2i, to: Vector2i) -> void:
	var a: Array = _blocks[from]
	var b: Array = _blocks[to]
	if from.y == to.y:
		var l: float = a[0].x + a[1].x
		var r: float = b[0].x - b[1].x
		_stamp(arch, (l + r) / 2.0, (a[0].y + b[0].y) / 2.0, 0.0, 0.0, Vector3((r - l) / (PITCH - HALF * 2.0), 1, 1))
	else:
		var l: float = a[0].y + a[1].y
		var r: float = b[0].y - b[1].y
		_stamp(arch, (a[0].x + b[0].x) / 2.0, (l + r) / 2.0, PI / 2.0, 0.0, Vector3((r - l) / (PITCH - HALF * 2.0), 1, 1))


## Where a block is missing: pillars around a pool, or a camp of those who live down here.
func _chamber(c: Vector2) -> void:
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_pillar(c.x + 6.6 * sx, c.y + 6.6 * sz)
	if _rng.randf() < 0.5:
		_draw_line(c - Vector2(0.5, 0), c + Vector2(0.5, 0), 3.2)
		_lamp(Vector3(c.x, 1.6, c.y), SLIME, 12.0, 1.4)
	else:
		_prop("campfire", c.x, c.y)
		_lamp(Vector3(c.x, 1.5, c.y), Color("ff9d45"), 14.0, 2.2)
		for i in 4:
			var p := c + Vector2.from_angle(TAU * i / 4.0 + 0.4) * 4.2
			_prop(["tent", "crates", "log", "barrels"][i], p.x, p.y, -TAU * i / 4.0 + PI / 2.0 - 0.4 + PI)
			var q := c + Vector2.from_angle(TAU * i / 4.0 + 1.2) * 2.4
			_prop(["bones", "skulls", "bucket", "candles"][i], q.x, q.y)


## Sludge runs around the hall, then down some of the tunnels.
func _canals() -> void:
	for i in 40:
		_draw_line(Vector2.from_angle(TAU * i / 40.0) * 15.0, Vector2.from_angle(TAU * (i + 1) / 40.0) * 15.0, 1.25)
	for start in 4: # four streams leave the hall and wander outwards
		var c := Vector2i([0, -1, -1, 0][start], [0, 0, -1, -1][start])
		var p := (Vector2(c) + Vector2(0.5, 0.5)) * PITCH
		_draw_line(p.normalized() * 15.0, p, 1.25)
		for k in 7:
			var out := []
			for step in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = c + step
				var low := Vector2i(maxi(c.x, n.x), maxi(c.y, n.y))
				var pair := [low, low + Vector2i(0, 1)] if step.x != 0 else [low, low + Vector2i(1, 0)]
				if not _shut.has(pair) and (Vector2(n) + Vector2(0.5, 0.5)).length() > (Vector2(c) + Vector2(0.5, 0.5)).length() - 0.1:
					out.append(n)
			if out.is_empty():
				break
			var next: Vector2i = out[_rng.randi() % out.size()]
			var q := (Vector2(next) + Vector2(0.5, 0.5)) * PITCH
			_draw_line(p, q, 1.25)
			if _rng.randf() < 0.5:
				var mid := p.lerp(q, _rng.randf_range(0.3, 0.7))
				_prop("planks", mid.x, mid.y, 0.0 if absf(q.x - p.x) > absf(q.y - p.y) else PI / 2.0)
			p = q
			c = next
			if q.length() > 84.0:
				break


## One block of masonry, a different thing on every side.
func _pier(kind: int) -> void:
	_kit.matter = MeshKit.MASONRY
	_kit.box(Vector3(0, ROOF / 2, 0), Vector3(HALF * 2, ROOF, HALF * 2), BRICK)
	_kit.box(Vector3(0, 0.45, 0), Vector3(HALF * 2 + 0.7, 0.9, HALF * 2 + 0.7), BRICK_D)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_kit.box(Vector3(HALF * sx, ROOF / 2, HALF * sz), Vector3(1.3, ROOF, 1.3), BRICK_D)
	_kit.matter = 1.0
	for i in 4:
		_kit.xf = Transform3D(Basis(Vector3.UP, PI / 2.0 * i), Vector3.ZERO)
		_kit.box(Vector3(0, 6.6, HALF + 0.1), Vector3(HALF * 2, 0.35, 0.5), BRICK_D.lightened(0.1))
		match (i + kind) % 4:
			0: # fat pipes
				_kit.metal = true
				for y in [4.6, 5.5]:
					_kit.tube(Vector3(-HALF, y, HALF + 0.42), Vector3(HALF, y, HALF + 0.42), 0.3, 0.3, RUST if y < 5.0 else Palette.STEEL.darkened(0.25), 14)
					for x in [-4.6, 0.0, 4.6]:
						_kit.tube(Vector3(x - 0.18, y, HALF + 0.42), Vector3(x + 0.18, y, HALF + 0.42), 0.38, 0.38, RUST.darkened(0.25), 14)
				_kit.metal = false
			1: # a barred opening that glows
				var ring := []
				var fat := []
				for k in 13:
					ring.append(Vector3(cos(PI * k / 12.0) * 1.5, 2.6 + sin(PI * k / 12.0) * 1.5, HALF + 0.1))
					fat.append(0.28)
				_kit.pipe(ring, fat, BRICK_D.lightened(0.12), 8)
				_kit.box(Vector3(0, 1.9, HALF + 0.02), Vector3(2.8, 2.0, 0.12), Palette.INK)
				_kit.ball(Vector3(0, 2.7, HALF), Vector3(1.4, 1.35, 0.08), Palette.INK, 18, 10)
				_kit.glow = true
				_kit.ball(Vector3(-0.35, 2.0, HALF + 0.08), Vector3(0.09, 0.06, 0.04), Color("ffd23e"), 8, 6) # eyes
				_kit.ball(Vector3(0.0, 2.0, HALF + 0.08), Vector3(0.09, 0.06, 0.04), Color("ffd23e"), 8, 6)
				_kit.glow = false
				for k in 6:
					_kit.tube(Vector3(-1.2 + k * 0.48, 0.9, HALF + 0.14), Vector3(-1.2 + k * 0.48, 3.7, HALF + 0.14), 0.05, 0.05, RUST, 7)
			2: # slime running down
				for k in 7:
					var x := -5.0 + k * 1.6 + sin(k * 3.0) * 0.4
					var l := 1.4 + 1.6 * absf(sin(k * 2.3))
					_kit.pipe([Vector3(x, 6.5, HALF + 0.05), Vector3(x + 0.05, 6.5 - l * 0.5, HALF + 0.07), Vector3(x, 6.5 - l, HALF + 0.05)], [0.2, 0.11, 0.15], SLIME.darkened(0.35), 8)
			3: # buttresses
				_kit.matter = MeshKit.MASONRY
				for x in [-3.0, 3.0]:
					_kit.box(Vector3(x, 3.2, HALF + 0.12), Vector3(1.2, 6.4, 0.45), BRICK_D)
				_kit.matter = 1.0


## A rib across a tunnel.
func _arch() -> void:
	var half := PITCH / 2.0 - HALF
	var pts := []
	var rad := []
	for k in 17:
		var a := PI * k / 16.0
		pts.append(Vector3(cos(a) * (half + 0.3), 4.2 + sin(a) * 3.4, 0))
		rad.append(0.62)
	_kit.pipe(pts, rad, BRICK_D.lightened(0.06), 8)
	for k in range(1, 16, 2): # voussoirs
		var a := PI * k / 16.0
		_kit.box(Vector3(cos(a) * (half + 0.1), 4.2 + sin(a) * 3.2, 0), Vector3(0.8, 0.5, 1.5), BRICK.darkened(0.08 * (k % 3)), Basis(Vector3.BACK, a))


func _outer() -> void:
	_kit.matter = MeshKit.MASONRY
	_kit.box(Vector3(0, ROOF / 2, 0), Vector3(8.0, ROOF, 1.6), BRICK)
	_kit.box(Vector3(0, 0.5, 0.0), Vector3(8.0, 1.0, 2.3), BRICK_D)
	_kit.matter = 1.0
	_kit.box(Vector3(0, 6.6, 0), Vector3(8.0, 0.35, 2.0), BRICK_D.lightened(0.1))


## A big round mouth in the outer wall, spilling sludge.
func _outfall(a: float) -> void:
	_at(cos(a) * 88.6, sin(a) * 88.6, -a - PI / 2.0)
	_kit.metal = true
	_kit.lathe(Vector3(0, 3.2, -0.4), Vector3.BACK, PackedVector2Array([Vector2(1.7, 0), Vector2(1.7, 1.2), Vector2(1.95, 1.2), Vector2(1.95, 1.5), Vector2(1.5, 1.5), Vector2(1.5, 0.3), Vector2(0, 0.3)]), RUST, 24)
	_kit.metal = false
	_kit.glow = true
	_kit.pipe([Vector3(0, 2.2, 0.3), Vector3(0, 2.15, 1.1), Vector3(0, 1.4, 1.5), Vector3(0, 0, 1.6)], [0.5, 0.5, 0.42, 0.6], SLIME.darkened(0.45), 10)
	_kit.glow = false
	_lamp(_kit.xf * Vector3(0, 2.6, 2.4), SLIME, 11.0, 1.3)


func _pillar(x: float, z: float) -> void:
	_at(x, z)
	_kit.matter = MeshKit.MASONRY
	_kit.lathe(Vector3.ZERO, Vector3.UP, PackedVector2Array([Vector2(1.15, 0), Vector2(1.15, 0.7), Vector2(0.8, 0.9), Vector2(0.75, 6.3), Vector2(1.1, 6.9), Vector2(1.5, ROOF)]), BRICK, 20)
	_kit.matter = 1.0
	_block(x, z, 1.05, 20.0)


func _torch(x: float, z: float, side: Vector2) -> void:
	_at(x, z, atan2(side.x, side.y))
	_kit.metal = true
	_kit.pipe([Vector3(0, 2.5, 0), Vector3(0, 2.4, 0.3), Vector3(0, 2.7, 0.42)], [0.05, 0.05, 0.05], Palette.STEEL.darkened(0.4), 8)
	_kit.metal = false
	_kit.tube(Vector3(0, 2.55, 0.42), Vector3(0, 3.1, 0.46), 0.06, 0.1, WOOD_D, 10)
	_kit.glow = true
	_kit.lathe(Vector3(0, 3.05, 0.46), Vector3.UP, PackedVector2Array([Vector2(0.07, 0), Vector2(0.16, 0.14), Vector2(0.11, 0.34), Vector2(0, 0.62)]), Color("ffb347"), 10)
	_kit.glow = false
	_lamp(_kit.xf * Vector3(0, 3.3, 1.0), Color("ff9d45"), 15.0, 2.4)


func _ceiling() -> void:
	var k := MeshKit.new()
	k.matter = MeshKit.MASONRY
	for i in range(-9, 10):
		for j in range(-9, 10):
			if Vector2(i, j).length() < 9.6:
				k.box(Vector3(i * 10.0, ROOF + 0.4, j * 10.0), Vector3(10.0, 0.8, 10.0), BRICK_D.darkened(0.25), Basis.IDENTITY, 0.0)
	_mesh(k.commit(), _cel, false)


## Daylight falling through a grate.
func _grate(x: float, z: float) -> void:
	_at(x, z)
	_kit.glow = true
	_kit.tube(Vector3(0, ROOF - 0.06, 0), Vector3(0, ROOF - 0.02, 0), 1.7, 1.7, Color("dff0c8"), 24)
	_kit.glow = false
	for i in 7:
		_kit.box(Vector3(-1.5 + i * 0.5, ROOF - 0.14, 0), Vector3(0.12, 0.14, 3.4), Palette.INK)
	_kit.xf = Transform3D.IDENTITY
	var shaft := SurfaceTool.new()
	shaft.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 24:
		for v in [[i, 1], [i + 1, 1], [i, 0], [i + 1, 1], [i + 1, 0], [i, 0]]:
			var a: float = TAU * v[0] / 24.0
			shaft.set_color(Color(0.75, 0.95, 0.6, 0.13 if v[1] else 0.0))
			shaft.add_vertex(Vector3(cos(a) * (1.7 if v[1] else 2.9), ROOF if v[1] else 0.0, sin(a) * (1.7 if v[1] else 2.9)))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.disable_fog = true
	_mesh(shaft.commit(), mat, false).position = Vector3(x, 0, z)
	_lamp(Vector3(x, 5.0, z), Color("d8f0b8"), 13.0, 1.8)
