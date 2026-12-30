class_name Look
## Light, air and outlines of the world. Every place has its own hour of the day.

# sun: angles, colour, energy. air: ambient colour and energy, fog colour, start, end, density.
const MOODS := [
	{sun = [Vector3(-46, -38, 0), Color("ffe6bd"), 1.55], air = [Color("8f98cf"), 0.66, Color("c9c3cf"), 35.0, 300.0, 0.8], sky = {}},
	{sun = [Vector3(-38, -42, 0), Color("b9cdf2"), 1.15], air = [Color("6f7fae"), 0.62, Color("5d6f86"), 14.0, 130.0, 0.9],
		sky = {horizon = Vector3(0.24, 0.32, 0.40), middle = Vector3(0.09, 0.14, 0.24), zenith = Vector3(0.025, 0.04, 0.10), cloud_low = Vector3(0.13, 0.17, 0.25), cloud_high = Vector3(0.30, 0.36, 0.46), cover = 0.54, moon = 1.0}},
	{sun = [Vector3(-58, -35, 0), Color("cfe0b8"), 0.85], air = [Color("6f8a78"), 0.6, Color("26352c"), 14.0, 95.0, 0.95], sky = null},
	{sun = [Vector3(-32, -52, 0), Color("ffc98a"), 1.7], air = [Color("9a8fc4"), 0.7, Color("e0a98a"), 30.0, 230.0, 0.75],
		sky = {horizon = Vector3(1.05, 0.55, 0.28), middle = Vector3(0.80, 0.50, 0.50), zenith = Vector3(0.22, 0.26, 0.52), cloud_low = Vector3(0.85, 0.52, 0.52), cloud_high = Vector3(1.25, 0.92, 0.68), cover = 0.52}},
]


static func sun(place := 0) -> DirectionalLight3D:
	var m: Array = MOODS[place].sun
	var s := DirectionalLight3D.new()
	s.rotation_degrees = m[0] # the key light comes from the top left as a run starts
	s.light_color = m[1]
	s.light_energy = m[2]
	s.shadow_enabled = true
	s.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	s.directional_shadow_max_distance = 130.0
	s.shadow_bias = 0.05
	s.shadow_blur = 1.0
	return s


static func environment(place := 0) -> Environment:
	var m: Dictionary = MOODS[place]
	var env := Environment.new()
	if m.sky == null: # underground
		env.background_mode = Environment.BG_COLOR
		env.background_color = m.air[2]
	else:
		env.background_mode = Environment.BG_SKY
		var sky := Sky.new()
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/sky.gdshader")
		for key in m.sky:
			mat.set_shader_parameter(key, m.sky[key])
		sky.sky_material = mat
		sky.radiance_size = Sky.RADIANCE_SIZE_64
		sky.process_mode = Sky.PROCESS_MODE_QUALITY
		env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = m.air[0]
	env.ambient_light_energy = m.air[1]
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = m.air[2]
	env.fog_depth_begin = m.air[3]
	env.fog_depth_end = m.air[4]
	env.fog_depth_curve = 0.8
	env.fog_density = m.air[5]
	env.fog_sky_affect = 0.0
	# Bloom only for what is brighter than white: glowing things and explosions.
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_hdr_threshold = 1.15
	env.glow_hdr_scale = 1.5
	env.glow_bloom = 0.0
	env.glow_intensity = 0.55
	env.glow_strength = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 2.4
	env.tonemap_exposure = 1.08
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.16
	return env


## The outlines: a full-screen quad drawn after everything else.
static func ink(cam: Camera3D) -> void:
	var quad := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(1, 1)
	quad.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/ink.gdshader")
	mat.render_priority = -100
	quad.material_override = mat
	quad.extra_cull_margin = 16384.0
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cam.add_child(quad)
	quad.position.z = -1.0


## What the metal of the weapons reflects.
static func set_air(place: int) -> void:
	var c: Color = MOODS[place].air[2].srgb_to_linear()
	var light := 0.75 / maxf(c.get_luminance(), 0.15)
	RenderingServer.global_shader_parameter_set("air", Vector3(c.r, c.g, c.b) * lerpf(1.0, light, 0.6))
