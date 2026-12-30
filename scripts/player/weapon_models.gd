class_name WeaponModels
## First-person weapon models. Blades point up (+Y) from the hand at the origin.
## Glowing parts take the colour of the weapon's quality.

const STEEL := Color("c3ced9")
const STEEL_D := Color("7a8696")
const WOOD := Color("8a5a2e")
const LEATHER := Color("5e3a22")
const GOLD := Color("f2b632")
const GLOW := Color("ffffff")


static func build(w: Dictionary) -> MeshInstance3D:
	var k := MeshKit.new()
	var fancy: int = w.q
	match w.type:
		"epee":
			_grip(k, 0.13)
			k.box(Vector3(0, 0.15, 0), Vector3(0.3 + fancy * 0.015, 0.05, 0.07), GOLD if fancy > 0 else STEEL_D)
			k.plate(PackedVector2Array([Vector2(-0.055, 0.16), Vector2(0.055, 0.16), Vector2(0.05, 0.92), Vector2(0, 1.06), Vector2(-0.05, 0.92)]), 0.028, STEEL)
			_gem(k, Vector3(0, 0.15, 0.03), 0.035)
			_strip(k, Vector3(0, 0.52, 0), Vector3(0.022, 0.62, 0.034))
		"hache":
			k.tube(Vector3(0, -0.25, 0), Vector3(0, 0.95, 0), 0.03, 0.027, WOOD, 7)
			for s in ([-1.0, 1.0] if fancy >= 3 else [-1.0]):
				k.plate(PackedVector2Array([Vector2(0.02 * s, 0.62), Vector2(0.3 * s, 0.5), Vector2(0.38 * s, 0.74), Vector2(0.3 * s, 0.98), Vector2(0.02 * s, 0.86)]), 0.045, STEEL_D, Transform3D.IDENTITY, STEEL)
				_strip(k, Vector3(0.31 * s, 0.74, 0), Vector3(0.025, 0.3, 0.052))
			k.tube(Vector3(0, 0.9, 0), Vector3(0, 1.1, 0), 0.035, 0.0, STEEL, 6)
			_gem(k, Vector3(0, 0.74, 0.03), 0.04)
		"marteau":
			k.tube(Vector3(0, -0.3, 0), Vector3(0, 0.85, 0), 0.034, 0.03, WOOD, 7)
			k.box(Vector3(0, 0.85, 0), Vector3(0.52, 0.26, 0.26), STEEL_D)
			for s in [-1.0, 1.0]:
				k.box(Vector3(0.27 * s, 0.85, 0), Vector3(0.09, 0.32, 0.32), STEEL)
			_strip(k, Vector3(0, 0.85, 0), Vector3(0.3, 0.06, 0.272))
			_gem(k, Vector3(0, 1.0, 0), 0.05)
		"lance":
			k.tube(Vector3(0, -0.7, 0), Vector3(0, 1.15, 0), 0.026, 0.024, WOOD, 7)
			k.tube(Vector3(0, 1.1, 0), Vector3(0, 1.2, 0), 0.05, 0.05, GOLD, 7)
			k.plate(PackedVector2Array([Vector2(-0.03, 1.18), Vector2(-0.085, 1.3), Vector2(0, 1.68), Vector2(0.085, 1.3), Vector2(0.03, 1.18)]), 0.035, STEEL)
			_strip(k, Vector3(0, 1.36, 0), Vector3(0.02, 0.22, 0.042))
			k.box(Vector3(0, 1.05, 0.03), Vector3(0.1, 0.22, 0.02), Color("b3282d"))
		"arc":
			for s in [-1.0, 1.0]:
				k.tube(Vector3.ZERO, Vector3(0, 0.38 * s, 0.03), 0.032, 0.026, WOOD, 7, false)
				k.tube(Vector3(0, 0.38 * s, 0.03), Vector3(0, 0.66 * s, 0.2), 0.026, 0.012, WOOD, 7, false)
				k.tube(Vector3(0, 0.64 * s, 0.19), Vector3(0, 0.74 * s, 0.17), 0.016, 0.0, GOLD, 5)
				_strip(k, Vector3(0, 0.3 * s, 0.0), Vector3(0.025, 0.1, 0.09))
			k.tube(Vector3(0, 0.64, 0.2), Vector3(0, -0.64, 0.2), 0.005, 0.005, Color("f1e7cf"), 4)
			k.tube(Vector3(0, 0, 0.2), Vector3(0, 0, -0.35), 0.011, 0.011, Color("c79a62"), 5)
			k.tube(Vector3(0, 0, -0.34), Vector3(0, 0, -0.45), 0.03, 0.0, STEEL, 5)
			_gem(k, Vector3(0, 0.1, -0.02), 0.03)
		"arbalete":
			k.box(Vector3(0, 0, 0.02), Vector3(0.09, 0.09, 0.85), WOOD)
			k.box(Vector3(0, -0.08, 0.3), Vector3(0.07, 0.16, 0.16), WOOD)
			for s in [-1.0, 1.0]:
				k.tube(Vector3(0, 0.02, -0.36), Vector3(0.24 * s, 0.02, -0.33), 0.03, 0.025, STEEL_D, 6, false)
				k.tube(Vector3(0.24 * s, 0.02, -0.33), Vector3(0.42 * s, 0.02, -0.18), 0.025, 0.01, STEEL_D, 6, false)
				k.tube(Vector3(0.42 * s, 0.02, -0.18), Vector3(0, 0.05, 0.02), 0.005, 0.005, Color("f1e7cf"), 4)
			for i in 3:
				k.tube(Vector3((i - 1) * 0.03, 0.06, 0.02), Vector3((i - 1) * 0.05, 0.06, -0.55), 0.01, 0.01, Color("c79a62"), 4)
			_strip(k, Vector3(0, 0.05, 0.25), Vector3(0.03, 0.02, 0.25))
			_gem(k, Vector3(0, 0.07, 0.12), 0.03)
		"feu", "givre", "foudre":
			var c: Color = {feu = Color("ff7a22"), givre = Color("8fe4ff"), foudre = Color("ffe95a")}[w.type]
			k.tube(Vector3(0, -0.5, 0), Vector3(0, 0.75, 0), 0.027, 0.032, WOOD if w.type != "foudre" else GOLD.darkened(0.2), 7)
			for i in 3:
				k.tube(Vector3(0, 0.2 + i * 0.16, 0), Vector3(0, 0.23 + i * 0.16, 0), 0.04, 0.04, GOLD, 7)
			for i in 4 if w.type != "givre" else 6:
				var b := Basis(Vector3.UP, TAU * i / (4 if w.type != "givre" else 6))
				if w.type == "givre":
					k.tube(b * Vector3(0.03, 0.75, 0), b * Vector3(0.14, 1.0, 0), 0.04, 0.0, c, 4)
				else:
					k.tube(b * Vector3(0.03, 0.72, 0), b * Vector3(0.13, 0.86, 0), 0.025, 0.02, GOLD, 5, false)
					k.tube(b * Vector3(0.13, 0.86, 0), b * Vector3(0.07, 1.05, 0), 0.02, 0.0, GOLD, 5, false)
			k.glow = true
			k.ball(Vector3(0, 0.9, 0), Vector3.ONE * 0.085, c, 9, 6)
			k.glow = false
			_gem(k, Vector3(0, 0.62, 0.03), 0.03)
	if w.type != "arbalete": # gauntlet
		k.ball(Vector3(0, 0.02, 0.01), Vector3(0.062, 0.07, 0.07), LEATHER, 8, 6)
		k.tube(Vector3(0.0, -0.02, 0.05), Vector3(0.1, -0.62, 0.85), 0.06, 0.12, STEEL_D, 9, false)
		k.tube(Vector3(0.012, -0.09, 0.14), Vector3(0.02, -0.13, 0.19), 0.088, 0.09, GOLD, 9)
	else:
		k.ball(Vector3(0.02, -0.09, 0.2), Vector3(0.06, 0.06, 0.07), LEATHER, 8, 6)
		k.tube(Vector3(0.03, -0.1, 0.24), Vector3(0.15, -0.6, 0.95), 0.06, 0.12, STEEL_D, 9, false)
	var node := MeshInstance3D.new()
	node.mesh = k.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/viewmodel.gdshader")
	mat.set_shader_parameter("glow", Weapons.QUALITIES[w.q].color)
	mat.set_shader_parameter("glow_amount", 0.0 if w.q == 0 else 0.35 + 0.13 * w.q)
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 4.0
	return node


static func _grip(k: MeshKit, h: float) -> void:
	k.tube(Vector3(0, -0.13, 0), Vector3(0, h, 0), 0.026, 0.026, LEATHER, 7)
	k.ball(Vector3(0, -0.16, 0), Vector3.ONE * 0.042, GOLD, 7, 5)


static func _gem(k: MeshKit, p: Vector3, r: float) -> void:
	k.glow = true
	k.ball(p, Vector3.ONE * r, GLOW, 6, 4)
	k.glow = false


static func _strip(k: MeshKit, p: Vector3, size: Vector3) -> void:
	k.glow = true
	k.box(p, size, GLOW)
	k.glow = false
