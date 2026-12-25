shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#define CLOTH
#define UVMAP
#include "res://shaders/character.gdshaderinc"
