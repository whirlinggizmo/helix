#version 330
// Gyre's bloom, down its chain: an image halved, each pixel the mean of the 4 by 4 under it.
in vec2 fragTexCoord;
out vec4 finalColor;
uniform sampler2D bloomImage;
// xy: a pixel of the image read, as a share of it.
uniform vec4 bloomRead;
void main() {
    vec2 p = bloomRead.xy;
    finalColor = 0.25 * (textureLod(bloomImage, fragTexCoord - p, 0.0) + textureLod(bloomImage, fragTexCoord + p, 0.0)
        + textureLod(bloomImage, fragTexCoord + vec2(p.x, -p.y), 0.0) + textureLod(bloomImage, fragTexCoord + vec2(-p.x, p.y), 0.0));
}
