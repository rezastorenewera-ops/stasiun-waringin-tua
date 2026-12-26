// The OpenGL renderer passes every 3D picture through an approximate sRGB curve and back: values under a quarter come out up to 7/255 too dark. So the distance is kept in the part of the range that survives, in 80 coarse steps two codes apart, and the rest between 0.3 and 1.
vec3 far_out(float d) { d = clamp(d, 0.0, 0.9999) * 80.0; return vec3((85.0 + 2.0 * floor(d)) / 255.0, 0.3 + 0.7 * fract(d), 0.0); }
float far_in(vec2 t) { return (floor((t.r * 255.0 - 85.0) * 0.5 + 0.5) + clamp((t.g - 0.3) / 0.7, 0.0, 1.0)) / 80.0; }
