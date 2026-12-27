// What Gyre's lit and unlit surfaces write: their color in sRGB, and an alpha by how they are drawn. An opaque surface writes 1, less how
// far past white its light is while the layer has a bloom, which the bloom's extraction reads back (bloom_extract.frag). So the picture's
// bright light is known without an image of floats, and the picture is the same with and without a bloom. It is in every surface's shader, so
// it is short and without branches.
#ifndef GYRE_OUTPUT_GLSL
#define GYRE_OUTPUT_GLSL
// x: what the light is multiplied by, 2 to the layer's exposure. y, z and w are by how the surface is drawn (ModelPass.writeOutput): the alpha is
// y + z * opacity, less w for what is far past white. An opaque surface has 1, 0 and 1, one blended by alpha 0, 1 and 0, and an added one, whose
// alpha is subtracted from the image's, 0, 0 and -1. w is 0 without a bloom.
uniform vec4 gyreOutput;
// 0 for an added surface, whose color is multiplied by its opacity here, and 1 for the others.
uniform float gyreWhole;
// 1 while the layer's light is tone mapped, 0 while it is cut at white.
uniform float gyreToned;

// A surface's color as it is shown, in sRGB, its light before the tone mapping, and how opaque it is. How far past white the light is, x, is
// x / (x + 4): 0 to 1, a half at 5 times white.
vec4 gyreWrite(vec3 shown, vec3 light, float opacity) {
    float over = max(max(light.r, max(light.g, light.b)), 1.0) - 1.0;
    opacity = clamp(opacity, 0.0, 1.0);
    return vec4(shown * max(gyreWhole, opacity), gyreOutput.y + gyreOutput.z * opacity - gyreOutput.w * over / (over + 4.0));
}
#endif
