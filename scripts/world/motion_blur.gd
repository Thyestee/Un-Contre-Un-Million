class_name MotionBlur
extends CompositorEffect
## A light blur that follows the camera's own movement (never the enemies, who must stay readable).
## The weapon is left sharp. Costs nothing while the view is still.

const EXPOSURE := 0.007 # seconds the "shutter" stays open: the same look at any frame rate

var _rd: RenderingDevice
var _shader: RID
var _pipeline: RID
var _linear: RID
var _nearest: RID
var _rel := Transform3D.IDENTITY
var _lens := Vector4.ONE
var _limit := 0.0
var _last := Transform3D.IDENTITY


func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	enabled = false
	_rd = RenderingServer.get_rendering_device()
	if _rd:
		RenderingServer.call_on_render_thread(_prepare)


func _prepare() -> void:
	_shader = _rd.shader_create_from_spirv((load("res://shaders/motion_blur.glsl") as RDShaderFile).get_spirv())
	_pipeline = _rd.compute_pipeline_create(_shader)
	var state := RDSamplerState.new()
	_nearest = _rd.sampler_create(state)
	state.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	state.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	_linear = _rd.sampler_create(state)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _rd:
		for id in [_shader, _linear, _nearest]:
			if id.is_valid():
				_rd.free_rid(id)


## Called every frame once the camera is in place.
func follow(cam: Camera3D, strength: float, delta: float) -> void:
	var now := cam.global_transform
	var moved := _last.origin.distance_to(now.origin) < 3.0 # not after a teleport
	var rel := _last.affine_inverse() * now
	_last = now
	var turn := rel.basis.get_rotation_quaternion().get_angle()
	enabled = _rd != null and strength > 0.01 and moved and (turn + rel.origin.length() * 0.15) / maxf(delta, 0.001) > 0.35
	if not enabled:
		return
	_rel = Transform3D.IDENTITY.interpolate_with(rel, clampf(EXPOSURE * strength / maxf(delta, 0.001), 0.0, 2.0))
	var size := cam.get_viewport().get_visible_rect().size
	var tan_x := tan(deg_to_rad(cam.fov) / 2.0) # the field of view is kept in width
	_lens = Vector4(tan_x, tan_x * size.y / size.x, cam.near, cam.far)
	_limit = 0.02 * strength


func _render_callback(_type: int, data: RenderData) -> void:
	var buffers := data.get_render_scene_buffers() as RenderSceneBuffersRD
	if not buffers or not _pipeline.is_valid():
		return
	var size := buffers.get_internal_size()
	if size.x == 0 or size.y == 0:
		return
	var usage := RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT
	if not buffers.has_texture("motion_blur", "copy"):
		buffers.create_texture("motion_blur", "copy", RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT, usage, RenderingDevice.TEXTURE_SAMPLES_1, size, 1, 1, true, false)
	var color := buffers.get_color_layer(0)
	var depth := buffers.get_depth_layer(0)
	var copy := buffers.get_texture_slice("motion_blur", "copy", 0, 0, 1, 1)
	var b := _rel.basis
	var o := _rel.origin
	var list := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(list, _pipeline)
	for gather in [1.0, 0.0]:
		var push := PackedFloat32Array([b.x.x, b.y.x, b.z.x, o.x, b.x.y, b.y.y, b.z.y, o.y, b.x.z, b.y.z, b.z.z, o.z,
			_lens.x, _lens.y, _lens.z, _lens.w, size.x, size.y, _limit, gather]).to_byte_array()
		var set_ := UniformSetCacheRD.get_cache(_shader, 0, [
			_uniform(0, _linear, color if gather > 0.5 else copy), _uniform(1, _nearest, depth),
			_uniform(2, RID(), copy if gather > 0.5 else color)])
		_rd.compute_list_bind_uniform_set(list, set_, 0)
		_rd.compute_list_set_push_constant(list, push, push.size())
		@warning_ignore("integer_division")
		_rd.compute_list_dispatch(list, (size.x + 7) / 8, (size.y + 7) / 8, 1)
		_rd.compute_list_add_barrier(list)
	_rd.compute_list_end()


static func _uniform(binding: int, sampler: RID, texture: RID) -> RDUniform:
	var u := RDUniform.new()
	u.binding = binding
	if sampler.is_valid():
		u.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
		u.add_id(sampler)
	else:
		u.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	u.add_id(texture)
	return u
