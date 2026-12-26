#version 330
// Gyre's image batches (UiImageBatch, SpriteBatch2d): a part of a batch drawn as instances of one quad, each instance a record of 32
// bytes: its position and size in the batch's units (batchPlace: x, y, the width and the height), its turn in radians (batchTurn), its
// region of the image in texels (batchRegion: the left, the top, the width and the height, each over 65535) and its color. The corners are
// placed about the anchor (batchAnchor.xy, fractions of the quad) and turned about it, clockwise on the screen, then through the batch's
// axes into design pixels (batchAxes: x' is x * batchAxes.x + y * batchAxes.z, y' is x * batchAxes.y + y * batchAxes.w; the identity for
// the UI's, a 2D node's world turn and scale through its layer's camera), then placed in the view by quadView: clip x is
// x' * quadView.x + quadView.z, clip y is y' * quadView.y + quadView.w, quadView.zw carrying the batch's move. batchAnchor.zw is 65535
// over the image's width and height, the region's texels as texture coordinates.
in float quadCorner;
in vec4 batchPlace;
in float batchTurn;
in vec4 batchRegion;
in vec4 quadColor;
out vec2 fragTexCoord;
out vec4 fragColor;
uniform vec4 quadView;
// The scale of clip space the platform writes, which orients a draw into an image (ClipFlip.ClipScale).
uniform vec4 clipScale;
uniform vec4 batchAnchor;
uniform vec4 batchAxes;
void main() {
    // The corner this vertex is, 0 to 3: the top left, the bottom left, the bottom right and the top right; the first, second and third
    // corners, then the first, third and fourth, form the two triangles.
    int c = int(quadCorner + 0.5);
    vec2 across = vec2(c < 2 ? 0.0 : 1.0, (c == 0 || c == 3) ? 0.0 : 1.0);
    vec2 offset = (across - batchAnchor.xy) * batchPlace.zw;
    float s = sin(batchTurn), k = cos(batchTurn);
    vec2 corner = batchPlace.xy + vec2(offset.x * k - offset.y * s, offset.x * s + offset.y * k);
    fragTexCoord = (batchRegion.xy + across * batchRegion.zw) * batchAnchor.zw;
    fragColor = quadColor;
    vec2 placed = vec2(corner.x * batchAxes.x + corner.y * batchAxes.z, corner.x * batchAxes.y + corner.y * batchAxes.w);
    gl_Position = vec4(placed * quadView.xy + quadView.zw, 0.0, 1.0) * clipScale;
}
