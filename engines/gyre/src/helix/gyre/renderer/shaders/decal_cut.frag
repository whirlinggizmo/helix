#version 330
// Gyre's decals at DecalQuality.Simple: a color that multiplies what is drawn under it (decalColor's w 0), white where the decal doesn't cover, or
// the picture's glow, which is added (w 1). Colors in sRGB, as the image they are drawn into is.
in vec2 fragTexCoord;
in float fragCover;
out vec4 finalColor;
uniform sampler2D decalPicture;
// The color a surface under a decal is taken to have, as its own isn't known: a decal of this gray leaves it as it is.
const float MIDDLE = 0.5;
// The tint, or the color the picture emits.
uniform vec4 decalColor;
// The tint's alpha.
uniform float decalAlpha;
void main() {
    vec4 texel = texture(decalPicture, fragTexCoord);
    float cover = texel.a * decalAlpha * fragCover;
    vec3 color = texel.rgb * decalColor.rgb;
    finalColor = vec4(decalColor.w > 0.5 ? color * cover : mix(vec3(1.0), min(color / MIDDLE, 1.0), cover), 1.0);
}
