#version 330
// Gyre's bloom, back up its chain: an image mixed with the next wider glow, spread by a tent over 3 by 3 of its pixels, read between them.
in vec2 fragTexCoord;
out vec4 finalColor;
uniform sampler2D bloomImage;
uniform sampler2D bloomWider;
// xy: half a pixel of the wider glow, as a share of it; z: the share of it mixed in.
uniform vec4 bloomRead;
void main() {
    vec2 p = bloomRead.xy;
    vec3 wide = textureLod(bloomWider, fragTexCoord - p, 0.0).rgb + textureLod(bloomWider, fragTexCoord + p, 0.0).rgb
        + textureLod(bloomWider, fragTexCoord + vec2(p.x, -p.y), 0.0).rgb + textureLod(bloomWider, fragTexCoord + vec2(-p.x, p.y), 0.0).rgb;
    finalColor = vec4(mix(textureLod(bloomImage, fragTexCoord, 0.0).rgb, wide * 0.25, bloomRead.z), 1.0);
}
