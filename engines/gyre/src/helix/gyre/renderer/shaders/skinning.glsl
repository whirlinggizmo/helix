// Gyre's skinning, for a vertex stage: each vertex moved by up to four bones of the frame's bone palette, a data texture of three
// texels a bone (its affine skin matrix's x, y and z rows), 64 bones a row. A skinned mesh's vertices carry their skin's bones
// (vertexJoints, 0 to 65535 over 65535) and their weights (vertexWeights), and the instance its model's first bone in the palette
// (instanceBone).
#ifndef GYRE_SKINNING_GLSL
#define GYRE_SKINNING_GLSL

in vec4 vertexJoints;
in vec4 vertexWeights;
in float instanceBone;
uniform sampler2D bonePalette;

// A bone's three rows, read from the palette, added to the vertex's rows by its weight: the bone is the instance's first bone plus
// the vertex's joint.
void gyreAddBone(float joint, float weight, inout vec4 row0, inout vec4 row1, inout vec4 row2) {
    int bone = int(instanceBone + 0.5) + int(joint * 65535.0 + 0.5);
    ivec2 at = ivec2(bone % 64 * 3, bone / 64);
    row0 += texelFetch(bonePalette, at, 0) * weight;
    row1 += texelFetch(bonePalette, at + ivec2(1, 0), 0) * weight;
    row2 += texelFetch(bonePalette, at + ivec2(2, 0), 0) * weight;
}

// The vertex's skin matrix: its bones' rows added by their weights, in the model's space, built by its columns with a last row of
// 0, 0, 0, 1.
mat4 gyreSkin() {
    vec4 row0 = vec4(0.0), row1 = vec4(0.0), row2 = vec4(0.0);
    gyreAddBone(vertexJoints.x, vertexWeights.x, row0, row1, row2);
    gyreAddBone(vertexJoints.y, vertexWeights.y, row0, row1, row2);
    gyreAddBone(vertexJoints.z, vertexWeights.z, row0, row1, row2);
    gyreAddBone(vertexJoints.w, vertexWeights.w, row0, row1, row2);
    return mat4(row0.x, row1.x, row2.x, 0.0, row0.y, row1.y, row2.y, 0.0, row0.z, row1.z, row2.z, 0.0, row0.w, row1.w, row2.w, 1.0);
}

// A normal moved by a skin matrix through its cofactors, which a scale doesn't skew, not normalized.
vec3 gyreSkinNormal(mat4 skin, vec3 normal) {
    vec3 a = skin[0].xyz, b = skin[1].xyz, c = skin[2].xyz;
    vec3 n = mat3(cross(b, c), cross(c, a), cross(a, b)) * normal;
    return dot(a, cross(b, c)) < 0.0 ? -n : n;
}

#endif
