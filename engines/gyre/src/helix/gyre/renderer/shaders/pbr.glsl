// Gyre's lit surfaces' shading, for a fragment stage, cribbed from helix-raylib's pbr.glsl: the metallic-roughness BRDF (Lambert's
// diffuse, GGX's highlight with Smith's height-correlated visibility and Schlick's Fresnel) under a draw's lights (lights.glsl) and the
// hemisphere lights, tone mapped (Khronos PBR Neutral) and encoded to sRGB (color.glsl).
#ifndef GYRE_PBR_GLSL
#define GYRE_PBR_GLSL
#include "color.glsl"
#include "lights.glsl"

#define GYRE_PI 3.14159265358979

vec3 gyreSchlick(vec3 f0, float cosine) {
    float f = pow(1.0 - cosine, 5.0);
    return f0 * (1.0 - f) + f;
}

// The GGX highlight for a light's direction l, the eye's v and the normal n.
vec3 gyreGgx(vec3 l, vec3 v, vec3 n, vec3 f0, float roughness) {
    float a = roughness * roughness, a2 = a * a;
    vec3 h = normalize(l + v);
    float nl = clamp(dot(n, l), 0.0, 1.0), nv = clamp(dot(n, v), 0.0, 1.0), nh = clamp(dot(n, h), 0.0, 1.0), vh = clamp(dot(v, h), 0.0, 1.0);
    float gv = nl * sqrt(a2 + (1.0 - a2) * nv * nv), gl = nv * sqrt(a2 + (1.0 - a2) * nl * nl);
    float visibility = 0.5 / max(gv + gl, 1e-6);
    float d = nh * nh * (a2 - 1.0) + 1.0;
    float distribution = a2 / (GYRE_PI * d * d);
    return gyreSchlick(f0, vh) * (visibility * distribution);
}

// A surface's lit color in sRGB: its base color and emission in linear light, its metallic and rough values, how much of the
// hemisphere lights reaches it, its place in the world and its normal, normalized. A white surface facing a light of intensity 1 is drawn at the light's color, before the tone mapping.
vec3 gyreShade(vec3 baseColor, float metallic, float roughness, float occlusion, vec3 emissive, vec3 position, vec3 n) {
    vec3 v = normalize(cameraPosition.xyz - position);
    roughness = clamp(roughness, 0.03, 1.0);
    vec3 f0 = mix(vec3(0.04), baseColor, metallic);
    vec3 diffuseColor = baseColor * (1.0 - metallic);
    vec3 color = gyreHemisphere(n) * (diffuseColor + f0) * occlusion;
    int count = int(lightCount + 0.5);
    for (int i = 0; i < GYRE_MAX_LIGHTS; i++) {
        if (i >= count)
            break;
        vec3 l = gyreLightDirection(i, position);
        vec3 irradiance = lightColors[i].rgb * clamp(dot(n, l), 0.0, 1.0) * gyreLightStrength(i, position);
#ifdef GYRE_LIGHT_SHADOW
        // The light's share reaching the point past the shadows' casters, when shadows.glsl is included before.
        irradiance *= GYRE_LIGHT_SHADOW(i, position, n);
#endif
        color += irradiance * (diffuseColor + GYRE_PI * gyreGgx(l, v, n, f0, roughness));
    }
    color += emissive;
    return gyreEncodeSrgb(clamp(gyreToneMap(color), 0.0, 1.0));
}

#endif
