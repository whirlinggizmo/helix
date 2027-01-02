// Gyre's shadows, for a fragment stage, cribbed from helix-raylib's shadows.glsl: how much of each light reaches a point
// past the shadows' casters, read from the frame's shadow map. Included before pbr.glsl, which multiplies each light's irradiance by it.
//
// The casting lights' maps are layers of shadowMap, one size. A light that casts has its caster's index in the light table
// (lights.glsl). The table has GYRE_CASTER_TEXELS for each caster, from texel lightSlices.w on:
//
// A point light's six faces, +x, -x, +y, -y, +z and -z, share its layer, each a third of it wide and high, three beside each other
// in two rows from the bottom.
//
// - four rows, the view and projection of a square's or a cone's layer. A point light's faces don't have rows: each is worked out from
//   the light's place and range, as ShadowPasses fits them;
// - its layer of the map (x), its kind times 4 plus its filter (y, whole: the kind 0 a directional light's square around the camera's target, 1 a
//   spot light's cone, 2 a point light's six faces; the filter how many texels each side of a point its shadow is blended over, 0, 1 or
//   2; its fraction a spot light's cone's cosine squared), how much of the map a unit of the world is, a unit from the light (z), and its shadows' strength (w);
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
// The most lights whose shadows are looked up at a point: 8 at most, as a uvec2 contains as many.
#define GYRE_SHADOW_CASTERS 8

uniform highp sampler2DArrayShadow shadowMap;

#ifdef GYRE_FEW_SHADOWS
// While 4 lights or fewer cast (ShadowPasses.FEW_CASTERS), the lit programs are these, a third of the others' size. An Intel UHD 630 runs
// each pixel slower for all the code a shader has, run or not, and reads a texel of the table, or a uniform at an index it computes,
// slowly. So these have 4 lookups alone, and the casters' rows are uniforms, each read at an index the compiler knows, then the map's width.
// With GYRE_ONE_SHADOW they are the programs while 1 light casts, whose shadow pbr.glsl looks up after the lights.
#ifdef GYRE_ONE_SHADOW
#define GYRE_SHADOW_FEW 1
#else
#define GYRE_SHADOW_FEW 4
#endif
uniform vec4 gyreCasters[GYRE_SHADOW_FEW * GYRE_CASTER_TEXELS + 1];
#define GYRE_CASTER_ROW(index, k) gyreCasters[(index) * GYRE_CASTER_TEXELS + (k)]
#define GYRE_SHADOW_WIDTH gyreCasters[GYRE_SHADOW_FEW * GYRE_CASTER_TEXELS].x
#else
#define GYRE_CASTER_ROW(index, k) gyreLightTexel(int(lightSlices.w) + (index) * GYRE_CASTER_TEXELS + (k))
#define GYRE_SHADOW_WIDTH float(textureSize(shadowMap, 0).x)
#endif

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
// surface the light doesn't light: one turned away from it, past its range or outside its cone.
float gyreShadow(int index, vec3 position, vec3 n) {
    vec4 place = GYRE_CASTER_ROW(index, 5);
    bool directional = place.w <= 0.0;
    vec3 d = position - place.xyz;
    float d2 = dot(d, d);
    if (!directional && d2 >= place.w * place.w)
        return 1.0;
    vec3 toLight = directional ? place.xyz : -d * inversesqrt(max(d2, 1e-12));
    float cosine = dot(n, toLight);
    if (cosine <= 0.0)
        return 1.0;
    vec4 caster = GYRE_CASTER_ROW(index, 4);
    int code = int(caster.y), kind = code >> 2;
    float side = float(code & 3);
    // The point's depth from the light, 1 for a square, how near it is to the edge of what the map covers, and the point in the map's clip
    // space across and up. The rows are read once, as a moved point's place is the point's plus the move's.
    float w = 1.0, edge;
    vec4 row0 = vec4(0.0), row1 = vec4(0.0), row3 = vec4(0.0);
    vec4 p = vec4(position, 1.0);
    if (kind == 2) {
        vec3 a = abs(d);
        w = max(a.x, max(a.y, a.z));
        edge = w / place.w;
    } else if (kind == 1) {
        row3 = GYRE_CASTER_ROW(index, 3);
        w = dot(row3, p);
        // Outside the cone, by its cosine squared.
        if (w <= 0.0 || w * w < fract(caster.y) * d2)
            return 1.0;
        edge = w / place.w;
    } else {
        row0 = GYRE_CASTER_ROW(index, 0);
        row1 = GYRE_CASTER_ROW(index, 1);
        edge = max(abs(dot(row0, p)), abs(dot(row1, p)));
    }
    if (edge >= 1.0)
        return 1.0;
    float width = GYRE_SHADOW_WIDTH;
    // A texel's width in the world at the point.
    float texel = 2.0 * max(w, 1e-6) / (width * caster.z);
    float sine = sqrt(max(1.0 - cosine * cosine, 0.0));
    float slope = min(sine / max(cosine, 1e-3), 3.0);
    // The lookup moved off the surface, further for a wider filter.
    texel *= max(side, 1.0);
    vec3 offset = n * (GYRE_SHADOW_NORMAL_OFFSET * texel * (1.0 + sine))
        + toLight * (texel * (GYRE_SHADOW_BIAS + GYRE_SHADOW_SLOPE_BIAS * slope));
    // The moved point in the map, 0 to 1.
    vec3 at;
    float ahead;
    if (kind == 2) {
        // The face the moved point is seen through, and the point in its view: the views ShadowPasses.fitFaces looks along each axis with (up is
        // -y, and for the y faces z, signed as the axis), a quarter turn wide.
        vec3 m = d + offset, b = abs(m), v;
        float face;
        if (b.x >= b.y && b.x >= b.z) {
            float s = m.x >= 0.0 ? 1.0 : -1.0;
            v = vec3(-s * m.z, -m.y, s * m.x);
            face = 0.5 - 0.5 * s;
        } else if (b.y >= b.z) {
            float s = m.y >= 0.0 ? 1.0 : -1.0;
            v = vec3(m.x, s * m.z, s * m.y);
            face = 2.5 - 0.5 * s;
        } else {
            float s = m.z >= 0.0 ? 1.0 : -1.0;
            v = vec3(s * m.x, -m.y, s * m.z);
            face = 4.5 - 0.5 * s;
        }
        ahead = max(v.z, 1e-6);
        float row = face > 2.5 ? 1.0 : 0.0;
        // The faces are whole texels wide.
        vec2 middle = (vec2(face - 3.0 * row, row) + 0.5) * floor(width / 3.0) / width;
        at.xy = middle + 0.5 * v.xy * caster.z / ahead;
    } else {
        if (kind == 1) {
            row0 = GYRE_CASTER_ROW(index, 0);
            row1 = GYRE_CASTER_ROW(index, 1);
        }
        p.xyz += offset;
        ahead = kind == 1 ? max(dot(row3, p), 1e-6) : 1.0;
        at.xy = 0.5 + 0.5 * vec2(dot(row0, p), dot(row1, p)) / ahead;
    }
    // A spot light's and a point light's views are from GYRE_SHADOW_NEAR of the range out to the range.
    at.z = kind == 0 ? 0.5 + 0.5 * dot(GYRE_CASTER_ROW(index, 2), p)
        : 0.5 + 0.5 * (1.0 + GYRE_SHADOW_NEAR - 2.0 * GYRE_SHADOW_NEAR * place.w / ahead) / (1.0 - GYRE_SHADOW_NEAR);
    if (at.z >= 1.0)
        return 1.0;
    float lit = mix(gyreShadowGrid(at, caster.x, width, side), 1.0, smoothstep(0.9, 1.0, edge));
    return mix(1.0, lit, caster.w);
}

