// Gyre's instances, for a vertex stage: each instance a record of its world matrix's top three rows, its tint, its first bone and
// its surface shader's instance values (72 bytes), read as instanceRow0 to instanceRow2 and instanceTint. The first bone is read by
// skinning.glsl (instanceBone), and the instance values by a surface shader's templates (instanceValues).
#ifndef GYRE_INSTANCING_GLSL
#define GYRE_INSTANCING_GLSL

in vec4 instanceRow0;
in vec4 instanceRow1;
in vec4 instanceRow2;
in vec4 instanceTint;

// A position in the model's space placed in the world.
vec3 gyreInstancePosition(vec3 position) {
    vec4 p = vec4(position, 1.0);
    return vec3(dot(instanceRow0, p), dot(instanceRow1, p), dot(instanceRow2, p));
}

// A normal in the model's space turned into the world through the matrix's cofactors, which a scale doesn't skew, not normalized.
// The cofactors carry the determinant's sign, so a mirroring matrix's are negated, and the normal still faces out.
vec3 gyreInstanceNormal(vec3 normal) {
    vec3 c0 = vec3(instanceRow0.x, instanceRow1.x, instanceRow2.x);
    vec3 c1 = vec3(instanceRow0.y, instanceRow1.y, instanceRow2.y);
    vec3 c2 = vec3(instanceRow0.z, instanceRow1.z, instanceRow2.z);
    vec3 n = cross(c1, c2) * normal.x + cross(c2, c0) * normal.y + cross(c0, c1) * normal.z;
    return dot(c0, cross(c1, c2)) < 0.0 ? -n : n;
}

#endif
