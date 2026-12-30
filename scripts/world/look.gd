class_name Look
## Light, air and outlines of the world.

static func sun() -> DirectionalLight3D:
	var s := DirectionalLight3D.new()
	s.rotation_degrees = Vector3(-46, -38, 0) # warm key light, from the top left as a run starts
	s.light_color = Color("ffe6bd")
	s.light_energy = 1.55
	s.shadow_enabled = true
	s.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	s.directional_shadow_max_distance = 130.0
	s.shadow_bias = 0.05
	s.shadow_blur = 1.0
	return s


static func environment(tone := Environment.TONE_MAPPER_FILMIC) -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/sky.gdshader")
	sky.sky_material = mat
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8f98cf")
	env.ambient_light_energy = 0.66
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color("c9c3cf")
	env.fog_depth_begin = 35.0
	env.fog_depth_end = 300.0
	env.fog_depth_curve = 0.8
	env.fog_density = 0.8
	env.fog_sky_affect = 0.0
	# Bloom only for what is brighter than white: glowing things and explosions.
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_hdr_threshold = 1.15
	env.glow_hdr_scale = 1.5
	env.glow_bloom = 0.0
	env.glow_intensity = 0.55
	env.glow_strength = 0.9
	env.tonemap_mode = tone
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
