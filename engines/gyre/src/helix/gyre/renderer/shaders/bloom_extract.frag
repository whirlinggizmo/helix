#version 330
// Gyre's bloom, first: the light of a layer's image past the threshold. A pixel's light is read back from its color and its alpha, which is 1 less
// how far past white the light was (output.glsl). A pixel of white or less is as bright as it is drawn, but for the tone mapping of a lit one.
in vec2 fragTexCoord;
out vec4 finalColor;
uniform sampler2D sceneImage;
// xy: a quarter of a pixel drawn, as a share of the image; z: the brightness past which a color glows; w: 1 when the lit surfaces were tone mapped.
uniform vec4 bloomRead;

// A color decoded from sRGB by a polynomial within 0.002 of the curve, which is read four times a pixel.
vec3 decode(vec3 c) {
    return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878);
}

// The light a pixel was drawn from, undoing Khronos PBR Neutral (gyreToneMap).
vec3 readLight(vec4 texel) {
    vec3 shown = decode(texel.rgb);
    float peak = max(shown.r, max(shown.g, shown.b)), share = 1.0 - texel.a;
    if (peak <= 0.0)
        return vec3(0.0);
    const float start = 0.76, d = 1.0 - start;
    // Less than half a step of the alpha is a pixel that isn't past white.
    if (bloomRead.w < 0.5)
        return share < 0.002 ? shown : shown * ((1.0 + 4.0 * share / max(1.0 - share, 0.004)) / peak);
    if (share < 0.002)
        return shown * ((peak < start ? peak : min(d * d / max(1.0 - peak, 0.001) - d + start, 1.0)) / peak);
    float light = 1.0 + 4.0 * share / max(1.0 - share, 0.004), newPeak = 1.0 - d * d / (light + d - start);
    float g = 1.0 - 1.0 / (0.15 * (light - newPeak) + 1.0);
    vec3 hue = max(shown - newPeak * g, 0.0);
    float most = max(hue.r, max(hue.g, hue.b));
    return most > 0.0 ? hue * (light / most) : shown * (light / peak);
}

void main() {
    vec3 glow = vec3(0.0);
    for (int i = 0; i < 4; i++) {
        vec2 corner = vec2(i < 2 ? -1.0 : 1.0, (i & 1) == 0 ? -1.0 : 1.0);
        vec3 light = readLight(textureLod(sceneImage, fragTexCoord + corner * bloomRead.xy, 0.0));
        float peak = max(light.r, max(light.g, light.b));
        glow += light * (max(peak - bloomRead.z, 0.0) / max(peak, 0.0001));
    }
    finalColor = vec4(glow / 4.0, 1.0);
}
