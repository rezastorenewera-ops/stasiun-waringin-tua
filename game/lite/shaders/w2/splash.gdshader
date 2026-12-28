// written by tools/build_dunia.gd from ../splash.gdshader
shader_type spatial;
#define WORLD 2
render_mode unshaded, fog_disabled, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://lite/shaders/common.gdshaderinc"

varying float age; varying vec2 id; varying float lum;
void vertex() {
	float per = 0.38 + 0.93 * INSTANCE_CUSTOM.x; float t = scene_time / per + INSTANCE_CUSTOM.y * 7.0; float cyc = floor(t); age = (t - cyc) * per / (0.13 + 0.08 * INSTANCE_CUSTOM.w); id = vec2(cyc, INSTANCE_CUSTOM.z * 71.0); vec3 c = MODEL_MATRIX[3].xyz, cam = INV_VIEW_MATRIX[3].xyz; vec3 f = normalize(vec3(cam.x - c.x, 0.0, cam.z - c.z)); vec3 s = cross(vec3(0.0, 1.0, 0.0), f); float size = 0.024 + 0.051 * INSTANCE_CUSTOM.w;
	vec3 l = c - torch_at; float d = length(l); lum = 0.17 + 0.82 * smoothstep(0.86, 0.97, dot(l / max(d, 0.01), torch_dir)) / (1.0 + d * d * 0.35) * torch_state.x; vec3 q = c + (s * VERTEX.x * 1.5 + vec3(0.0, VERTEX.y + 0.5, 0.0)) * size; if (age > 1.0 || distance(c, cam) > 14.0 || dawn.w > 0.99) q = vec3(0.0, -500.0, 0.0); VERTEX = (inverse(MODEL_MATRIX) * vec4(q, 1.0)).xyz;
}
void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 1.5, 1.0 - UV.y); float a = 0.0;
	for (int i = 0; i < 4; i++) { vec2 h = hash22(id + float(i) * 3.7); float vy = 0.52 + 1.45 * h.y; vec2 q = vec2((h.x - 0.5) * 1.32 * age, vy * age * (1.0 - 1.05 * age)); a += 1.0 - smoothstep(0.01, 0.062, length((p - q) * vec2(1.0, 0.72))); }
	// A short low crown at impact, followed by the separate ballistic droplets.
	float edge = length(vec2(p.x, p.y * 3.8));
	a += (1.0 - smoothstep(0.02, 0.095, abs(edge - age * 0.6))) * (1.0 - age);
	ALBEDO = vec3(0.8, 0.9, 1.0) * lum * min(a, 1.0) * (1.0 - age);
}
