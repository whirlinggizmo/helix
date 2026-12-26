// Gyre's shadows, for a fragment stage, cribbed from helix-raylib's shadows.glsl: how much of each light reaches a point
// past the shadows' casters, read from the frame's shadow map. Included before pbr.glsl, which multiplies each light's irradiance by it.
//
// The casting lights' maps are layers of shadowMap, one size. A light that casts has its caster's index in the light table
// (lights.glsl). The table has GYRE_CASTER_TEXELS for each caster, from texel lightSlices.w on:
//
// - four rows, the view and projection of a square's or a cone's layer. A point light's faces don't have rows: each is worked out from
//   the light's place and range, as ShadowPasses fits them;
// - its first layer (x), its kind (y: 0 a directional light's square around the camera's target, 1 a spot light's cone, 2 a point light's
//   six faces, +x, -x, +y, -y, +z and -z) how much of the map a unit of the world is, a unit from the
//   light (z), and how many texels each side of a point its shadow is blended over (w: 0, 1 or 2);
// - its light's place and range, or the direction toward a directional light and 0.
//
// The bias is in the map's texels at the point, not in depth units: 1 texel toward the light, and 4 more scaled by the slope. Acne is
// prevented by moving the lookup off the surface along its normal by about a texel, more edge-on. A point is looked up through the
// comparison sampler over a grid of points, 3 by 3 by default (GraphicsSettings.shadowFilter). The lights that reach a pixel aren't its neighbours', so the lookups state their gradients
// (zero, as the map has one level): a lookup that derives them in a branch the pixel decides is undefined. A directional light's shadow
// fades over the square's last tenth, a spot or point light's over its range's last tenth.
#ifndef GYRE_SHADOWS_GLSL
#define GYRE_SHADOWS_GLSL
#include "lights.glsl"

// A caster's texels, as SceneLights.CASTER_TEXELS.
#define GYRE_CASTER_TEXELS 6
// The most lights casting, as ShadowPasses.MOST_CASTERS: 4 at most, as a uint contains as many shadows.
#define GYRE_SHADOW_CASTERS 4

uniform highp sampler2DArrayShadow shadowMap;

// A spot or point light's near plane, as a share of its range.
const float GYRE_SHADOW_NEAR = 1.0 / 512.0;
// The biases, in the map's texels: the constant toward the light, the slope's, and the normal's offset.
const float GYRE_SHADOW_BIAS = 1.0;
const float GYRE_SHADOW_SLOPE_BIAS = 4.0;
const float GYRE_SHADOW_NORMAL_OFFSET = 1.0;

// The map's comparisons at a point of a layer, those of its four nearest texels, blended.
float gyreShadowTap(vec2 at, float layer, float depth) {
    return textureGrad(shadowMap, vec4(at, layer, depth), vec2(0.0), vec2(0.0));
}

// The map's comparisons at a point of a layer (x and y across it, z its depth, 0 to 1), averaged over a grid of points a texel apart, a
// count of texels each side: 1, 3 by 3 or 5 by 5 points. A lookup blends two texels a way by its place between them, and the grid's
// sum weighs the texels of a row 1 - f, 1, ... 1, f, so 4 lookups placed by those weights have the 3 by 3 points' sum, and 9 the 5 by 5's.
float gyreShadowGrid(vec3 at, float layer, float width, float side) {
    if (side < 0.5)
        return gyreShadowTap(at.xy, layer, at.z);
    vec2 texels = at.xy * width - 0.5, base = floor(texels), f = texels - base;
    // The first and last lookups' weights and places, across and up.
    vec2 firstWeight = 2.0 - f, lastWeight = 1.0 + f;
    vec2 first = (base - side + 1.0 / firstWeight + 0.5) / width, last = (base + side + f / lastWeight + 0.5) / width;
    float sum = firstWeight.x * firstWeight.y * gyreShadowTap(first, layer, at.z)
        + lastWeight.x * firstWeight.y * gyreShadowTap(vec2(last.x, first.y), layer, at.z)
        + firstWeight.x * lastWeight.y * gyreShadowTap(vec2(first.x, last.y), layer, at.z)
        + lastWeight.x * lastWeight.y * gyreShadowTap(last, layer, at.z);
    if (side < 1.5)
        return sum / 9.0;
    // The middle lookups, between the row's two middle texels.
    vec2 middle = (base + 1.0) / width;
    sum += 2.0 * (firstWeight.x * gyreShadowTap(vec2(first.x, middle.y), layer, at.z) + lastWeight.x * gyreShadowTap(vec2(last.x, middle.y), layer, at.z)
        + firstWeight.y * gyreShadowTap(vec2(middle.x, first.y), layer, at.z) + lastWeight.y * gyreShadowTap(vec2(middle.x, last.y), layer, at.z)
        + 2.0 * gyreShadowTap(middle, layer, at.z));
    return sum / 25.0;
}

