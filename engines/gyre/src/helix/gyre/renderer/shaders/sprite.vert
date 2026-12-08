#version 330
// Gyre's sprites: a run of sprites of one image drawn as instances of one quad, each instance a record of the quad batch's size
// (52 bytes): its place in the world (spritePlace's x, y and z), its sides along the camera's right and up from there in world units
// (spriteSides: the left, the bottom, the right and the top), its region of the texture and its color. The corners face the camera,
// along spriteRight and spriteUp, and are placed in the view by viewProjection, as helix-raylib's DrawBillboardPro places them.
in float quadCorner;
in vec4 spritePlace;
in vec4 spriteSides;
in vec4 quadRegion;
in vec4 quadColor;
out vec2 fragTexCoord;
out vec4 fragColor;
uniform mat4 viewProjection;
uniform vec4 spriteRight;
uniform vec4 spriteUp;
void main() {
    // The corner this vertex is, 0 to 3: the top left, the bottom left, the bottom right and the top right, as the quad batch orders
    // them; the first, second and third corners, then the first, third and fourth, form the two triangles.
    int c = int(quadCorner + 0.5);
    bool top = c == 0 || c == 3;
    vec2 side = vec2(c < 2 ? spriteSides.x : spriteSides.z, top ? spriteSides.w : spriteSides.y);
    vec3 position = spritePlace.xyz + spriteRight.xyz * side.x + spriteUp.xyz * side.y;
    // The region's top at the top corners, so the image's first row is drawn at the top.
    fragTexCoord = vec2(c < 2 ? quadRegion.x : quadRegion.z, top ? quadRegion.y : quadRegion.w);
    fragColor = quadColor;
    gl_Position = viewProjection * vec4(position, 1.0);
}
