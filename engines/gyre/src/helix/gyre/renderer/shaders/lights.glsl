// Gyre's lights, for a fragment stage: every light of the layer that reaches a pixel, or the brightest up to
// GraphicsSettings.maxLightsPerPixel, read from the light table, the hemisphere lights
// summed, and the camera's position, written by the models' pass.
//
// The first directional light, the sun, is in uniforms, as most scenes have one and it lights every pixel: the direction toward it and its
// shadows' caster's index plus 1 (sunDirection), and its color in linear light times its intensity and its specular intensity (sunColor,
// black without one). The other lights are in the table, which isn't read while there aren't any.
//
// lightTable is a data texture, its texels numbered along rows of GYRE_LIGHT_ROW. The lights are first, GYRE_LIGHT_TEXELS each: a
// light's place in the world and 1 over its range squared (0 for a directional light); its color in linear light times its intensity, and its specular
// intensity; the direction it shines, and its kind (0 directional, 1 point, 2 spot), plus 4 when it leaves out some light
// layers, plus 8 times its shadows' caster's index plus 1; and a spot light's inner and outer cosines, and the light layers it lights, 16
// bits in each of two values. The other directional lights are the first of them (lightCounts.x) and light every pixel. The spot
// lights, the point lights with shadows and those that leave out some light layers follow, then the other point lights, from index lightCounts.y on, those with a
// specular intensity first.
//
// The point and spot lights are listed by cell: the camera's view is divided into GYRE_GRID cells, across, up and in depth, the depth's
// slices growing with the distance. The cells follow the lights (from texel lightCounts.z), two a texel: each the index of its list's
// first entry and its count of entries. The entries follow the cells (from texel lightCounts.w), four a texel: each a light's index,
// in order. lightSlices.z is 0 without a point or spot light in view, 1 with one, or 2
// when more lights cast shadows than a pixel looks up, plus how many cast otherwise over 16. The shadows' casters are between the lights and the cells, from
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
const ivec3 GYRE_GRID = ivec3(24, 14, 24);

uniform highp sampler2D lightTable;
uniform vec4 sunDirection;
uniform vec4 sunColor;
// The light layers the sun lights (x and y), and those the surface is in (z and w), 16 bits in each.
uniform vec4 lightLayers;
uniform vec4 lightCounts;
uniform vec4 lightViewX;
uniform vec4 lightViewY;
uniform vec4 lightViewW;
// A depth's slice: its logarithm times x, plus y.
uniform vec4 lightSlices;
uniform vec4 skyLight;
uniform vec4 groundLight;
uniform vec4 cameraPosition;

// A light as it reaches a point: the direction toward it, its color times its strength there, its specular intensity, and its shadows'
// caster's index, -1 without shadows.
struct GyreLight {
    vec3 toward;
    vec3 color;
    float specular;
    int caster;
};

vec4 gyreLightTexel(int at) {
    return texelFetch(lightTable, ivec2(at & (GYRE_LIGHT_ROW - 1), at >> GYRE_LIGHT_ROW_BITS), 0);
}

// The list of the point and spot lights that may reach a point: its first entry and its count of entries.
ivec2 gyreLightList(vec3 position) {
    if (lightSlices.z < 1.0)
        return ivec2(0);
    vec4 p = vec4(position, 1.0);
    float depth = max(dot(lightViewW, p), 1e-6);
    vec3 at = vec3((vec2(dot(lightViewX, p), dot(lightViewY, p)) / depth * 0.5 + 0.5) * vec2(GYRE_GRID.xy), log(depth) * lightSlices.x + lightSlices.y);
    ivec3 cell = ivec3(clamp(at, vec3(0.0), vec3(GYRE_GRID) - 0.5));
    int index = (cell.z * GYRE_GRID.y + cell.y) * GYRE_GRID.x + cell.x;
    vec4 two = gyreLightTexel(int(lightCounts.z) + (index >> 1));
    return ivec2((index & 1) == 0 ? two.xy : two.zw);
}

// The texel of the lists that contains an entry, and the light's index the entry is. Entries beside each other share a texel, so a loop over
// a list reads one at its first entry and at each fourth: the table's texels are 16 bytes, which an integrated GPU reads slowly.
vec4 gyreLightEntries(int entry) {
    return gyreLightTexel(int(lightCounts.w) + (entry >> 2));
}

int gyreLightEntryIn(vec4 four, int entry) {
    // Selected in two steps: a component read at a computed index is a switch in Direct3D, in every light's loop.
    vec2 two = (entry & 2) == 0 ? four.xy : four.zw;
    return int((entry & 1) == 0 ? two.x : two.y);
}

int gyreLightEntry(int entry) {
    return gyreLightEntryIn(gyreLightEntries(entry), entry);
}

// How a point or spot light dims by its distance: by the inverse of the distance squared (nearness2), faded to zero at the range, as glTF's
// KHR_lights_punctual has it, by share, the distance squared over the range squared.
float gyreFalloff(float nearness2, float share) {
    float w = 1.0 - share * share;
    return w * w * nearness2;
}

// Whether the light layers a light lights, 16 bits in each of two values, have one the surface is in.
bool gyreLightsLayers(vec2 mask) {
    return (uint(mask.x + 0.5) & uint(lightLayers.z + 0.5) | uint(mask.y + 0.5) & uint(lightLayers.w + 0.5)) != 0u;
}

// Whether the light of an index in the table, whose code is its third texel's w, leaves the surface out.
bool gyreLeavesOut(int index, int code) {
    return (code & 4) != 0 && !gyreLightsLayers(gyreLightTexel(index * GYRE_LIGHT_TEXELS + 3).zw);
}

