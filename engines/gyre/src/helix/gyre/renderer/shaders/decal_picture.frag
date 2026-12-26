#version 330
// Gyre's decals' pictures copied into their texture array (decal_picture.vert), a level read from the picture's mipmaps nearest its size.
in vec2 fragTexCoord;
out vec4 finalColor;
uniform sampler2D decalPicture;
void main() {
    finalColor = texture(decalPicture, fragTexCoord);
}
