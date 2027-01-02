// Gyre's lit surfaces' shading, for a fragment stage, cribbed from helix-raylib's pbr.glsl: the metallic-roughness BRDF (Lambert's
// diffuse, GGX's highlight with Smith's height-correlated visibility and Schlick's Fresnel) under the lights reaching the pixel (lights.glsl) and the
// hemisphere lights, tone mapped (Khronos PBR Neutral) and encoded to sRGB (color.glsl).
#ifndef GYRE_PBR_GLSL
#define GYRE_PBR_GLSL
#include "color.glsl"
#include "lights.glsl"
#include "output.glsl"

#define GYRE_PI 3.14159265358979

vec3 gyreSchlick(vec3 f0, float cosine) {
    float c = 1.0 - cosine, c2 = c * c, f = c2 * c2 * c;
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

// What a lit surface writes (output.glsl): its base color and emission in linear light, its metallic and rough values, how much of the
// hemisphere lights reaches it, its place in the world and its normal, normalized. A white surface facing a light of intensity 1 is drawn at the light's color, before the exposure and the tone mapping.
vec4 gyreShade(vec3 baseColor, float metallic, float roughness, float occlusion, vec3 emissive, vec3 position, vec3 n, float opacity) {
    ivec2 list = gyreLightList(position);
#ifdef GYRE_LIGHT_SHADOWS
    // How much of each casting light reaches the point past the shadows' casters, when shadows.glsl is included before.
    GyreShadows shadows = GYRE_LIGHT_SHADOWS(list, position, n);
#endif
#ifdef GYRE_ONE_SHADOW
    // The casting light's color on the surface, before its shadow. The shadow is looked up once the lights are added, where the light reaches: an
    // Intel UHD 630 draws a lit pixel faster so than with the shadow looked up first. With 4 casting lights it is slower.
    vec3 casterColor = vec3(0.0);
#endif
    vec3 v = normalize(cameraPosition.xyz - position);
    roughness = clamp(roughness, 0.03, 1.0);
    vec3 f0 = mix(vec3(0.04), baseColor, metallic);
    vec3 diffuseColor = baseColor * (1.0 - metallic);
    vec3 color = gyreHemisphere(n) * (diffuseColor + f0) * occlusion;
#ifdef GYRE_LIGHT_VOLUME
    // The baked lights: a metal is lit as if it were rough, since they don't have highlights.
    bool baked = gyreInVolume(position);
    if (baked)
        color += gyreBakedLight(position, n) * baseColor;
#endif
    // The sun.
    if (sunColor.r + sunColor.g + sunColor.b > 0.0 && gyreLightsLayers(lightLayers.xy)) {
        vec3 irradiance = sunColor.rgb * clamp(dot(n, sunDirection.xyz), 0.0, 1.0);
#ifdef GYRE_LIGHT_SHADOWS
        if (sunDirection.w > 0.0)
            irradiance *= gyreShadowOf(shadows, int(sunDirection.w + 0.5) - 1);
#endif
        vec3 lit = irradiance * (diffuseColor + GYRE_PI * sunColor.w * gyreGgx(sunDirection.xyz, v, n, f0, roughness));
#ifdef GYRE_ONE_SHADOW
        if (sunDirection.w > 0.0)
            casterColor = lit;
        else
#endif
            color += lit;
    }
    // The other directional lights, then the list's spot lights and point lights with shadows. The list's other point lights, which are most
    // lights, are in a loop of their own: a compiler may fold a rare light's branches into the work of every light in its loop.
    int directional = int(lightCounts.x), points = int(lightCounts.y), i = -directional;
    for (; i < list.y; i++) {
        int index = i < 0 ? i + directional : gyreLightEntry(list.x + i);
        if (index >= points)
            break;
#ifdef GYRE_LIGHT_VOLUME
        if (baked && index >= int(lightVolumeLights.x))
            continue;
#endif
        GyreLight light = gyreReadLight(index, position);
        vec3 irradiance = light.color * clamp(dot(n, light.toward), 0.0, 1.0);
#ifdef GYRE_LIGHT_SHADOWS
        if (light.caster >= 0)
            irradiance *= gyreShadowOf(shadows, light.caster);
#endif
        vec3 lit = irradiance * (diffuseColor + GYRE_PI * light.specular * gyreGgx(light.toward, v, n, f0, roughness));
#ifdef GYRE_ONE_SHADOW
        if (light.caster >= 0)
            casterColor = lit;
        else
#endif
            color += lit;
    }
    vec4 entries = gyreLightEntries(list.x + i);
    for (; i < list.y; i++) {
        int entry = list.x + i;
        if ((entry & 3) == 0)
            entries = gyreLightEntries(entry);
        int at = gyreLightEntryIn(entries, entry) * GYRE_LIGHT_TEXELS;
#ifdef GYRE_LIGHT_VOLUME
        if (baked && at >= int(lightVolumeLights.y) * GYRE_LIGHT_TEXELS)
            break;
#endif
        vec4 place = gyreLightTexel(at);
        vec3 to = place.xyz - position;
        float d2 = dot(to, to), share = d2 * place.w, facing = dot(n, to);
        // Past its range, or behind the surface.
        if (share >= 1.0 || facing <= 0.0)
            continue;
        vec4 light = gyreLightTexel(at + 1);
        float nearness = inversesqrt(max(d2, 0.0001));
        vec3 irradiance = light.rgb * (facing * nearness * gyreFalloff(nearness * nearness, share));
        color += irradiance * diffuseColor;
        if (light.w <= 0.0)
            continue;
        color += irradiance * GYRE_PI * light.w * gyreGgx(to * nearness, v, n, f0, roughness);
    }
#ifdef GYRE_ONE_SHADOW
    if (casterColor.r + casterColor.g + casterColor.b > 0.0)
        color += casterColor * gyreShadow(0, position, n);
#endif
    color = (color + emissive) * gyreOutput.x;
    return gyreWrite(gyreEncodeSrgb(clamp(mix(color, gyreToneMap(color), gyreToned), 0.0, 1.0)), color, opacity);
}

#endif
