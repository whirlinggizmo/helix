// Gyre's particles' vertex stage, for particle.vert and lit_particle.vert: an emitter's particles drawn as instances of one quad facing
// the camera, each computed from its age. A particle's record is three texels of particleRecords, written once at its birth: where (xyz)
// and when (w) it was born, counted from the emitter's epoch; its velocity (xyz) and its lifetime (w); and its color at birth as a whole
// number of 24 bits, its alpha in 8 bits plus 256 times its picture, its size as a share of the emitter's, and its angle. Its instance's
// number counts from the emitter's oldest particle, and a particle that isn't alive is placed outside the view. After lights.glsl and
// color.glsl, each particle is lit at its middle.
in float particleCorner;
in float particleIndex;
out vec2 fragDot;
out vec2 fragTexCoord;
out vec4 fragColor;
uniform mat4 viewProjection;
uniform sampler2D particleRecords;
// xyz: the camera's right; w: the oldest particle's slot.
uniform vec4 particleRight;
// xyz: the camera's up; w: the emitter's capacity, its slots.
uniform vec4 particleUp;
// x: the emitter's clock now, from its epoch; y: the particles' size; z: the acceleration on y; w: the particles a row of the records
// contains.
uniform vec4 particleClock;
// The particles' color at the end of their lives.
uniform vec4 particleEndColor;
// x: the particles' size at the end of their lives, as a share of their size; y: the drag; z: the seconds of its motion a particle is
// stretched along; w: the share of its life it fades in over.
uniform vec4 particleChange;
// x: the texture's pictures across; y: those down; z: the first of the emitter's; w: how many it plays over a life, or 0 when each
// particle has the one of its record.
uniform vec4 particleSheet;
// xy: half a texel, as a share of a picture, which its edges are read inside of; z: a picture's height over its width.
uniform vec4 particlePictured;

#ifdef GYRE_LIGHTS_GLSL
// The light a puff has at a point, in sRGB: the hemisphere lights whole, from every side alike, and half of what each other light gives a
// surface facing it, divided by its brightest channel when that is past 1.
vec3 gyrePuffLight(vec3 position) {
    vec3 light = 0.5 * (skyLight.rgb + groundLight.rgb);
    if (gyreLightsLayers(lightLayers.xy))
        light += 0.5 * sunColor.rgb;
    ivec2 list = gyreLightList(position);
    int directional = int(lightCounts.x);
#ifdef GYRE_LIGHT_VOLUME
    bool baked = gyreInVolume(position);
    if (baked) {
        vec3 color, toward;
        gyreReadVolume(position, vec3(0.0), color, toward);
        light += 0.5 * color;
    }
#endif
    for (int i = -directional; i < list.y; i++) {
        int index = i < 0 ? i + directional : gyreLightEntry(list.x + i);
#ifdef GYRE_LIGHT_VOLUME
        if (baked && (index >= int(lightVolumeLights.y) || index >= int(lightVolumeLights.x) && index < int(lightCounts.y)))
            continue;
#endif
        light += 0.5 * gyreReadLight(index, position).color;
    }
    light *= gyreOutput.x;
    return gyreEncodeSrgb(light / max(1.0, max(light.r, max(light.g, light.b))));
}
#endif

void main() {
    int capacity = int(particleUp.w + 0.5);
    int slot = (int(particleRight.w + 0.5) + int(particleIndex + 0.5)) % capacity;
    int row = int(particleClock.w + 0.5);
    ivec2 at = ivec2(slot % row * 3, slot / row);
    vec4 born = texelFetch(particleRecords, at, 0);
    vec4 motion = texelFetch(particleRecords, at + ivec2(1, 0), 0);
    vec4 look = texelFetch(particleRecords, at + ivec2(2, 0), 0);
    float age = particleClock.x - born.w;
    if (age < 0.0 || age >= motion.w) {
        gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
        fragDot = vec2(0.0);
        fragTexCoord = vec2(0.0);
        fragColor = vec4(0.0);
        return;
    }
    // How long the particle would have moved at its first speed to be where it is, and how far gravity moved it, as Emitters.settle.
    float drag = particleChange.y, moved = age, fallen = 0.5 * age * age;
    if (drag > 0.001) {
        moved = (1.0 - exp(-drag * age)) / drag;
        fallen = (age - moved) / drag;
    }
    vec3 position = born.xyz + motion.xyz * moved + vec3(0.0, particleClock.z * fallen, 0.0);
    // The corner this vertex is, 0 to 3: the top left, the bottom left, the bottom right and the top right; the first, second and third
    // corners, then the first, third and fourth, form the two triangles.
    int corner = int(particleCorner + 0.5);
    vec2 side = vec2(corner < 2 ? -1.0 : 1.0, (corner == 0 || corner == 3) ? 1.0 : -1.0);
    fragDot = side;
    float spent = age / motion.w;
    // Whole numbers, exact: half of one more would round past the last a float has.
    int rgb = int(look.x), code = int(look.y);
    vec4 color = vec4(float(rgb >> 16), float((rgb >> 8) & 255), float(rgb & 255), float(code & 255)) / 255.0;
    float fadeIn = particleChange.w;
    if (spent < fadeIn)
        color.a *= spent / fadeIn;
    else
        color = mix(color, particleEndColor, (spent - fadeIn) / max(1.0 - fadeIn, 1e-6));
#ifdef GYRE_LIGHTS_GLSL
    color.rgb *= gyrePuffLight(position);
#endif
    fragColor = color;
    int count = int(particleSheet.w + 0.5), columns = int(particleSheet.x + 0.5);
    int picture = count > 0 ? int(particleSheet.z + 0.5) + min(int(spent * float(count)), count - 1) : code >> 8;
    vec2 inside = mix(particlePictured.xy, 1.0 - particlePictured.xy, vec2(side.x, -side.y) * 0.5 + 0.5);
    fragTexCoord = (vec2(float(picture % columns), float(picture / columns)) + inside) / particleSheet.xy;
    // The way the picture's top points across the view, right and up: turned by its angle, or the way it moves, longer by that.
    vec2 halfSize = 0.5 * particleClock.y * look.z * mix(1.0, particleChange.x, spent) * vec2(1.0, particlePictured.z);
    vec2 along = vec2(-sin(look.w), cos(look.w));
    if (particleChange.z > 0.0) {
        vec3 velocity = motion.xyz * (1.0 - drag * moved) + vec3(0.0, particleClock.z * moved, 0.0);
        vec2 across = vec2(dot(velocity, particleRight.xyz), dot(velocity, particleUp.xyz));
        float speed = length(across);
        along = speed > 1e-6 ? across / speed : vec2(0.0, 1.0);
        halfSize.y += 0.5 * speed * particleChange.z;
    }
    vec2 offset = vec2(along.y, -along.x) * (side.x * halfSize.x) + along * (side.y * halfSize.y);
    gl_Position = viewProjection * vec4(position + particleRight.xyz * offset.x + particleUp.xyz * offset.y, 1.0);
}
