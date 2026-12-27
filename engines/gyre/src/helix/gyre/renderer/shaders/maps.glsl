// The textures of a lit material besides its base color's, for a fragment stage: the metallic and rough values (blue and green), the
// normal map and the occlusion (red), all linear, and the emission, in sRGB. A surface without one of them is drawn with a white texel in its place, and with a
// scale of 0 for the normal map (surfaceMaterial's z). surfaceMaterial's w is the occlusion's strength.
#ifndef GYRE_MAPS_GLSL
#define GYRE_MAPS_GLSL

uniform sampler2D surfaceMetallicRoughness;
uniform sampler2D surfaceNormal;
uniform sampler2D surfaceOcclusion;
uniform sampler2D surfaceEmission;

// The normal n bent by the normal map: x along the image, y up it, z along n. The image's directions on the surface are computed from how
// the position and the texture coordinate change between pixels, so the mesh doesn't need tangents, and an image mirrored on a side of
// the mesh is right on both. Where the texture coordinate doesn't change, n is returned.
vec3 gyreMapNormal(vec3 n, vec3 position, vec2 uv, float scale) {
    vec3 bent = texture(surfaceNormal, uv).xyz * 2.0 - 1.0;
    vec3 px = dFdx(position), py = dFdy(position);
    vec2 ux = dFdx(uv), uy = dFdy(uv);
    vec3 a = cross(py, n), b = cross(n, px);
    // The side of n the pixels' axes turn on, which differs between the platforms' framebuffers.
    float side = dot(px, a) < 0.0 ? -1.0 : 1.0;
    vec3 along = (a * ux.x + b * uy.x) * side, down = (a * ux.y + b * uy.y) * side;
    float most = max(dot(along, along), dot(down, down));
    if (most < 1e-20)
        return n;
    vec3 result = (along * bent.x - down * bent.y) * (scale * inversesqrt(most)) + n * bent.z;
    return dot(result, result) < 1e-12 ? n : normalize(result);
}

#endif
