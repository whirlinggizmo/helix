// Gyre's decals on a lit surface at DecalQuality.Full, for a fragment stage: each decal whose box contains the point laid on the surface before
// the lights reach it, in order, the last on top. A draw has the decals that reach its mesh (Decals), GYRE_DECALS_MOST at most.
//
// A decal is GYRE_DECAL_VECTORS vectors of gyreDecals:
// - three rows of the matrix from the world into its box, which is -0.5 to 0.5 along each axis, its y the way the picture is laid from;
// - its picture's layer (x), its normal map's or -1 (y) and its roughness or -1 for the surface's own (z);
// - its tint, linear, with its alpha;
// - the color its picture emits, linear.
#ifndef GYRE_DECALS_GLSL
#define GYRE_DECALS_GLSL
#include "color.glsl"

#define GYRE_DECALS_MOST 8
#define GYRE_DECAL_VECTORS 6
// The cosines between a surface and the way the picture is laid from at which a decal has faded out and is whole, as DecalCuts has them.
#define GYRE_DECAL_STEEP 0.25
#define GYRE_DECAL_FACING 0.6

uniform sampler2DArray gyreDecalPictures;
uniform vec4 gyreDecals[GYRE_DECALS_MOST * GYRE_DECAL_VECTORS];
// The draw's count of decals (x).
uniform vec4 gyreDecalCount;

// The surface at a position with the draw's decals laid on it. face is the surface's normal without its normal map, and n with it.
void gyreLayDecals(inout vec3 albedo, inout float metallic, inout float roughness, inout vec3 emissive, inout vec3 n, vec3 position, vec3 face) {
    vec3 px = dFdx(position), py = dFdy(position);
    if (dot(face, face) < 1e-12)
        face = cross(px, py);
    face = normalize(face);
    int count = int(gyreDecalCount.x);
    for (int i = 0; i < count; i++) {
        int at = i * GYRE_DECAL_VECTORS;
        vec4 across = gyreDecals[at], up = gyreDecals[at + 1], down = gyreDecals[at + 2];
        vec4 here = vec4(position, 1.0);
        vec3 inside = vec3(dot(across, here), dot(up, here), dot(down, here));
        vec3 past = abs(inside);
        if (max(past.x, max(past.y, past.z)) > 0.5)
            continue;
        // Whole on what faces the picture, and faded out on what is steep to it.
        float cover = smoothstep(GYRE_DECAL_STEEP, GYRE_DECAL_FACING, dot(up.xyz, face) * inversesqrt(dot(up.xyz, up.xyz)));
        vec4 kind = gyreDecals[at + 3], tint = gyreDecals[at + 4];
        // The gradients stated, as a lookup that derives them in a branch the pixel decides is undefined.
        vec2 uv = inside.xz + 0.5;
        vec2 dx = vec2(dot(across.xyz, px), dot(down.xyz, px)), dy = vec2(dot(across.xyz, py), dot(down.xyz, py));
        vec4 texel = textureGrad(gyreDecalPictures, vec3(uv, kind.x), dx, dy);
        vec3 color = gyreDecodeSrgb(texel.rgb);
        cover *= texel.a * tint.a;
        albedo = mix(albedo, color * tint.rgb, cover);
        metallic *= 1.0 - cover;
        if (kind.z >= 0.0)
            roughness = mix(roughness, kind.z, cover);
        emissive = mix(emissive, color * gyreDecals[at + 5].rgb, cover);
        if (kind.y >= 0.0) {
            vec2 bump = textureGrad(gyreDecalPictures, vec3(uv, kind.y), dx, dy).xy * 2.0 - 1.0;
            n = normalize(n + (normalize(across.xyz) * bump.x - normalize(down.xyz) * bump.y) * cover);
        }
    }
}

#endif
