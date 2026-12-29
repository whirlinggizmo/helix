// <helix/raylib/shaders/pbr.glsl>: a metallic-roughness surface lit by rlights' lights, for a fragment stage.
//
// It includes <helix/raylib/shaders/lights.glsl>, so it declares the same uniforms, set the same way: the lights, and the material's
// emissiveColor, modelEmissiveColor and alphaCutoff. It also declares the material's metallicValue and roughnessValue, written by each
// draw: maps[MATERIAL_MAP_METALNESS].value and maps[MATERIAL_MAP_ROUGHNESS].value, as LoadModel reads a glTF's factors.
//
// vec3 helixDecodeSrgb(vec3 color) converts sRGB to linear. vec3 helixEncodeSrgb(vec3 linear) converts back.
//
// vec4 helixPbr(vec4 baseColor, float metallic, float roughness, float occlusion, vec3 emissive, vec3 fragPosition, vec3 normal)
// returns the fragment's lit color, tone mapped (Khronos PBR Neutral) and encoded to sRGB. Its alpha is baseColor's. Colors in the usual
// range come out as authored, and brighter light rolls off toward white instead of clipping. emissive is the light the material gives
// off (emissiveColor, times an emission map's texels when the shader has one), and helixPbr adds modelEmissiveColor to it. A fragment
// whose baseColor alpha is below alphaCutoff is discarded.
//
// Its inputs are linear, as a glTF's factors are. Decode a texel from an sRGB image first. fragPosition is in world space. normal
// needn't be normalized.
//
// A point or spot light dims with distance, and a spot light fades across its cone, as in lights.glsl. A light casting shadows is
// shadowed (<helix/raylib/shaders/shadows.glsl>, which lights.glsl includes).
//
// vec3 helixToneMap(vec3 color) tone maps a linear color, as helixPbr does.
//
// LoadPbrShader (helix.raylib.extras.Lighting) is built on it. A fragment stage of the application's own lights with it like this:
//
//     #version 330
//     #include <helix/raylib/shaders/pbr.glsl>
//     in vec3 fragPosition;
//     in vec2 fragTexCoord;
//     in vec4 fragColor;
//     in vec3 fragNormal;
//     uniform sampler2D texture0;
//     uniform vec4 colDiffuse;
//     out vec4 finalColor;
//     void main() {
//         vec4 texel = texture(texture0, fragTexCoord);
//         vec4 base = vec4(helixDecodeSrgb(texel.rgb), texel.a)*colDiffuse*fragColor;
//         finalColor = helixPbr(base, metallicValue, roughnessValue, 1.0, emissiveColor, fragPosition, fragNormal);
//     }
#ifndef HELIX_RAYLIB_SHADERS_PBR_GLSL
#define HELIX_RAYLIB_SHADERS_PBR_GLSL
#include <helix/raylib/shaders/lights.glsl>

uniform float metallicValue;
uniform float roughnessValue;

#define HELIX_PI 3.14159265358979

vec3 helixDecodeSrgb(vec3 color) {
    return mix(color/12.92, pow((color + 0.055)/1.055, vec3(2.4)), step(0.04045, color));
}

vec3 helixEncodeSrgb(vec3 linear) {
    return mix(linear*12.92, 1.055*pow(linear, vec3(1.0/2.4)) - 0.055, step(0.0031308, linear));
}

// Schlick's Fresnel: f0 at a straight look, white at a glancing one.
vec3 helixSchlick(vec3 f0, float cosine) {
    float f = pow(1.0 - cosine, 5.0);
    return f0*(1.0 - f) + f;
}

// The GGX specular lobe: its distribution, Smith's height-correlated visibility and Schlick's Fresnel, for a light's direction l, the
// eye's v and the normal n.
vec3 helixGgx(vec3 l, vec3 v, vec3 n, vec3 f0, float roughness) {
    float a = roughness*roughness, a2 = a*a;
    vec3 h = normalize(l + v);
    float nl = clamp(dot(n, l), 0.0, 1.0), nv = clamp(dot(n, v), 0.0, 1.0), nh = clamp(dot(n, h), 0.0, 1.0), vh = clamp(dot(v, h), 0.0, 1.0);
    float gv = nl*sqrt(a2 + (1.0 - a2)*nv*nv), gl = nv*sqrt(a2 + (1.0 - a2)*nl*nl);
    float visibility = 0.5/max(gv + gl, 1e-6);
    float d = nh*nh*(a2 - 1.0) + 1.0;
    float distribution = a2/(HELIX_PI*d*d);
    return helixSchlick(f0, vh)*(visibility*distribution);
}

// Khronos PBR Neutral tone mapping: colors in the usual range preserved as authored, brighter light rolled off toward white instead of
// clipped.
vec3 helixToneMap(vec3 color) {
    const float startCompression = 0.76;
    const float desaturation = 0.15;
    float x = min(color.r, min(color.g, color.b));
    float offset = x < 0.08 ? x - 6.25*x*x : 0.04;
    color -= offset;
    float peak = max(color.r, max(color.g, color.b));
    if (peak < startCompression)
        return color;
    const float d = 1.0 - startCompression;
    float newPeak = 1.0 - d*d/(peak + d - startCompression);
    color *= newPeak/peak;
    float g = 1.0 - 1.0/(desaturation*(peak - newPeak) + 1.0);
    return mix(color, vec3(newPeak), g);
}

vec4 helixPbr(vec4 baseColor, float metallic, float roughness, float occlusion, vec3 emissive, vec3 fragPosition, vec3 normal) {
    if (baseColor.a < alphaCutoff)
        discard;
    vec3 n = normalize(normal);
    vec3 v = normalize(viewPos - fragPosition);
    metallic = clamp(metallic, 0.0, 1.0);
    roughness = clamp(roughness, 0.03, 1.0);
    vec3 f0 = mix(vec3(0.04), baseColor.rgb, metallic);
    vec3 diffuseColor = baseColor.rgb*(1.0 - metallic);
    vec3 color = (ambient.rgb/10.0)*(diffuseColor + f0)*occlusion;
    for (int i = 0; i < MAX_LIGHTS; i++) {
        if (lights[i].enabled == 1) {
            vec3 l = helixLightDirection(i, fragPosition);
            // A white surface facing the light displays its color: the BRDF scaled by pi.
            vec3 irradiance = lights[i].color.rgb*clamp(dot(n, l), 0.0, 1.0)*helixLightStrength(i, fragPosition)*helixShadow(i, fragPosition, n);
            color += irradiance*diffuseColor;
            if (lights[i].specular > 0.0)
                color += irradiance*(lights[i].specular*HELIX_PI*helixGgx(l, v, n, f0, roughness));
        }
    }
    color += emissive + modelEmissiveColor;
    return vec4(helixEncodeSrgb(clamp(helixToneMap(color), 0.0, 1.0)), baseColor.a);
}

#endif
