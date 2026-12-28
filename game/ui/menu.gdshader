shader_type canvas_item;
render_mode unshaded;

// Only visible in menus. A small fixed kernel keeps the contours of the
// current shot without generating a mip chain for the full mobile screen.
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform float coverage : hint_range(0.0,1.0) = 0.0;
uniform float strength : hint_range(0.0,1.0) = 1.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = vec2(SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y, 1.0) * 0.0024;
	vec3 center = textureLod(scene,uv,0.0).rgb;
	vec3 soft = (textureLod(scene,uv + d,0.0).rgb + textureLod(scene,uv - d,0.0).rgb
		+ textureLod(scene,uv + vec2(d.x,-d.y),0.0).rgb
		+ textureLod(scene,uv + vec2(-d.x,d.y),0.0).rgb) * 0.25;
	float right = smoothstep(0.32,0.88,uv.x);
	float shade = mix(0.22 + 0.49 * right,0.64,coverage);
	float edge = length((uv - 0.5) * vec2(0.93,1.20));
	shade += 0.13 * smoothstep(0.34,0.76,edge);
	// Keep the chapter title legible over wet platforms and torch glare.
	float caption = smoothstep(0.66,0.84,uv.y) * (1.0 - smoothstep(0.25,0.51,uv.x));
	shade = mix(shade,max(shade,0.65),caption);
	vec3 rgb = mix(center,soft,0.50 + right * 0.23);
	rgb = mix(rgb,vec3(dot(rgb,vec3(0.299,0.587,0.114))),0.27);
	COLOR = vec4(mix(center, rgb * (1.0 - shade),strength),1.0);
}
