// Gyre's colors: sRGB decoded to linear light and encoded back, and Khronos PBR Neutral's tone mapping, cribbed from helix-raylib's
// pbr.glsl. A color written 0xAARRGGBB, a texture's texel and an instance's tint are sRGB; a vertex's color and the lights are linear.
#ifndef GYRE_COLOR_GLSL
#define GYRE_COLOR_GLSL

vec3 gyreDecodeSrgb(vec3 color) {
    return mix(color / 12.92, pow((color + 0.055) / 1.055, vec3(2.4)), step(0.04045, color));
}

vec3 gyreEncodeSrgb(vec3 linear) {
    return mix(linear * 12.92, 1.055 * pow(linear, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, linear));
}

// Khronos PBR Neutral: colors in the usual range retained as authored, brighter light rolled off toward white instead of clipped.
vec3 gyreToneMap(vec3 color) {
    const float startCompression = 0.76;
    const float desaturation = 0.15;
    float x = min(color.r, min(color.g, color.b));
    float offset = x < 0.08 ? x - 6.25 * x * x : 0.04;
    color -= offset;
    float peak = max(color.r, max(color.g, color.b));
    if (peak < startCompression)
        return color;
    const float d = 1.0 - startCompression;
    float newPeak = 1.0 - d * d / (peak + d - startCompression);
    color *= newPeak / peak;
    float g = 1.0 - 1.0 / (desaturation * (peak - newPeak) + 1.0);
    return mix(color, vec3(newPeak), g);
}

#endif
