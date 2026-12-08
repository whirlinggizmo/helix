// Gyre's skinning, for a vertex stage: each vertex moved by up to four bones of the frame's bone palette, a data texture of four
// texels a bone (its matrix's columns), 64 bones a row. A skinned mesh's vertices carry their skin's bones (vertexJoints, 0 to 65535
// over 65535) and their weights (vertexWeights), and the instance its model's first bone in the palette (instanceBone).
#ifndef GYRE_SKINNING_GLSL
#define GYRE_SKINNING_GLSL

in vec4 vertexJoints;
in vec4 vertexWeights;
in float instanceBone;
uniform sampler2D bonePalette;

// A bone's matrix: the instance's first bone plus the vertex's joint, read from the palette.
mat4 gyreBone(float joint) {
    int bone = int(instanceBone + 0.5) + int(joint * 65535.0 + 0.5);
    ivec2 at = ivec2(bone % 64 * 4, bone / 64);
    return mat4(texelFetch(bonePalette, at, 0), texelFetch(bonePalette, at + ivec2(1, 0), 0), texelFetch(bonePalette, at + ivec2(2, 0), 0),
        texelFetch(bonePalette, at + ivec2(3, 0), 0));
}

// The vertex's skin matrix: its bones' matrices by their weights, in the model's space.
mat4 gyreSkin() {
    return gyreBone(vertexJoints.x) * vertexWeights.x + gyreBone(vertexJoints.y) * vertexWeights.y + gyreBone(vertexJoints.z) * vertexWeights.z
        + gyreBone(vertexJoints.w) * vertexWeights.w;
}

// A normal moved by a skin matrix through its cofactors, which a scale doesn't skew, not normalized.
vec3 gyreSkinNormal(mat4 skin, vec3 normal) {
    vec3 a = skin[0].xyz, b = skin[1].xyz, c = skin[2].xyz;
    vec3 n = mat3(cross(b, c), cross(c, a), cross(a, b)) * normal;
    return dot(a, cross(b, c)) < 0.0 ? -n : n;
}

#endif
