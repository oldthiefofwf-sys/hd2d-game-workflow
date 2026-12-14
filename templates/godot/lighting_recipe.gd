class_name LightingRecipe
extends RefCounted
## HD-2D lighting starting point (Godot 4, Forward+).
## Idea: low warm sun from the front side (long visible shadows), cool ambient (warm lit side /
## cool shadow side), SSAO + SSIL for contact and bounce, volumetric fog for light shafts,
## soft bloom, then a small saturation/contrast push. Tune by eye with screenshots.


static func day_env() -> Environment:
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.3, 0.42, 0.75)
	sm.sky_horizon_color = Color(1.0, 0.74, 0.52)
	sm.ground_horizon_color = Color(0.9, 0.66, 0.46)
	sm.ground_bottom_color = Color(0.25, 0.2, 0.18)
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.46, 0.55, 0.92)     # cool shadows
	e.ambient_light_energy = 0.52
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_white = 1.35
	e.glow_enabled = true
	e.glow_intensity = 0.75
	e.glow_bloom = 0.1
	e.glow_hdr_threshold = 0.85
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	e.fog_enabled = true
	e.fog_light_color = Color(1.0, 0.8, 0.62)
	e.fog_density = 0.0035
	e.fog_sky_affect = 0.3
	e.ssao_enabled = true
	e.ssao_radius = 1.6
	e.ssao_intensity = 2.2
	e.ssao_power = 1.6
	e.ssao_light_affect = 0.35
	e.ssil_enabled = true
	e.ssil_radius = 4.0
	e.volumetric_fog_enabled = true
	e.volumetric_fog_density = 0.0035
	e.volumetric_fog_albedo = Color(1.0, 0.9, 0.78)
	e.volumetric_fog_anisotropy = 0.55                  # forward scattering -> light shafts
	e.volumetric_fog_length = 48.0
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.15
	e.adjustment_contrast = 1.14
	return e


static func dark_env() -> Environment:
	## Caves / night: black background, violet ambient, dense volumetric fog so lamps glow.
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.02, 0.015, 0.04)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.35, 0.3, 0.62)
	e.ambient_light_energy = 0.8
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.glow_enabled = true
	e.glow_intensity = 0.9
	e.glow_hdr_threshold = 1.0
	e.ssao_enabled = true
	e.ssil_enabled = true
	e.volumetric_fog_enabled = true
	e.volumetric_fog_density = 0.02
	e.volumetric_fog_albedo = Color(0.7, 0.62, 0.95)
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.2
	return e


static func sun(light: DirectionalLight3D) -> void:
	light.rotation_degrees = Vector3(-34, 62, 0)      # low, from the front-right: shadows trail back-left
	light.light_color = Color(1.0, 0.8, 0.56)
	light.light_energy = 1.75
	light.light_volumetric_fog_energy = 1.2
	light.shadow_enabled = true
	light.shadow_blur = 0.9
	light.directional_shadow_max_distance = 48.0
	light.directional_shadow_blend_splits = true


static func camera_rig(cam: Camera3D) -> WorldEnvironment:
	## Narrow FOV + tilt-shift depth of field. Follow the player with a fixed offset, e.g. (0, 6.6, 15.5).
	cam.fov = 24.0
	cam.near = 0.3
	cam.far = 220.0
	var we := WorldEnvironment.new()
	var attrs := CameraAttributesPractical.new()
	attrs.dof_blur_near_enabled = true
	attrs.dof_blur_near_distance = 11.0
	attrs.dof_blur_near_transition = 5.0
	attrs.dof_blur_far_enabled = true
	attrs.dof_blur_far_distance = 24.0
	attrs.dof_blur_far_transition = 14.0
	attrs.dof_blur_amount = 0.12
	we.camera_attributes = attrs
	return we


static func fix_imported_material(m: BaseMaterial3D, emission_cap := 0.6) -> void:
	## Pixel textures stay crisp; glowing materials get capped so bloom doesn't blow them out.
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	if m.emission_enabled:
		m.emission_energy_multiplier = minf(m.emission_energy_multiplier, emission_cap)
