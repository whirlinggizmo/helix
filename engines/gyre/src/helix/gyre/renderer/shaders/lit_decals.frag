#version 330
// Gyre's lit surfaces with decals laid on them (lit_main.glsl, decals.glsl), whether or not the material has more textures than its base
// color's and a light casts shadows.
#define GYRE_MAPPED
#include "shadows.glsl"
#include "decals.glsl"
#include "lit_main.glsl"
