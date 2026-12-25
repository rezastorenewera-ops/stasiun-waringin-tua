shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 colour : source_color = vec3(1.0); uniform float energy = 1.0;
void fragment() { float f = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0); ALBEDO = colour * energy * mix(0.55, 1.0, f); }
