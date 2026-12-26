// Gyre's lights, for a fragment stage: every light of the layer that reaches a pixel, read from the light table, the hemisphere lights
// summed, and the camera's position, written by the models' pass.
//
// The first directional light, the sun, is in uniforms, as most scenes have one and it lights every pixel: the direction toward it and its
// shadows' caster's index plus 1 (sunDirection), and its color in linear light times its intensity and its specular intensity (sunColor,
// black without one). The other lights are in the table, which isn't read while there aren't any.
//
// lightTable is a data texture, its texels numbered along rows of GYRE_LIGHT_ROW. The lights are first, GYRE_LIGHT_TEXELS each: a
// light's place in the world and its range (0 for a directional light); its color in linear light times its intensity, and its specular
// intensity; the direction it shines, and its kind (0 directional, 1 point, 2 spot) plus 4 times its shadows' caster's index plus 1; and
// a spot light's inner and outer cosines. The other directional lights are the first of them (lightCounts.x) and light every pixel. The spot
// lights and the point lights with shadows follow, then the point lights without shadows, from index lightCounts.y on, those with a
// specular intensity first.
//
// The point and spot lights are listed by cell: the camera's view is divided into GYRE_GRID cells, across, up and in depth, the depth's
// slices growing with the distance. The cells follow the lights (from texel lightCounts.z), two a texel: each the index of its list's
// first entry and its count of entries. The entries follow the cells (from texel lightCounts.w), four a texel: each a light's index,
// in order. lightSlices.z is 0 without a point or spot light in view. The shadows' casters are between the lights and the cells, from
// texel lightSlices.w on (shadows.glsl).
//
// A pixel's cell is found from its place in the world through the rows of the camera's view and projection (lightViewX, lightViewY and
// lightViewW, whose value is the depth), so it doesn't depend on the viewport or on which way up a target is.
#ifndef GYRE_LIGHTS_GLSL
#define GYRE_LIGHTS_GLSL

#define GYRE_LIGHT_ROW 1024
#define GYRE_LIGHT_ROW_BITS 10
#define GYRE_LIGHT_TEXELS 4
// The grid of cells, as SceneLights.ACROSS, UP and DEEP.
const ivec3 GYRE_GRID = ivec3(16, 9, 24);

uniform highp sampler2D lightTable;
uniform vec4 sunDirection;
uniform vec4 sunColor;
uniform vec4 lightCounts;
uniform vec4 lightViewX;
uniform vec4 lightViewY;
uniform vec4 lightViewW;
// A depth's slice: its logarithm times x, plus y.
uniform vec4 lightSlices;
uniform vec4 skyLight;
uniform vec4 groundLight;
uniform vec4 cameraPosition;

// A light as it reaches a point: the direction toward it, its color times its strength there, its specular intensity, and whether it casts
// shadows.
struct GyreLight {
    vec3 toward;
    vec3 color;
    float specular;
    bool casts;
};

vec4 gyreLightTexel(int at) {
    return texelFetch(lightTable, ivec2(at & (GYRE_LIGHT_ROW - 1), at >> GYRE_LIGHT_ROW_BITS), 0);
}

// The list of the point and spot lights that may reach a point: its first entry and its count of entries.
ivec2 gyreLightList(vec3 position) {
    if (lightSlices.z < 0.5)
        return ivec2(0);
    vec4 p = vec4(position, 1.0);
    float depth = max(dot(lightViewW, p), 1e-6);
    vec3 at = vec3((vec2(dot(lightViewX, p), dot(lightViewY, p)) / depth * 0.5 + 0.5) * vec2(GYRE_GRID.xy), log(depth) * lightSlices.x + lightSlices.y);
    ivec3 cell = ivec3(clamp(at, vec3(0.0), vec3(GYRE_GRID) - 0.5));
    int index = (cell.z * GYRE_GRID.y + cell.y) * GYRE_GRID.x + cell.x;
    vec4 two = gyreLightTexel(int(lightCounts.z) + (index >> 1));
    return ivec2((index & 1) == 0 ? two.xy : two.zw);
}

// The light's index an entry of the lists contains.
int gyreLightEntry(int entry) {
    vec4 four = gyreLightTexel(int(lightCounts.w) + (entry >> 2));
    // Selected in two steps: a component read at a computed index is a switch in Direct3D, in every light's loop.
    vec2 two = (entry & 2) == 0 ? four.xy : four.zw;
    return int((entry & 1) == 0 ? two.x : two.y);
}

// How a point or spot light dims at a distance squared, within its range: by its inverse, faded to zero at the range, as glTF's
// KHR_lights_punctual has it.
float gyreFalloff(float d2, float range) {
    float q = d2 / (range * range), w = 1.0 - q * q;
    return w * w / max(d2, 0.0001);
}

// A light of any kind as it reaches a point, by its index: its color 0 past its range, and past a spot light's cone, smooth between its
// angles.
GyreLight gyreReadLight(int index, vec3 position) {
    int at = index * GYRE_LIGHT_TEXELS;
    vec4 place = gyreLightTexel(at), color = gyreLightTexel(at + 1), shines = gyreLightTexel(at + 2);
    int code = int(shines.w + 0.5), kind = code & 3;
    vec3 to = place.xyz - position;
    float d2 = dot(to, to);
    GyreLight light;
    light.casts = code > 3;
    light.specular = color.w;
    light.color = color.rgb;
    light.toward = -shines.xyz;
    if (kind > 0) {
        light.toward = to * inversesqrt(max(d2, 1e-12));
        light.color *= d2 < place.w * place.w ? gyreFalloff(d2, place.w) : 0.0;
    }
    if (kind > 1) {
        vec4 cone = gyreLightTexel(at + 3);
        float c = -dot(light.toward, shines.xyz);
        light.color *= cone.x - cone.y > 1e-6 ? smoothstep(cone.y, cone.x, c) : step(cone.y, c);
    }
    return light;
}

// The hemisphere lights' sum at a normal: the sky's color facing up, the ground's facing down.
vec3 gyreHemisphere(vec3 normal) {
    return mix(groundLight.rgb, skyLight.rgb, 0.5 * normal.y + 0.5);
}

#endif
