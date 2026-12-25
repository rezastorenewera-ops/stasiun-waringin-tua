shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float grain = 0.030; uniform float vignette = 0.36; uniform float aberration = 0.0005; uniform float seed = 0.0;
float h(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
void fragment() {
	vec2 c = SCREEN_UV - 0.5; float r2 = dot(c * vec2(1.0, 0.5625) * 1.75, c * vec2(1.0, 0.5625) * 1.75);
	vec3 x = vec3(texture(screen, 0.5 + c * (1.0 + aberration * r2 * 4.0)).r, texture(screen, SCREEN_UV).g, texture(screen, 0.5 + c * (1.0 - aberration * r2 * 4.0)).b);
	float l = dot(x, vec3(0.2126, 0.7152, 0.0722));
	x = mix(vec3(l), x, 0.93);                                                                 // a touch less chroma
	x += vec3(-0.0035, 0.0012, 0.0045) * smoothstep(0.35, 0.02, l) + vec3(0.010, 0.002, -0.010) * smoothstep(0.35, 0.95, l);   // cool shadows, warm lights
	x = mix(x, smoothstep(vec3(0.0), vec3(1.0), x), 0.30);
	x *= 1.0 - vignette * smoothstep(0.12, 1.05, r2);
	x += (h(FRAGCOORD.xy + seed * 61.7) + h(FRAGCOORD.yx * 1.3 + seed * 17.3) - 1.0) * grain * (0.35 + 0.65 * smoothstep(0.75, 0.05, l)) * 0.5;
	COLOR = vec4(max(x, vec3(0.0)), 1.0);
}
