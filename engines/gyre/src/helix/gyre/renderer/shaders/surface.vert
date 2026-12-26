#version 330
// Gyre's surface shaders' vertex stage, compiled by Material3d.compileSurface for each of a surface shader's programs around the
// application's file, placed at the marker line below. A mesh drawn as instances (instancing.glsl): with GYRE_SKINNED the vertex is
// moved by its bones first (skinning.glsl), then with GYRE_VERTEX_HOOK by the file's vertex function in the model's space, then placed
// by its instance and by viewProjection (the camera's, or a shadow map layer's). The fragment stage reads the place in the world, the
// normal in the world, the texture coordinates, the vertex's color with the tint decoded from sRGB, and the place in the model's space
// before the skinning and the vertex function, so a pattern laid by it stays on the surface. The file's surface function is compiled
// here too and never called: the fragment stage's names are made harmless around the file. A file with instance uniforms defines
// GYRE_INSTANCE_VALUES, which assigns them from the instance's values (the record's last vec4) before its vertex function, and the
// values are passed on to the fragment stage.
#include <helix/gyre/renderer/shaders/color.glsl>
#include <helix/gyre/renderer/shaders/instancing.glsl>
#ifdef GYRE_SKINNED
#include <helix/gyre/renderer/shaders/skinning.glsl>
#endif
in vec3 vertexPosition;
in vec3 vertexNormal;
in vec2 vertexTexCoord;
in vec4 vertexColor;
out vec3 fragPosition;
out vec3 fragNormal;
out vec2 fragTexCoord;
out vec4 fragColor;
out vec3 fragModelPosition;
uniform mat4 viewProjection;
#include <helix/gyre/renderer/shaders/surface.glsl>
#define discard
#define dFdx(v) ((v) * 0.0)
#define dFdy(v) ((v) * 0.0)
#define fwidth(v) ((v) * 0.0)
#define gl_FrontFacing true
#define gl_FragCoord vec4(0.0)
// The file's textures are constants here, read by its surface function alone: these stand in for what reads them, and gyreVertexTexture is read
// where its vertex function does, which stops the build.
uniform float gyreVertexTexture;
vec4 gyreNoTexture(int name, vec2 uv) { return vec4(gyreVertexTexture); }
vec4 gyreNoTexture(int name, vec2 uv, float bias) { return vec4(gyreVertexTexture); }
vec4 gyreNoTexture(int name, vec2 uv, vec2 dx, vec2 dy) { return vec4(gyreVertexTexture); }
vec4 gyreNoTexture(int name, ivec2 texel, int level) { return vec4(gyreVertexTexture); }
ivec2 gyreNoTexture(int name, int level) { return ivec2(gyreVertexTexture); }
#define texture gyreNoTexture
#define textureLod gyreNoTexture
#define textureGrad gyreNoTexture
#define texelFetch gyreNoTexture
#define textureSize gyreNoTexture
// gyre: the surface file
#undef texture
#undef textureLod
#undef textureGrad
#undef texelFetch
#undef textureSize
#undef discard
#undef dFdx
#undef dFdy
#undef fwidth
#undef gl_FrontFacing
#undef gl_FragCoord
#ifdef GYRE_INSTANCE_VALUES
in vec4 instanceValues;
flat out vec4 fragInstanceValues;
#endif
void main() {
    vec3 position = vertexPosition;
    vec3 normal = vertexNormal;
#ifdef GYRE_INSTANCE_VALUES
    GYRE_INSTANCE_VALUES(instanceValues)
    fragInstanceValues = instanceValues;
#endif
#ifdef GYRE_SKINNED
    mat4 skin = gyreSkin();
    position = (skin * vec4(position, 1.0)).xyz;
    normal = gyreSkinNormal(skin, normal);
#endif
#ifdef GYRE_VERTEX_HOOK
    if (dot(normal, normal) > 1e-12)
        normal = normalize(normal);
    vertex(position, normal);
#endif
    vec3 world = gyreInstancePosition(position);
    fragPosition = world;
    fragNormal = gyreInstanceNormal(normal);
    fragTexCoord = vertexTexCoord;
    fragColor = vertexColor * vec4(gyreDecodeSrgb(instanceTint.rgb), instanceTint.a);
    fragModelPosition = vertexPosition;
    gl_Position = viewProjection * vec4(world, 1.0);
}
