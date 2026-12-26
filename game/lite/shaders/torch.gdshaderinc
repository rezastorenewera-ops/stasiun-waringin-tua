// The flashlight: the film's cone, fall-off and lens pattern, with its own small shadow map
uniform sampler2D torch_map : filter_nearest, repeat_disable;       // distance along the beam / TORCH_FAR, in two bytes
uniform sampler2D cookie : filter_linear_mipmap, repeat_disable;
// the renderer keeps the map in ten bits a colour, so the coarse part is rounded back to the step it was written as
float near_(vec2 p) { vec2 t = textureLod(torch_map, p, 0.0).rg; return (floor(t.r * 255.0 + 0.5) + t.g) / 255.0; }
float torch_open(vec2 uv, float d) {      // four comparisons, blended
	vec2 n = vec2(textureSize(torch_map, 0)); vec2 p = uv * n - 0.5; vec2 f = fract(p); vec2 b = (floor(p) + 0.5) / n; vec2 s = 1.0 / n;
	vec4 z = vec4(near_(b), near_(b + vec2(s.x, 0.0)), near_(b + vec2(0.0, s.y)), near_(b + s));
	vec4 o = step(vec4(d), z); return mix(mix(o.x, o.y, f.x), mix(o.z, o.w, f.x), f.y);
}
// light arriving (times cosine), and the direction it comes from
vec3 torch_light(vec3 wp, vec3 n, out vec3 l) {
	vec3 d = wp - torch_at; float len = length(d); l = -d / max(len, 1e-3); float c = dot(d, torch_dir) / max(len, 1e-3); if (torch_state.x < 0.002 || c < 0.892) return vec3(0.0);
	vec4 q = torch_mat * vec4(wp, 1.0); vec2 uv = q.xy / max(q.w, 1e-3) * 0.5 + 0.5; float nl = dot(n, l);
	float rim = max((1.0 - c) / (1.0 - 0.8910065), 1e-4); float nd = len / 45.0; nd *= nd; nd = max(1.0 - nd * nd, 0.0); float a = nd * nd * pow(max(len, 0.05), -1.45) * max(1.0 - pow(rim, 2.857), 0.0);
	if (nl <= 0.0) return vec3(0.0);
	return torch_beam.rgb * lin(texture(cookie, vec2(uv.x, 1.0 - uv.y)).rgb) * a * nl * torch_open(vec2(uv.x, 1.0 - uv.y), (dot(d, torch_dir) - 0.020 - 0.010 * len * (1.0 - nl)) / TORCH_FAR);
}
// what the lit spot throws back; in a room (1) the walls pass a little of it on to everything, also to what faces away
vec3 bounce_light(vec3 wp, vec3 n, float room) {
	vec3 d = torch_bounce.xyz - wp; float r2 = dot(d, d); float k = max(1.0 - r2 / 49.0, 0.0);
	return vec3(1.0, 0.86, 0.70) * torch_bounce.w * (k * k * max(dot(n, d) / sqrt(r2 + 1e-4), 0.0) / (0.25 + pow(r2, 0.65)) + (0.006 + 0.030 * room) * (0.75 + 0.25 * n.y) / (1.0 + r2 * 0.018));
}
