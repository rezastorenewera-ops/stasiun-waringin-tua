shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled, ambient_light_disabled;
#include "res://shaders/common.gdshaderinc"
uniform float gain = 1.0;
varying float age; varying vec2 id; varying vec3 wp;
void vertex() {
	float per = 0.45 + 0.9 * INSTANCE_CUSTOM.x; float t = scene_time / per + INSTANCE_CUSTOM.y * 7.0; float cyc = floor(t); age = (t - cyc) * per / 0.16; id = vec2(cyc, INSTANCE_CUSTOM.z * 71.0);
	vec3 c = MODEL_MATRIX[3].xyz; vec3 cam = INV_VIEW_MATRIX[3].xyz; vec3 f = normalize(vec3(cam.x - c.x, 0.0, cam.z - c.z)); vec3 s = cross(vec3(0.0, 1.0, 0.0), f); float size = 0.030 + 0.035 * INSTANCE_CUSTOM.w;
	wp = c + (s * VERTEX.x * 1.5 + vec3(0.0, VERTEX.y + 0.5, 0.0)) * size; if (age > 1.0 || (c.x > -2.6 && INSTANCE_CUSTOM.w > 0.30)) wp = vec3(0.0, -500.0, 0.0); VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
}
void fragment() {
	if (CAMERA_POSITION_WORLD.y < 0.0) discard;
	vec2 p = vec2((UV.x - 0.5) * 1.5, 1.0 - UV.y); float a = 0.0;
	for (int i = 0; i < 6; i++) { vec2 h = hash22(id + float(i) * 3.7); float vx = (h.x - 0.5) * 1.35, vy = 0.75 + 0.75 * h.y; vec2 q = vec2(vx * age * 0.55, vy * age - 1.05 * age * age * vy); a += smoothstep(0.050, 0.012, length((p - q) * vec2(1.0, 0.72))); }
	a += smoothstep(0.05, 0.0, abs(p.y - 0.02)) * smoothstep(0.04, 0.0, abs(abs(p.x) - age * 0.42)) * 0.6;
	ALBEDO = vec3(1.0); ALPHA = clamp(a, 0.0, 1.0) * (1.0 - age) * 0.6; EMISSION = gi_sky.rgb * 0.2 * gain;
}
void light() { float c = clamp(-dot(VIEW, LIGHT) * 0.5 + 0.5, 0.0, 1.0); DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (0.10 + 0.6 * pow(c, 5.0)) * gain; }
