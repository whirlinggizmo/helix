#version 330
// Gyre's lit surfaces whose material has more textures than its base color's (lit_main.glsl, maps.glsl), each light's irradiance through
// its shadows (shadows.glsl), once a light casts shadows.
#define GYRE_MAPPED
#include "shadows.glsl"
#include "lit_main.glsl"