// How much of the lights of a point's casters reaches it: each caster's place among those looked up, 4 bits, 15 for one that isn't, and
// those shadows, 8 bits each, 0 in full shadow to 255 in full light.
#ifndef GYRE_ONE_SHADOW
struct GyreShadows {
    uvec2 places;
    uvec2 lit;
};

// How much of a caster's light reaches the point, 0 to 1, by the caster's index.
float gyreShadowOf(GyreShadows shadows, int caster) {
    int place = int((caster < 8 ? shadows.places.x : shadows.places.y) >> ((caster & 7) * 4) & 15u);
    if (place == 15)
        return 1.0;
    return float((place < 4 ? shadows.lit.x : shadows.lit.y) >> ((place & 3) * 8) & 255u) / 255.0;
}

// How much of a caster's light reaches a point, in 8 bits from a bit on, by the caster's index.
uint gyreShadowAt(int caster, int bits, vec3 position, vec3 n) {
    return uint(gyreShadow(caster, position, n) * 255.0 + 0.5) << bits;
}

#ifdef GYRE_FEW_SHADOWS
// The shadows of a point's casters, each looked up whether or not its light reaches the point: a lookup that doesn't ends early.
GyreShadows gyreShadows(ivec2 list, vec3 position, vec3 n) {
    GyreShadows shadows;
    shadows.places = uvec2(0x76543210u, 0xffffffffu);
    shadows.lit = uvec2(0xffffffffu);
    int count = int(lightSlices.z * 16.0) & 15;
    if (count > 0)
        shadows.lit.x = 0xffffff00u | gyreShadowAt(0, 0, position, n);
    if (count > 1)
        shadows.lit.x &= 0xffff00ffu | gyreShadowAt(1, 8, position, n);
    if (count > 2)
        shadows.lit.x &= 0xff00ffffu | gyreShadowAt(2, 16, position, n);
    if (count > 3)
        shadows.lit.x &= 0x00ffffffu | gyreShadowAt(3, 24, position, n);
    return shadows;
}
#else
// The weight a casting light must be above for its shadow to be looked up at a point: 0 where as many reach it as are looked up, or fewer,
// and otherwise the strongest's that is left out, so those looked up are the strongest there.
float gyreLeastWeight(ivec2 list, vec3 position, int most) {
    int directional = int(lightCounts.x), points = int(lightCounts.y), reaching = 0;
    for (int i = -directional; i < list.y; i++) {
        int index = i < 0 ? i + directional : gyreLightEntry(list.x + i);
        if (index >= points)
            break;
        int code = int(gyreLightTexel(index * GYRE_LIGHT_TEXELS + 2).w + 0.5);
        if (code > 7 && !gyreLeavesOut(index, code) && gyreCasterWeight(index, code, position) > 0.0)
            reaching++;
    }
    float least = 0.0;
    // The weakest left out one at a time.
    for (int k = most; k < reaching; k++) {
        float next = 1e30;
        for (int i = -directional; i < list.y; i++) {
            int index = i < 0 ? i + directional : gyreLightEntry(list.x + i);
            if (index >= points)
                break;
            int code = int(gyreLightTexel(index * GYRE_LIGHT_TEXELS + 2).w + 0.5);
            if (code < 8 || gyreLeavesOut(index, code))
                continue;
            float weight = gyreCasterWeight(index, code, position);
            if (weight > least)
                next = min(next, weight);
        }
        least = next;
    }
    return least;
}

