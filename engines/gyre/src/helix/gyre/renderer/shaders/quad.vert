#version 330
// Gyre's quad batch: a run of quads of one texture drawn as instances of one quad, each instance a record of its four corners, its
// region of the texture and its color (52 bytes), as helix-raylib's sprite runs draw them. The corners are in design pixels, placed in
// the view by quadView: clip x is x * quadView.x + quadView.z, clip y is y * quadView.y + quadView.w.
in float quadCorner;
in vec4 quadCornersAb;
in vec4 quadCornersCd;
in vec4 quadRegion;
in vec4 quadColor;
out vec2 fragTexCoord;
out vec4 fragColor;
uniform vec4 quadView;
// The scale of clip space the platform writes, which orients a draw into an image (ClipFlip.ClipScale).
uniform vec4 clipScale;
void main() {
    // The corner this vertex is, 0 to 3: the first, second and third corners, then the first, third and fourth, form the two triangles.
    int c = int(quadCorner + 0.5);
    vec2 corner = c == 0 ? quadCornersAb.xy : c == 1 ? quadCornersAb.zw : c == 2 ? quadCornersCd.xy : quadCornersCd.zw;
    // The region's u0, v0 at the first corner, u0, v1 at the second, u1, v1 at the third and u1, v0 at the fourth.
    fragTexCoord = vec2(c < 2 ? quadRegion.x : quadRegion.z, (c == 0 || c == 3) ? quadRegion.y : quadRegion.w);
    fragColor = quadColor;
    gl_Position = vec4(corner * quadView.xy + quadView.zw, 0.0, 1.0) * clipScale;
}
