#version 330
// helix-raylib's PBR shader's fragment stage (LoadPbrShader), over <helix/raylib/shaders/pbr.glsl>: a material's maps and values as
// LoadModel reads a glTF's (albedo, metalness, roughness, normal, occlusion, emission), pbr.glsl's values written by each draw, and unlitValue,
// 1 for a material marked unlit. A map the material lacks reads white, the normal map a flat normal, and a mesh without tangents is lit by its vertex normals alone. The emission map's texels times
// emissiveColor are the material's emission.
#include <helix/raylib/shaders/pbr.glsl>
in vec3 fragPosition;
in vec2 fragTexCoord;
in vec4 fragColor;
in vec3 fragNormal;
in vec4 fragTangent;
uniform sampler2D albedoMap;
uniform sampler2D metalnessMap;
uniform sampler2D roughnessMap;
uniform sampler2D normalMap;
uniform sampler2D occlusionMap;
uniform sampler2D emissiveMap;
uniform vec4 colDiffuse;
uniform float unlitValue;
out vec4 finalColor;
void main() {
    vec4 albedo = texture(albedoMap, fragTexCoord);
    vec4 base = vec4(helixDecodeSrgb(albedo.rgb), albedo.a)*colDiffuse*fragColor;
    // Most materials don't emit, and the emission map is read only for one that does.
    vec3 emissive = vec3(0.0);
    if (any(notEqual(emissiveColor, vec3(0.0))))
        emissive = helixDecodeSrgb(texture(emissiveMap, fragTexCoord).rgb)*emissiveColor;
    // A material marked unlit (glTF's KHR_materials_unlit): its base color as authored and the light it emits, encoded back, without
    // lighting.
    if (unlitValue > 0.5) {
        if (base.a < alphaCutoff)
            discard;
        finalColor = vec4(helixEncodeSrgb(clamp(base.rgb + emissive + modelEmissiveColor, 0.0, 1.0)), base.a);
        return;
    }
    float metallic = metallicValue*texture(metalnessMap, fragTexCoord).r;
    float roughness = roughnessValue*texture(roughnessMap, fragTexCoord).r;
    float occlusion = texture(occlusionMap, fragTexCoord).r;
    vec3 n = normalize(fragNormal);
    // The normal map bends the normal through the tangent frame, when the mesh has tangents; without them, the vertex normal alone.
    vec3 t = fragTangent.xyz - dot(fragTangent.xyz, n)*n;
    if (dot(t, t) > 1e-8) {
        t = normalize(t);
        vec3 b = cross(n, t)*fragTangent.w;
        vec3 m = texture(normalMap, fragTexCoord).rgb*2.0 - 1.0;
        n = normalize(t*m.x + b*m.y + n*m.z);
    }
    finalColor = helixPbr(base, metallic, roughness, occlusion, emissive, fragPosition, n);
}