// How much of a caster's light reaches a point in the world with a normal, normalized: 0 in full shadow, 1 in full light, and 1 for a
// surface turned away from the light, which isn't lit by it.
float gyreShadow(int index, vec3 position, vec3 n) {
    int rows = int(lightSlices.w) + index * GYRE_CASTER_TEXELS;
    vec4 place = gyreLightTexel(rows + 5);
    vec3 toLight = place.w > 0.0 ? normalize(place.xyz - position) : place.xyz;
    if (dot(n, toLight) <= 0.0)
        return 1.0;
    vec4 caster = gyreLightTexel(rows + 4);
    bool faces = caster.y > 1.5;
    vec3 d = position - place.xyz, a = abs(d);
    // The point's depth from the light, 1 for a square, and how near it is to the edge of what the map covers.
    float w = max(a.x, max(a.y, a.z)), edge = w / place.w;
    if (!faces) {
        vec4 p = vec4(position, 1.0);
        w = dot(gyreLightTexel(rows + 3), p);
        vec2 across = abs(vec2(dot(gyreLightTexel(rows), p), dot(gyreLightTexel(rows + 1), p))) / max(w, 1e-6);
        edge = max(caster.y > 0.5 ? w / place.w : 0.0, max(across.x, across.y));
    }
    if (w <= 0.0 || edge >= 1.0)
        return 1.0;
    float width = float(textureSize(shadowMap, 0).x);
    // A texel's width in the world at the point.
    float texel = 2.0 * max(w, 1e-6) / (width * caster.z);
    float cosine = clamp(dot(n, toLight), -1.0, 1.0);
    float sine = sqrt(max(1.0 - cosine * cosine, 0.0));
    float slope = min(sine / max(abs(cosine), 1e-3), 3.0);
    // The lookup moved off the surface, further for a wider filter.
    texel *= max(caster.w, 1.0);
    vec3 moved = position + n * (GYRE_SHADOW_NORMAL_OFFSET * texel * (1.0 + sine))
        + toLight * (texel * (GYRE_SHADOW_BIAS + GYRE_SHADOW_SLOPE_BIAS * slope));
    // The moved point in the map, -1 to 1.
    vec3 at;
    float layer = caster.x;
    if (faces) {
        // The face the point is seen through, and the point in its view: the views ShadowPasses.fitFaces looks along each axis with (up is
        // -y, and for the y faces z, signed as the axis), a quarter turn wide, from GYRE_SHADOW_NEAR of the range out to the range.
        vec3 m = moved - place.xyz, v;
        if (a.x >= a.y && a.x >= a.z) {
            float s = d.x >= 0.0 ? 1.0 : -1.0;
            v = vec3(-s * m.z, -m.y, s * m.x);
            layer += 0.5 - 0.5 * s;
        } else if (a.y >= a.z) {
            float s = d.y >= 0.0 ? 1.0 : -1.0;
            v = vec3(m.x, s * m.z, s * m.y);
            layer += 2.5 - 0.5 * s;
        } else {
            float s = d.z >= 0.0 ? 1.0 : -1.0;
            v = vec3(s * m.x, -m.y, s * m.z);
            layer += 4.5 - 0.5 * s;
        }
        float ahead = max(v.z, 1e-6);
        at = vec3(v.xy * caster.z / ahead, (1.0 + GYRE_SHADOW_NEAR - 2.0 * GYRE_SHADOW_NEAR * place.w / ahead) / (1.0 - GYRE_SHADOW_NEAR));
    } else {
        vec4 p = vec4(moved, 1.0);
        at = vec3(dot(gyreLightTexel(rows), p), dot(gyreLightTexel(rows + 1), p), dot(gyreLightTexel(rows + 2), p))
            / max(dot(gyreLightTexel(rows + 3), p), 1e-6);
    }
    if (at.z >= 1.0)
        return 1.0;
    return mix(gyreShadowGrid(at * 0.5 + 0.5, layer, width, caster.w), 1.0, smoothstep(0.9, 1.0, edge));
}

// How much of the casting light in a pixel's place of the four reaches its point, in the place's 8 bits.
uint gyreShadowIn(uint casters, int bits, vec3 position, vec3 n) {
    int caster = int(casters >> bits & 255u);
    return caster == 0 ? 0u : uint(gyreShadow(caster - 1, position, n) * 255.0 + 0.5) << bits;
}

// How much of each casting light a pixel's list contains reaches its point, the sun first, then the other
// directional ones, then in the list's order: 8 bits
// each, the first the lowest, as many as GYRE_SHADOW_CASTERS.
//
// The loop finds the casters alone, and their maps are looked up after it, one by one: a shadow map looked up in a loop slows every lit
// pixel of an Intel UHD 630 by half, those without a casting light too. The count ends the loop by a break: a condition of two
// tests here crashes that GPU's Direct3D driver.
uint gyreShadows(ivec2 list, vec3 position, vec3 n) {
    uint casters = uint(sunDirection.w + 0.5);
    int directional = int(lightCounts.x), points = int(lightCounts.y), count = casters == 0u ? 0 : 1;
    for (int i = -directional; i < list.y; i++) {
        int index = i < 0 ? i + directional : gyreLightEntry(list.x + i);
        if (index >= points)
            break;
        uint caster = uint(gyreLightTexel(index * GYRE_LIGHT_TEXELS + 2).w + 0.5) >> 2;
        if (caster == 0u)
            continue;
        casters |= caster << (count * 8);
        count++;
        if (count == GYRE_SHADOW_CASTERS)
            break;
    }
    if (casters == 0u)
        return 0u;
    uint shadows = gyreShadowIn(casters, 0, position, n);
    if (casters > 255u)
        shadows |= gyreShadowIn(casters, 8, position, n) | gyreShadowIn(casters, 16, position, n) | gyreShadowIn(casters, 24, position, n);
    return shadows;
}

#define GYRE_LIGHT_SHADOWS(list, position, normal) gyreShadows(list, position, normal)

#endif
