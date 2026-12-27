#version 330
// Gyre's scene image drawn with its layer's glow and grading, in linear light: the glow added toward white, the color filter, the contrast of
// the brightness around a middle gray, then the saturation. Drawn over the whole view (scene_image.vert).
#include "color.glsl"
in vec2 fragTexCoord;
out vec4 finalColor;
uniform sampler2D sceneImage;
uniform sampler2D bloomImage;
// x: the contrast; y: the saturation; z: the glow's strength.
uniform vec4 effectGrading;
uniform vec4 effectFilter;
const float MIDDLE = 0.18;
void main() {
    vec3 color = gyreDecodeSrgb(texture(sceneImage, fragTexCoord).rgb);
    vec3 glow = texture(bloomImage, fragTexCoord).rgb * effectGrading.z;
    color += (1.0 - color) * (glow / (1.0 + glow));
    color *= effectFilter.rgb;
    float bright = dot(color, vec3(0.2126, 0.7152, 0.0722));
    float contrasted = bright;
    if (effectGrading.x != 1.0) {
        contrasted = MIDDLE * pow(max(bright, 0.000001) / MIDDLE, effectGrading.x);
        color *= contrasted / max(bright, 0.000001);
    }
    color = contrasted + (color - contrasted) * effectGrading.y;
    finalColor = vec4(gyreEncodeSrgb(clamp(color, 0.0, 1.0)), 1.0);
}
