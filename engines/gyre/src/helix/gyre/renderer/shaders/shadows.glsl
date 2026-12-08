// Gyre's shadows, for a fragment stage, cribbed from helix-raylib's shadows.glsl: how much of each of a draw's lights reaches a point
// past the shadows' casters, read from the frame's shadow map. Included before pbr.glsl, it multiplies each light's irradiance by it.
//
// The casting lights' maps are layers of shadowMap, one size. A light of the draw that casts has its caster's index plus 1 in
// lightCones[i].z, 0 for one that doesn't. shadowCasters[c] is a caster's first layer (x) and its kind (y: 0 a directional light's
// square around the camera's target, 1 a spot light's cone, 2 a point light's six faces, +x, -x, +y, -y, +z and -z), and
// shadowMatrices[k] the view and projection of layer k.
//
// The bias is in the map's texels at the point, not in depth units: 1 texel toward the light, and 4 more scaled by the slope. Acne is
// prevented by moving the lookup off the surface along its normal by about a texel, more edge-on. Every point is looked up through the
// comparison sampler over a 3 by 3 grid, before what decides its weight, as a lookup in a branch the point decides is undefined. A
// directional light's shadow fades over the square's last tenth, a spot or point light's over its range's last tenth.
#ifndef GYRE_SHADOWS_GLSL
#define GYRE_SHADOWS_GLSL
#include "lights.glsl"

#define GYRE_SHADOW_LAYERS 24
#define GYRE_SHADOW_CASTERS 4

uniform highp sampler2DArrayShadow shadowMap;
uniform mat4 shadowMatrices[GYRE_SHADOW_LAYERS];
uniform vec4 shadowCasters[GYRE_SHADOW_CASTERS];

// A spot or point light's near plane, as a share of its range.
const float GYRE_SHADOW_NEAR = 1.0 / 512.0;
// The biases, in the map's texels: the constant toward the light, the slope's, and the normal's offset.
const float GYRE_SHADOW_BIAS = 1.0;
const float GYRE_SHADOW_SLOPE_BIAS = 4.0;
const float GYRE_SHADOW_NORMAL_OFFSET = 1.0;

// The map's comparisons at a point of a layer (x and y across it, z its depth, 0 to 1), over a 3 by 3 grid a texel apart, each the
// comparisons of its four nearest texels, blended.
float gyreShadowGrid(vec3 at, float layer, float texel) {
    float sum = 0.0;
    for (int y = -1; y <= 1; y++)
        for (int x = -1; x <= 1; x++)
            sum += texture(shadowMap, vec4(at.xy + vec2(float(x), float(y)) * texel, layer, at.z));
    return sum / 9.0;
}

// How much of light i reaches a point in the world with a normal (not normalized): 0 in full shadow, 1 in full light, and 1 for a
// light that doesn't cast.
float gyreShadow(int i, vec3 position, vec3 normal) {
    int caster = int(lightCones[i].z + 0.5) - 1;
    if (caster < 0)
        return 1.0;
    vec4 c = shadowCasters[caster];
    int first = int(c.x + 0.5);
    int kind = int(c.y + 0.5);
    int k = 0;
    if (kind == 2) {
        vec3 d = position - lightPositions[i].xyz;
        vec3 a = abs(d);
        k = a.x >= a.y && a.x >= a.z ? (d.x >= 0.0 ? 0 : 1) : a.y >= a.z ? (d.y >= 0.0 ? 2 : 3) : (d.z >= 0.0 ? 4 : 5);
    }
    mat4 m = shadowMatrices[first + k];
    vec4 clip = m * vec4(position, 1.0);
    float w = max(clip.w, 1e-6);
    vec3 ndc = clip.xyz / w;
    float fade;
    if (kind == 0)
        fade = max(abs(ndc.x), abs(ndc.y));
    else {
        float reach = 2.0 * GYRE_SHADOW_NEAR / (1.0 + GYRE_SHADOW_NEAR - ndc.z * (1.0 - GYRE_SHADOW_NEAR));
        fade = kind == 1 ? max(reach, max(abs(ndc.x), abs(ndc.y))) : reach;
    }
    fade = clip.w <= 0.0 ? 1.0 : smoothstep(0.9, 1.0, fade);
    float width = float(textureSize(shadowMap, 0).x);
    vec3 n = normalize(normal);
    vec3 toLight = gyreLightDirection(i, position);
    // A texel's width in the world at the point: 2 over the map's width in texels, over how fast x across the map grows there.
    float texel = 2.0 * w / (width * length(vec3(m[0][0], m[1][0], m[2][0])));
    float cosine = clamp(dot(n, toLight), -1.0, 1.0);
    float sine = sqrt(max(1.0 - cosine * cosine, 0.0));
    float slope = min(sine / max(abs(cosine), 1e-3), 3.0);
    vec3 moved = position + n * (GYRE_SHADOW_NORMAL_OFFSET * texel * (1.0 + sine))
        + toLight * (texel * (GYRE_SHADOW_BIAS + GYRE_SHADOW_SLOPE_BIAS * slope));
    vec4 lookup = m * vec4(moved, 1.0);
    vec3 at = lookup.xyz / max(lookup.w, 1e-6) * 0.5 + 0.5;
    float lit = gyreShadowGrid(at, float(first + k), 1.0 / width);
    if (at.z >= 1.0)
        lit = 1.0;
    return mix(lit, 1.0, fade);
}

#define GYRE_LIGHT_SHADOW(i, position, normal) gyreShadow(i, position, normal)

#endif
