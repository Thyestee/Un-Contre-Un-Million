extends RefCounted
## First-person hands and forearms. A hand grips along +Y, its wrist towards +Z; the right one shows
## its back on +X. A forearm starts at the wrist (origin) and runs along +Z to the elbow.

const Sculpt := preload("sculpt.gd")
const P := preload("res://scripts/world/palette.gd")

const LEATHER := Color("6b4630")


static func hand(open: bool) -> MeshKit:
	var k := MeshKit.new()
	var s := Sculpt.new(k)
	var r := 0.036
	var glove := LEATHER
	s.blend = r * 0.35
	s.part(0.0034, 5200)
	s.cone(Vector3(0.012, -0.002, 0.078), Vector3(0.014, 0, 0.04), 0.026, 0.028, glove)
	s.ball(Vector3(0.021, 0.0, 0.016), Vector3(0.021, 0.038, 0.034), glove)
	s.ball(Vector3(0.008, 0.024, 0.024), Vector3(0.02, 0.02, 0.026), glove) # base of the thumb
	for i in 4:
		var y := (1.5 - i) * 0.0185
		var f: float = [0.0102, 0.0108, 0.0104, 0.0092][i]
		var l: float = [0.96, 1.05, 1.0, 0.86][i]
		var pts := []
		if open:
			var fan := (1.5 - i) * 0.012
			pts = [Vector3(0.022, y, -0.012), Vector3(0.02, y + fan * 0.5, -0.045 * l), Vector3(0.008, y + fan, -0.074 * l), Vector3(-0.008, y + fan * 1.2, -0.094 * l)]
		else:
			pts = [Vector3(0.025, y, -0.008), Vector3(0.019, y, -0.036 * l), Vector3(-0.011, y * 0.97, -0.037 * l), Vector3(-0.029, y * 0.94, -0.017), Vector3(-0.022, y * 0.94, 0.004)]
		var rad := []
		for j in pts.size():
			rad.append(f * (1.08 - 0.07 * j))
		s.limb(pts, rad, glove, 0, 0.004)
		s.ball(pts[0] + Vector3(0.004, 0, -0.002), Vector3.ONE * f * 1.22, glove.lightened(0.05), 0, 0.006) # knuckle
		for j in range(1, 3): # seams across the phalanges
			var q: Vector3 = pts[j]
			Sculpt.carve(s.ball(q + Vector3(0.0, 0, -f * 0.95) if j == 1 else q + Vector3(-f, 0, -f * 0.5), Vector3(0.0045, 0.008, 0.0022), glove.darkened(0.35), 0, 0.002))
	if open:
		s.limb([Vector3(0.006, 0.034, 0.026), Vector3(-0.012, 0.052, 0.0), Vector3(-0.02, 0.058, -0.03)], [0.0135, 0.012, 0.01], glove, 0, 0.005)
	else:
		s.limb([Vector3(0.006, 0.034, 0.026), Vector3(-0.022, 0.037, 0.006), Vector3(-0.03, 0.028, -0.024)], [0.0135, 0.0122, 0.0105], glove, 0, 0.005)
	Sculpt.carve(s.cone(Vector3(0.0405, 0.026, 0.02), Vector3(0.0405, -0.026, 0.02), 0.0016, 0.0016, glove.darkened(0.4), 0, 0.002))
	# Steel over the back of the hand and the first phalanges
	s.blend = 0.004
	s.mat = MeshKit.METAL
	s.part(0.0032, 1500)
	s.xf = Transform3D(Basis(Vector3.BACK, 0.0), Vector3(0.036, 0.0, 0.026))
	s.box(Vector3.ZERO, Vector3(0.0062, 0.03, 0.024), 0.006, P.STEEL.lightened(0.12))
	s.ball(Vector3(0.004, 0, 0), Vector3(0.007, 0.02, 0.016), P.STEEL.lightened(0.2), 0, 0.008)
	s.xf = Transform3D.IDENTITY
	for i in 4:
		var y := (1.5 - i) * 0.0185
		s.ball(Vector3(0.031, y, -0.007), Vector3(0.0085, 0.0082, 0.011), P.STEEL.lightened(0.25), 0, 0.0)
	s.flush()
	k.metal = true
	for y in [-0.021, 0.021]:
		k.ball(Vector3(0.0425, y, 0.042), Vector3.ONE * 0.0033, P.GOLD, 8, 5)
	return k


