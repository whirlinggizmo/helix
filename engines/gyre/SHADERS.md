# Shaders

A surface shader changes how a material looks: a dissolve, a painted pattern, grass in the wind. It is one GLSL file, compiled into Gyre's
own programs while the application builds, so its surface is still skinned, instanced, lit and shadowed.
[examples/shaders](examples/shaders/) has a dissolve, painted bands and wind.

```glsl
instance uniform float amount;

void surface(inout Surface s) {
    if (fract(sin(dot(floor(s.modelPosition * 4.0), vec3(12.9, 78.2, 37.7))) * 43758.5) < amount)
        discard;
}
```

```haxe
var dissolve = resources.createShader(Material3d.compileSurface("shaders/dissolve.glsl"));
var material = resources.createMaterial3d(dissolve);
material.resource.setShaderValue("amount", .35); // every model that doesn't set its own
model.setShaderValue("amount", .8); // this model alone, still one draw with the others
```

## The surface

Every file has `void surface(inout Surface s)`, called for each pixel. The material's textures are read into `s` already.

The function changes:

| Field | What it is |
| --- | --- |
| `s.albedo` | the color, in linear light |
| `s.alpha` | the opacity |
| `s.normal` | the normal in the world, normalized |
| `s.metallic`, `s.roughness` | the material's values, 0 to 1 |
| `s.occlusion` | how much of the surrounding light reaches it |
| `s.emissive` | the light it gives off, linear, added after the lights; past 1 it glows where the layer has a bloom |

It reads:

| Name | What it is |
| --- | --- |
| `s.worldPosition` | the point in the world |
| `s.modelPosition` | the point in the model's space, before the skinning and `vertex`, so a pattern stays on a moving surface |
| `s.uv` | the texture coordinates |
| `s.cameraPosition` | the camera's place in the world |
| `gyre_time()` | the seconds played |
| `gyre_in_shadow_pass()` | whether the surface is drawn into a shadow map |

A `discard` cuts the shadow too. One executed only where `gyre_in_shadow_pass()` is false leaves the shadow whole, for a wall opened on the
screen.

## Moving vertices

An optional `void vertex(inout vec3 position, inout vec3 normal)` moves each vertex in the model's space, after the skinning. The shadow
follows it.

## Uniforms

A shader's own uniforms are `float`, `vec3` or `vec4`, and one that isn't set is 0. `setShaderColor` sets a `vec4` from a `0xAARRGGBB` color, in
place of `setShaderValue`.

- **`uniform`** is the material's: `Material3d.setShaderValue` sets it for every model that uses the material.
- **`instance uniform`** is each model's: `Model3d.setShaderValue` sets it for that model alone, and models with different values are still
  one instanced draw. A model that doesn't set it uses the material's value. A model bound to another's skeleton uses the other's.

A shader's instance uniforms contain four floats in all, as a `float` and a `vec3`, or one `vec4`.

## Textures

A shader has up to three textures of its own, each a `uniform sampler2D`, set by `Material3d.setShaderTexture`:

```glsl
uniform sampler2D noise;

void surface(inout Surface s) {
    float n = texture(noise, s.modelPosition.xy * 2.0).r;
    s.albedo *= mix(0.4, 1.0, n);
}
```

```haxe
material.resource.setShaderTexture("noise", resources.loadImageData("noise.png"));
```

- It is filtered linearly between its mipmaps, and repeated past its edges. `textureLod(noise, uv, 0.0)` reads it without its mipmaps.
- Its texels are read as stored, so a color picture's are sRGB, and `s.albedo` is linear.
- The surface isn't drawn while a texture loads. One that isn't set, or whose load failed, is white.
- It is read in `surface`, and `vertex` can't read one.

## Selecting lines with #ifdef

The file is compiled once for each kind of draw, and each defines the names that describe it:

| Name | Defined while |
| --- | --- |
| `HELIX_VERTEX` | the vertex stage is compiled |
| `HELIX_FRAGMENT` | the fragment stage is compiled |
| `GYRE_LIT` | the material is lit |
| `GYRE_SKINNED` | the mesh is skinned |
| `GYRE_SHADOW_PASS` | the surface is drawn into a shadow map |
| `GYRE_RECEIVES_SHADOWS` | the surface is drawn with the lights' shadows |

A test of the stage is seldom necessary: `discard`, `gl_FragCoord` and the derivatives compile in both.

## What stops the build

The message names the file, and the line where one is known.

- a uniform block of the file's own, a texture that isn't a `sampler2D`, or a fifth one;
- a texture read in `vertex`;
- more than four floats of instance uniforms;
- instance uniforms that differ between two kinds of draw, as one declared inside an `#ifdef` does.
