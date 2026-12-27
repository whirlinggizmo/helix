// Gyre's lit surfaces' fragment stage, for lit.frag and lit_shadowed.frag: the texel decoded from sRGB, times the vertex's color with
// the tint and the material's color (surfaceColor, linear), shaded by pbr.glsl with the material's metallic and rough values
// (surfaceMaterial's x and y) and its emission (surfaceEmissive, linear). Its alpha is the texel's times the vertex's, the tint's and
// the material's, which an opaque pipeline ignores. A mesh without normals is lit by its triangles' flat normals. With GYRE_MAPPED the
// material's other textures are read too (maps.glsl). After decals.glsl, the draw's decals are laid on the surface before it is shaded.
#include "pbr.glsl"
#ifdef GYRE_MAPPED
#include "maps.glsl"
#endif
in vec3 fragPosition;
in vec3 fragNormal;
in vec2 fragTexCoord;
in vec4 fragColor;
out vec4 finalColor;
uniform sampler2D surfaceTexture;
uniform vec4 surfaceColor;
uniform vec4 surfaceEmissive;
uniform vec4 surfaceMaterial;
void main() {
    vec4 texel = texture(surfaceTexture, fragTexCoord);
    vec3 base = gyreDecodeSrgb(texel.rgb) * fragColor.rgb * surfaceColor.rgb;
    vec3 n = fragNormal;
    if (dot(n, n) < 1e-12)
        n = cross(dFdx(fragPosition), dFdy(fragPosition));
    n = normalize(n);
    float metallic = surfaceMaterial.x, roughness = surfaceMaterial.y, occlusion = 1.0;
#ifdef GYRE_MAPPED
    vec3 values = texture(surfaceMetallicRoughness, fragTexCoord).rgb;
    metallic *= values.b;
    roughness *= values.g;
    n = gyreMapNormal(n, fragPosition, fragTexCoord, surfaceMaterial.z);
    occlusion = mix(1.0, texture(surfaceOcclusion, fragTexCoord).r, surfaceMaterial.w);
#endif
    vec3 emissive = surfaceEmissive.rgb;
#ifdef GYRE_MAPPED
    // Read by a material that emits alone, as most don't.
    if (emissive.r + emissive.g + emissive.b > 0.0)
        emissive *= gyreDecodeSrgb(texture(surfaceEmission, fragTexCoord).rgb);
#endif
#ifdef GYRE_DECALS_GLSL
    gyreLayDecals(base, metallic, roughness, emissive, n, fragPosition, fragNormal);
#endif
    finalColor = gyreShade(base, metallic, roughness, occlusion, emissive, fragPosition, n, texel.a * fragColor.a * surfaceColor.a);
}