static func forearm() -> MeshKit:
	var k := MeshKit.new()
	var s := Sculpt.new(k)
	var cloth := P.RED.darkened(0.25)
	s.blend = 0.012
	s.part(0.0068, 3000)
	s.cone(Vector3(0, 0, -0.012), Vector3(0, 0, 0.04), 0.0265, 0.029, LEATHER)
	s.limb([Vector3(0, 0, 0.17), Vector3(0, -0.01, 0.4), Vector3(0, -0.06, 0.8)], [0.05, 0.068, 0.085], cloth)
	for i in 16: # folds of the sleeve
		var z := 0.19 + i * 0.034
		s.xf = Transform3D(Basis(Vector3.RIGHT, PI / 2.0 + 0.25 * sin(i * 2.3)) * Basis(Vector3.BACK, 0.2 * cos(i * 1.7)), Vector3(0, -0.012 * pow(i / 7.0, 2.0) * 2.0, z))
		s.ring(Vector3.ZERO, 0.047 + i * 0.0022, 0.0095, cloth if i % 2 else cloth.darkened(0.12))
	s.xf = Transform3D.IDENTITY
	s.flush()
	# Bracer: leather core, steel plate, gold trims, two straps
	k.lathe(Vector3(0, 0, 0.022), Vector3(0, 0, 1), PackedVector2Array([Vector2(0.028, 0), Vector2(0.035, 0.002), Vector2(0.038, 0.012), Vector2(0.0415, 0.07), Vector2(0.05, 0.145), Vector2(0.055, 0.155), Vector2(0.052, 0.162), Vector2(0.04, 0.16)]), LEATHER.darkened(0.2), 28)
	k.metal = true
	var base := k.verts.size()
	const N := 14
	for y in 7: # plate wrapped over the outer half
		var f := y / 6.0
		var rr := lerpf(0.0405, 0.0535, f) + 0.003 * sin(f * PI)
		for x in N + 1:
			var a := lerpf(-1.25, 1.25, float(x) / N) * (1.0 - 0.25 * pow(absf(f - 0.5) * 2.0, 3.0))
			var ridge := 0.005 * exp(-pow(a * 5.0, 2.0))
			var n := Vector3(cos(a) * 0.75, sin(a), 0).normalized()
			n = Vector3(cos(a), sin(a), 0)
			k._v(n * (rr + ridge) + Vector3(0, 0, 0.032 + f * 0.135), n + Vector3(0, 0, -0.1), P.STEEL.lightened(0.12))
	k._grid(base, N, 6)
	k.metal = true
	for e in [[0.03, 0.0405], [0.174, 0.0545]]:
		var pts := []
		for i in 25:
			pts.append(Vector3(cos(TAU * i / 24.0) * e[1], sin(TAU * i / 24.0) * e[1], e[0]))
		var rad := []
		rad.resize(25)
		rad.fill(0.0046)
		k.pipe(pts, rad, P.GOLD, 8)
	for z in [0.075, 0.125]:
		k.ball(Vector3(0, lerpf(0.045, 0.052, (z - 0.075) / 0.05), z), Vector3.ONE * 0.005, P.GOLD, 8, 5)
	return k


## The same model for the other side.
static func mirror(k: MeshKit) -> MeshKit:
	for i in k.verts.size():
		k.verts[i].x = -k.verts[i].x
		k.norms[i].x = -k.norms[i].x
	for i in range(0, k.idx.size(), 3):
		var t := k.idx[i]
		k.idx[i] = k.idx[i + 1]
		k.idx[i + 1] = t
	return k
