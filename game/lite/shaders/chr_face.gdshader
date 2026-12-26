shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
#define TEXTURED
#define CLOTH_MAPS
#define SOFT 0.72      // light travels through skin
#include "res://lite/shaders/character.gdshaderinc"
