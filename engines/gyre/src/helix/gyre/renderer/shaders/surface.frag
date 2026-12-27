#version 330
// Gyre's surface shaders' fragment stage, compiled by Material3d.compileSurface for each of a surface shader's programs around the
// application's file, placed at the marker line below. The material's surface is read (surface.glsl), changed by the file's surface
// function, then drawn: with GYRE_LIT shaded by pbr.glsl under the lights reaching the pixel (with GYRE_RECEIVES_SHADOWS through their shadows,
// shadows.glsl, and with GYRE_DECALS after the draw's decals are laid on it, decals.glsl), tone mapped and encoded to sRGB; without it at its color plus its emission, encoded to sRGB; with GYRE_SHADOW_PASS into a
// shadow map, its depth alone, so a discard in the surface function cuts its shadow too (a file that discards or moves a
// vertex alone is compiled so: the others' surfaces cast through Gyre's own casters). The file's vertex function is compiled here
// too and never called: the vertex stage's names are made harmless around the file. A file with instance uniforms defines
// GYRE_INSTANCE_VALUES, which assigns them from the values the vertex stage passes on before its surface function.
#ifdef GYRE_RECEIVES_SHADOWS
#include <helix/gyre/renderer/shaders/shadows.glsl>
#endif
#ifdef GYRE_DECALS
#include <helix/gyre/renderer/shaders/decals.glsl>
#endif
#ifdef GYRE_LIT
#include <helix/gyre/renderer/shaders/pbr.glsl>
#elif !defined(GYRE_SHADOW_PASS)
#include <helix/gyre/renderer/shaders/output.glsl>
#endif
#include <helix/gyre/renderer/shaders/surface.glsl>
out vec4 finalColor;
#ifdef GYRE_SHADOW_PASS
// The color of the outlines' mask (Outlines). A shadow map doesn't have a color to write.
uniform vec4 gyreMask;
#endif
#define gl_VertexID 0
#define gl_InstanceID 0
// gyre: the surface file
#undef gl_VertexID
#undef gl_InstanceID
#ifdef GYRE_INSTANCE_VALUES
flat in vec4 fragInstanceValues;
#endif
void main() {
#ifdef GYRE_INSTANCE_VALUES
    GYRE_INSTANCE_VALUES(fragInstanceValues)
#endif
    Surface s = gyreReadSurface();
    surface(s);
#if defined(GYRE_LIT)
    s.normal = normalize(s.normal);
#ifdef GYRE_DECALS
    gyreLayDecals(s.albedo, s.metallic, s.roughness, s.emissive, s.normal, s.worldPosition, fragNormal);
#endif
    finalColor = gyreShade(s.albedo, s.metallic, s.roughness, s.occlusion, s.emissive, s.worldPosition, s.normal, s.alpha);
#elif !defined(GYRE_SHADOW_PASS)
    vec3 light = s.albedo + s.emissive;
    finalColor = gyreWrite(gyreEncodeSrgb(clamp(light, 0.0, 1.0)), light, s.alpha);
#else
    finalColor = gyreMask;
#endif
}
