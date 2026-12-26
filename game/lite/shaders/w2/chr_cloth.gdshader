// written by tools/build_dunia.gd from ../chr_cloth.gdshader
shader_type spatial;
#define WORLD 2
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
#define TEXTURED
#define CLOTH
#define CLOTH_MAPS
#include "res://lite/shaders/character.gdshaderinc"
