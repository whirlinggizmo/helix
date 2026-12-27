// Gyre's surface shaders' include, for both stages: the Surface an application's surface function changes, gyre_time(), gyre_in_shadow_pass(), and in the
// fragment stage the material's reading (gyreReadSurface, from helix-render's material.glsl): the texel decoded from sRGB, times the
// vertex's color with the tint and the material's color (surfaceColor, linear), the normal in the world (a mesh without normals lit
// by its triangles' flat normals), the material's metallic and rough values (surfaceMaterial's x and y), its emission when lit
// (surfaceEmissive, linear), its other textures when lit (maps.glsl), and where the point is. Compiled by Material3d.compileSurface around the application's file.
#ifndef GYRE_SURFACE_GLSL
#define GYRE_SURFACE_GLSL
#include "color.glsl"

struct Surface {
    vec3 albedo;
    float alpha;
    vec3 normal;
    float metallic;
    float roughness;
    float occlusion;
    vec3 emissive;
    vec3 worldPosition;
    vec3 modelPosition;
    vec2 uv;
    vec3 cameraPosition;
};

// The seconds played: the game's clock, stopped while the scene is paused.
uniform float gyreTime;

float gyre_time() {
    return gyreTime;
}

#ifdef GYRE_SHADOW_PASS
// 1 in a shadow map, 0 in the outlines' mask (Outlines), where a surface is cut as it is on the screen.
uniform float gyreShadowPass;
#endif

// Whether the surface is drawn into a shadow map rather than onto the screen, so a surface cut on the screen may cast its whole shadow.
bool gyre_in_shadow_pass() {
#ifdef GYRE_SHADOW_PASS
    return gyreShadowPass > 0.5;
#else
    return false;
#endif
}

#ifdef HELIX_FRAGMENT
in vec3 fragPosition;
in vec3 fragNormal;
in vec2 fragTexCoord;
in vec4 fragColor;
in vec3 fragModelPosition;
uniform sampler2D surfaceTexture;
uniform vec4 surfaceColor;
uniform vec4 surfaceMaterial;
#ifdef GYRE_LIT
uniform vec4 surfaceEmissive;
// Which of the material's other textures it has, 1 for each: the metallic and rough values (x), the normal map (y), the occlusion (z), the emission (w).
uniform vec4 surfaceMaps;
#include "maps.glsl"
#endif
#ifndef GYRE_LIGHTS_GLSL
uniform vec4 cameraPosition;
#endif

// The surface as the material shades it, before the application's surface function changes it.
Surface gyreReadSurface() {
    Surface s;
    vec4 texel = texture(surfaceTexture, fragTexCoord);
    s.albedo = gyreDecodeSrgb(texel.rgb) * fragColor.rgb * surfaceColor.rgb;
    s.alpha = texel.a * fragColor.a * surfaceColor.a;
    vec3 n = fragNormal;
    if (dot(n, n) < 1e-12)
        n = cross(dFdx(fragPosition), dFdy(fragPosition));
    s.normal = normalize(n);
    s.metallic = surfaceMaterial.x;
    s.roughness = surfaceMaterial.y;
    s.occlusion = 1.0;
#ifdef GYRE_LIT
    if (surfaceMaps.x > 0.5) {
        vec3 values = texture(surfaceMetallicRoughness, fragTexCoord).rgb;
        s.metallic *= values.b;
        s.roughness *= values.g;
    }
    if (surfaceMaps.y > 0.5)
        s.normal = gyreMapNormal(s.normal, fragPosition, fragTexCoord, surfaceMaterial.z);
    if (surfaceMaps.z > 0.5)
        s.occlusion = mix(1.0, texture(surfaceOcclusion, fragTexCoord).r, surfaceMaterial.w);
    s.emissive = surfaceEmissive.rgb;
    if (surfaceMaps.w > 0.5)
        s.emissive *= gyreDecodeSrgb(texture(surfaceEmission, fragTexCoord).rgb);
#else
    s.emissive = vec3(0.0);
#endif
    s.worldPosition = fragPosition;
    s.modelPosition = fragModelPosition;
    s.uv = fragTexCoord;
    s.cameraPosition = cameraPosition.xyz;
    return s;
}
#endif

#endif
