shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_disabled;
#include "res://shaders/common.gdshaderinc"
uniform vec3 tint = vec3(0.03, 0.05, 0.02); uniform float rough_flat = 0.45;
varying vec3 wpos; varying float shade;
void vertex() {     // leaves bob in the wind and under drop impacts
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float h = clamp(w.y * 0.35, 0.0, 1.6);
	float g = sin(scene_time * 1.1 + w.x * 0.6 + w.z * 0.45) * 0.55 + sin(scene_time * 2.7 + w.z * 1.7 + w.x) * 0.22 + sin(scene_time * 7.3 + w.x * 5.0 + w.y * 4.0) * 0.06;
	VERTEX += vec3(0.030, -0.012, 0.018) * g * h; wpos = w; shade = hash21(floor(w.xz * 3.0));
}
void fragment() {
	if (CAMERA_POSITION_WORLD.y < 0.0 && wpos.y < -0.015) discard;
	ALBEDO = tint * (0.7 + 0.6 * shade); ROUGHNESS = rough_flat * 0.75; SPECULAR = 0.5; BACKLIGHT = tint * 1.6;
	vec3 Wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); IRRADIANCE = vec4(gi_sky.rgb * (0.25 + 0.35 * Wn.y), 1.0); RADIANCE = vec4(gi_sky.rgb * 0.3, 1.0);
}
