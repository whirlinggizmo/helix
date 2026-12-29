# helix-raylib's shader includes

[Back to the library](README.md)

A shader of the application's own is raylib's GLSL (`#version 330`, or `100`), compiled ahead of time by `CompileShaderFile`. It may include these.

## `<helix/raylib/shaders/skinning.glsl>`

Skinning on the GPU, for a vertex stage.

It declares the bone inputs a skinned mesh feeds: vertexBoneIds and vertexBoneWeights, four bones a vertex, as raylib's.

It declares the uniforms each draw sets: bonePalette and boneOffset.

mat4 helixSkin() returns the vertex's skin matrix.

vec3 helixSkinNormal(vec3 normal) returns the normal moved by the bones, not normalized.

The stage declares raylib's attributes, its own uniforms and its outputs itself, as the example does.

A mesh posed by UpdateModelAnimation or UpdateModelAnimationBones is drawn in that pose. A model drawn several times in a frame displays each pose it was given. A mesh never posed, or without bones, is drawn in its bind pose.

```glsl
#version 330
#include <helix/raylib/shaders/skinning.glsl>
in vec3 vertexPosition;
in vec3 vertexNormal;
uniform mat4 mvp;
out vec3 fragNormal;
void main() {
    fragNormal = helixSkinNormal(vertexNormal);
    gl_Position = mvp*helixSkin()*vec4(vertexPosition, 1.0);
}
```

## `<helix/raylib/shaders/lights.glsl>`

raylib's lighting from its examples' rlights.h and lighting.fs, lit by the scene's lights, for a fragment stage.

It declares rlights' uniforms: lights[MAX_LIGHTS] (MAX_LIGHTS is 8), ambient and viewPos. Each draw's lights are the scene's lights reaching it most (CreateLight), written before the draw, the rest off. The application sets viewPos, the camera's position, each frame at shader.locs[SHADER_LOC_VECTOR_VIEW].

Each light also has helix-raylib's range, intensity and a spot light's cone (a Light's range, intensity, innerAngle and outerAngle, the Lighting extra's): lights[i].range, lights[i].intensity, and lights[i].innerCosine and lights[i].outerCosine, the cosines of the cone's angles. lights[i].shadow is its shadows' index plus 1, 0 for a light that doesn't cast any (EnableLightShadows). lights[i].specular is how strong its highlights are (a Light's specular), 0 for a light without them.

It includes <helix/raylib/shaders/shadows.glsl>, so a light casting shadows (EnableLightShadows, BeginShadowMode) is shadowed in helixLight, and helixShadow is there for the application's own lighting.

It also declares the material's values (the Materials extra's), written by each draw: emissiveColor, the light the material emits, its color times its intensity; modelEmissiveColor, the light its model emits (SetModelEmissive), 0 for a mesh drawn alone; and alphaCutoff, 0 when the material doesn't have one.

vec4 helixLight(vec4 texelColor, vec4 tint, vec3 fragPosition, vec3 fragNormal) returns the fragment's lit color, gamma corrected, each light's shadow taken from it, the material's and the model's light added. A fragment whose alpha, texelColor's times tint's, is below alphaCutoff is discarded. fragPosition is in world space. fragNormal needn't be normalized.

A point or spot light with a range dims with the square of the distance, to zero at its range. Without one, it doesn't dim. A spot light shines from its position toward its target, full inside its inner angle and fading to zero at its outer one.

float helixLightStrength(int i, vec3 fragPosition) returns light i's strength at the fragment: its intensity, dimmed by its range and a spot light's cone. vec3 helixLightDirection(int i, vec3 fragPosition) returns the direction toward light i from the fragment.

The stage declares its inputs, textures, uniforms and output itself, as the example does.

LoadLightingShader (helix.raylib.extras.Lighting) is built on it. A fragment stage of the application's own lights with it like this:

```glsl
#version 330
#include <helix/raylib/shaders/lights.glsl>
in vec3 fragPosition;
in vec2 fragTexCoord;
in vec4 fragColor;
in vec3 fragNormal;
uniform sampler2D texture0;
uniform vec4 colDiffuse;
out vec4 finalColor;
void main() {
    finalColor = helixLight(texture(texture0, fragTexCoord), colDiffuse*fragColor, fragPosition, fragNormal);
}
```

## `<helix/raylib/shaders/pbr.glsl>`

A metallic-roughness surface lit by rlights' lights, for a fragment stage.

It includes <helix/raylib/shaders/lights.glsl>, so it declares the same uniforms, set the same way: the lights, and the material's emissiveColor, modelEmissiveColor and alphaCutoff. It also declares the material's metallicValue and roughnessValue, written by each draw: maps[MATERIAL_MAP_METALNESS].value and maps[MATERIAL_MAP_ROUGHNESS].value, as LoadModel reads a glTF's factors.

vec3 helixDecodeSrgb(vec3 color) converts sRGB to linear. vec3 helixEncodeSrgb(vec3 linear) converts back.

vec4 helixPbr(vec4 baseColor, float metallic, float roughness, float occlusion, vec3 emissive, vec3 fragPosition, vec3 normal) returns the fragment's lit color, tone mapped (Khronos PBR Neutral) and encoded to sRGB. Its alpha is baseColor's. Colors in the usual range come out as authored, and brighter light rolls off toward white instead of clipping. emissive is the light the material gives off (emissiveColor, times an emission map's texels when the shader has one), and helixPbr adds modelEmissiveColor to it. A fragment whose baseColor alpha is below alphaCutoff is discarded.

Its inputs are linear, as a glTF's factors are. Decode a texel from an sRGB image first. fragPosition is in world space. normal needn't be normalized.

A point or spot light dims with distance, and a spot light fades across its cone, as in lights.glsl. A light casting shadows is shadowed (<helix/raylib/shaders/shadows.glsl>, which lights.glsl includes).

vec3 helixToneMap(vec3 color) tone maps a linear color, as helixPbr does.

LoadPbrShader (helix.raylib.extras.Lighting) is built on it. A fragment stage of the application's own lights with it like this:

```glsl
#version 330
#include <helix/raylib/shaders/pbr.glsl>
in vec3 fragPosition;
in vec2 fragTexCoord;
in vec4 fragColor;
in vec3 fragNormal;
uniform sampler2D texture0;
uniform vec4 colDiffuse;
out vec4 finalColor;
void main() {
    vec4 texel = texture(texture0, fragTexCoord);
    vec4 base = vec4(helixDecodeSrgb(texel.rgb), texel.a)*colDiffuse*fragColor;
    finalColor = helixPbr(base, metallicValue, roughnessValue, 1.0, emissiveColor, fragPosition, fragNormal);
}
```
