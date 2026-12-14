shader_type spatial;
// Character / prop sprite for HD-2D scenes (Godot 4).
// - Y-axis billboard: turns toward the camera around the vertical axis only, keeps node scale.
// - Pixel-smooth sampling: nearest inside a texel, a one-screen-pixel blend at texel edges.
//   Pixel edges stay stable at non-integer zoom and sub-pixel positions (no shimmer).
// - Normal map + rim light so flat sprites react to the scene lights.
// Animate by setting uv_scale / uv_offset into an atlas; flip by making uv_scale.x negative.
render_mode cull_disabled, depth_draw_opaque;

uniform sampler2D albedo_tex : source_color, filter_linear, repeat_disable;
uniform sampler2D normal_tex : hint_normal, filter_linear, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec2 uv_scale = vec2(1.0);
uniform vec2 uv_offset = vec2(0.0);
uniform float flash = 0.0;          // 0..1, white hit flash
uniform float normal_depth = 0.8;
uniform float alpha_cut = 0.5;

void vertex() {
	vec3 to_cam = INV_VIEW_MATRIX[2].xyz;
	vec3 up = vec3(0.0, 1.0, 0.0);
	vec3 right = normalize(cross(up, to_cam));
	vec3 fwd = normalize(cross(right, up));
	mat4 bb = mat4(vec4(right, 0.0), vec4(up, 0.0), vec4(fwd, 0.0), MODEL_MATRIX[3]);
	bb = bb * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * bb;
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	UV = UV * uv_scale + uv_offset;
}

vec2 pixel_uv(vec2 uv, vec2 size) {
	vec2 px = uv * size;
	vec2 seam = floor(px + 0.5);
	vec2 fw = max(fwidth(px), vec2(1e-4));
	px = seam + clamp((px - seam) / fw, -0.5, 0.5);
	return px / size;
}

void fragment() {
	vec2 size = vec2(textureSize(albedo_tex, 0));
	vec2 uv = pixel_uv(UV, size);
	vec4 c = texture(albedo_tex, uv) * tint;
	ALBEDO = c.rgb;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	vec3 n = texture(normal_tex, uv).rgb;
	if (uv_scale.x < 0.0) {
		n.x = 1.0 - n.x;   // mirrored sprite: mirror the normal's X too
	}
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = normal_depth;
	ROUGHNESS = 0.85;
	RIM = 0.25;
	RIM_TINT = 0.6;
	EMISSION = vec3(2.0 * flash);
}
