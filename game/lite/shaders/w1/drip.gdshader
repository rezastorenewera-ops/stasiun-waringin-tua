// written by tools/build_dunia.gd from ../drip.gdshader
shader_type spatial;
#define WORLD 1
// drops that gather on the roof edge and let go
render_mode unshaded, fog_disabled, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://lite/shaders/common.gdshaderinc"
varying float lum;
void vertex() {
	float per = 0.55 + 1.9 * INSTANCE_CUSTOM.x; float t = mod(scene_time + INSTANCE_CUSTOM.y * per, per); vec3 c = MODEL_MATRIX[3].xyz, cam = INV_VIEW_MATRIX[3].xyz; float y = c.y - 4.905 * t * t, tb = max(t - 0.014, 0.0), yb = max(c.y - 4.905 * tb * tb, y + 0.004); vec3 s = normalize(cross(vec3(0.0, 1.0, 0.0), c - cam)); float dist = distance(c, cam), w = max(0.0012, dist * 0.0006);
	vec3 l = vec3(c.x, y, c.z) - torch_at; float d = length(l); lum = clamp(0.0012 / w, 0.0, 1.0) * smoothstep(1.0, 3.0, dist) * (0.26 + 0.9 * smoothstep(0.86, 0.97, dot(l / max(d, 0.01), torch_dir)) / (1.0 + d * d * 0.35) * torch_state.x);
	vec3 q = vec3(c.x, mix(y, yb, VERTEX.y + 0.5), c.z) + s * VERTEX.x * 2.0 * w; if (y < 0.0 || dawn.w > 0.99) q = vec3(0.0, -500.0, 0.0); VERTEX = (inverse(MODEL_MATRIX) * vec4(q, 1.0)).xyz;
}
void fragment() { float e = 1.0 - abs(UV.x * 2.0 - 1.0); e *= smoothstep(0.0,0.66,UV.y); ALBEDO = vec3(0.85, 0.92, 1.0) * lum * e; }