// How strong a casting light of an index in the table is at a point, by which those whose shadows are looked up are chosen; 0 past its range.
float gyreCasterWeight(int index, int code, vec3 position) {
    vec3 color = gyreLightTexel(index * GYRE_LIGHT_TEXELS + 1).rgb;
    float strength = color.r + color.g + color.b;
    if ((code & 3) == 0)
        return strength;
    vec4 place = gyreLightTexel(index * GYRE_LIGHT_TEXELS);
    vec3 to = place.xyz - position;
    float d2 = dot(to, to);
    float share = d2 * place.w;
    return share < 1.0 ? strength * gyreFalloff(1.0 / max(d2, 0.0001), share) : 0.0;
}

// A light of any kind as it reaches a point, by its index: its color 0 past its range, for a surface it leaves out, and past a spot light's cone, smooth between its
// angles.
GyreLight gyreReadLight(int index, vec3 position) {
    int at = index * GYRE_LIGHT_TEXELS;
    vec4 place = gyreLightTexel(at), color = gyreLightTexel(at + 1), shines = gyreLightTexel(at + 2);
    int code = int(shines.w + 0.5), kind = code & 3;
    vec3 to = place.xyz - position;
    float d2 = dot(to, to), share = d2 * place.w;
    GyreLight light;
    light.caster = (code >> 3) - 1;
    light.specular = color.w;
    light.color = color.rgb;
    light.toward = -shines.xyz;
    if (kind > 0) {
        light.toward = to * inversesqrt(max(d2, 1e-12));
        light.color *= share < 1.0 ? gyreFalloff(1.0 / max(d2, 0.0001), share) : 0.0;
    }
    if (kind > 1) {
        vec4 cone = gyreLightTexel(at + 3);
        float c = -dot(light.toward, shines.xyz);
        light.color *= cone.x - cone.y > 1e-6 ? smoothstep(cone.y, cone.x, c) : step(cone.y, c);
    }
    if (gyreLeavesOut(index, code)) {
        light.color = vec3(0.0);
        light.caster = -1;
    }
    return light;
}

#ifdef GYRE_LIGHT_VOLUME
// The light volume the surface is in (LightVolumes): the light baked into its cells, two texels each, in linear light. The first is the light that
// arrives, its color times its strength, and the second the directions it comes from, each times its light's three channels added up. A
// slice of the cells across x and z is a tile, the slices from the bottom up along rows of tiles, and the second texels' tiles are the texture's
// other half. A texel is read filtered within its slice, and two slices are blended.
uniform highp sampler2D lightVolume;
// xyz: the least corner of the box; w: the cells a unit of the world is.
uniform vec4 lightVolumeCorner;
// xyz: how many cells are across, up and deep.
uniform vec4 lightVolumeCells;
// x: how many tiles are in a row, and y: 1 over it; zw: 1 over the texture's size.
uniform vec4 lightVolumeTiles;
// The baked lights in the table, which light a point outside the box alone: x: the first spot light, those up to the point lights
// (lightCounts.y) being baked; y: the first point light, those after it being baked.
uniform vec4 lightVolumeLights;

bool gyreInVolume(vec3 position) {
    vec3 at = (position - lightVolumeCorner.xyz) * lightVolumeCorner.w;
    return all(greaterThanEqual(at, vec3(0.0))) && all(lessThanEqual(at, lightVolumeCells.xyz));
}

// The light baked at a point, and the directions it comes from, their average's length 1 when it comes from one side. The point is moved along a normal by half a cell, off the cells behind the surface.
void gyreReadVolume(vec3 position, vec3 normal, out vec3 color, out vec3 toward) {
    vec3 at = (position - lightVolumeCorner.xyz) * lightVolumeCorner.w + normal * 0.5;
    vec2 across = clamp(at.xz, vec2(0.5), lightVolumeCells.xz - 0.5);
    float up = clamp(at.y - 0.5, 0.0, lightVolumeCells.y - 1.0), low = floor(up);
    vec2 slices = vec2(low, min(low + 1.0, lightVolumeCells.y - 1.0)), rows = floor((slices + 0.5) * lightVolumeTiles.y);
    vec2 columns = slices - rows * lightVolumeTiles.x;
    vec4 places = vec4(columns.x, rows.x, columns.y, rows.y) * lightVolumeCells.xzxz + across.xyxy;
    places *= lightVolumeTiles.zwzw;
    color = mix(textureLod(lightVolume, places.xy, 0.0).rgb, textureLod(lightVolume, places.zw, 0.0).rgb, up - low);
    places.yw += 0.5;
    toward = mix(textureLod(lightVolume, places.xy, 0.0).rgb, textureLod(lightVolume, places.zw, 0.0).rgb, up - low) / max(color.r + color.g + color.b, 1e-6);
}

// The light baked at a point as it reaches a surface: what comes from one side by the angle to it, and the rest from all around.
vec3 gyreBakedLight(vec3 position, vec3 normal) {
    vec3 color, toward;
    gyreReadVolume(position, normal, color, toward);
    return color * (0.25 * max(1.0 - length(toward), 0.0) + max(dot(normal, toward), 0.0));
}
#endif

// The hemisphere lights' sum at a normal: the sky's color facing up, the ground's facing down.
vec3 gyreHemisphere(vec3 normal) {
    return mix(groundLight.rgb, skyLight.rgb, 0.5 * normal.y + 0.5);
}

#endif
