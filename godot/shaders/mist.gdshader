shader_type fog;
global uniform float scene_time;
uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform float density = 0.03; uniform float height = 2.2; uniform vec2 drift = vec2(0.10, 0.045); uniform float ragged = 0.8;
void fog() {
	vec3 p = WORLD_POSITION; vec2 d = drift * scene_time;
	float n = texture(noise_tex, p.xz * 0.075 + d * 0.30 + p.y * 0.04).r * 0.6 + texture(noise_tex, vec2(p.x + p.z * 0.7, p.y * 1.6) * 0.17 + d).g * 0.4;
	float e = smoothstep(0.5, 0.38, abs(UVW.x - 0.5)) * smoothstep(0.5, 0.38, abs(UVW.z - 0.5)) * smoothstep(0.5, 0.30, abs(UVW.y - 0.5));
	DENSITY = density * e * mix(1.0, smoothstep(0.34, 0.70, n) * 1.9, ragged) * exp(-max(p.y, 0.0) / height); ALBEDO = vec3(0.86, 0.92, 1.0);
}