// The shadows of a point's casters. While 8 lights or fewer cast (lightSlices.z under 2), each one's is looked up, whether or not its light
// reaches the point, as finding those that do costs more than a lookup that ends early. Otherwise the strongest 8 the point's list
// contains are found first, the sun among them.
//
// The loop finds the casters alone, and their maps are looked up after it, one by one: a shadow map looked up in a loop slows every lit
// pixel of an Intel UHD 630 by half, those without a casting light too. The count ends the loop by a break: a condition of two
// tests here crashes that GPU's Direct3D driver.
GyreShadows gyreShadows(ivec2 list, vec3 position, vec3 n) {
    GyreShadows shadows;
    // The casters looked up, their indices 4 bits each, and how many.
    uint looked = 0x76543210u;
    int count = int(lightSlices.z * 16.0) & 15;
    shadows.places = uvec2(0x76543210u, 0xffffffffu);
    shadows.lit = uvec2(0xffffffffu);
    if (lightSlices.z > 1.5) {
        shadows.places = uvec2(0xffffffffu);
        looked = 0u;
        count = 0;
        int sun = int(sunDirection.w + 0.5) - 1;
        if (sun >= 0) {
            looked = uint(sun);
            shadows.places = sun < 8 ? uvec2(~(15u << (sun * 4)), 0xffffffffu) : uvec2(0xffffffffu, ~(15u << ((sun - 8) * 4)));
            count = 1;
        }
        int directional = int(lightCounts.x), points = int(lightCounts.y);
        float least = gyreLeastWeight(list, position, GYRE_SHADOW_CASTERS - count);
        for (int i = -directional; i < list.y; i++) {
            int index = i < 0 ? i + directional : gyreLightEntry(list.x + i);
            if (index >= points)
                break;
            int code = int(gyreLightTexel(index * GYRE_LIGHT_TEXELS + 2).w + 0.5);
            if (code < 8 || gyreLeavesOut(index, code) || gyreCasterWeight(index, code, position) <= least)
                continue;
            int caster = (code >> 3) - 1;
            looked |= uint(caster) << (count * 4);
            // The caster's 4 bits, all set, set to its place.
            uint cleared = ~(uint(15 - count) << ((caster & 7) * 4));
            shadows.places &= caster < 8 ? uvec2(cleared, 0xffffffffu) : uvec2(0xffffffffu, cleared);
            count++;
            if (count == GYRE_SHADOW_CASTERS)
                break;
        }
    }
    if (count == 0)
        return shadows;
    shadows.lit.x = 0xffffff00u | gyreShadowAt(int(looked & 15u), 0, position, n);
    if (count > 1)
        shadows.lit.x &= 0xffff00ffu | gyreShadowAt(int(looked >> 4 & 15u), 8, position, n);
    if (count > 2)
        shadows.lit.x &= 0xff00ffffu | gyreShadowAt(int(looked >> 8 & 15u), 16, position, n);
    if (count > 3)
        shadows.lit.x &= 0x00ffffffu | gyreShadowAt(int(looked >> 12 & 15u), 24, position, n);
    if (count > 4) {
        shadows.lit.y = 0xffffff00u | gyreShadowAt(int(looked >> 16 & 15u), 0, position, n);
        if (count > 5)
            shadows.lit.y &= 0xffff00ffu | gyreShadowAt(int(looked >> 20 & 15u), 8, position, n);
        if (count > 6)
            shadows.lit.y &= 0xff00ffffu | gyreShadowAt(int(looked >> 24 & 15u), 16, position, n);
        if (count > 7)
            shadows.lit.y &= 0x00ffffffu | gyreShadowAt(int(looked >> 28 & 15u), 24, position, n);
    }
    return shadows;
}
#endif

#define GYRE_LIGHT_SHADOWS(list, position, normal) gyreShadows(list, position, normal)
#endif

#endif
