shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#define CLOTH
#define SCANNED
#include "res://shaders/character.gdshaderinc"
