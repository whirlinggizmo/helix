# Light3d

[Back to the library](README.md)

*class* in [`libs/render/src/helix/render/Light3d.hx`](../src/helix/render/Light3d.hx), `import helix.render.Light3d;`

Represents a light that a `Batch3d` lights its lit materials with: a `DirectionalLight3d`, a `PointLight3d`, a `SpotLight3d` or a `HemisphereLight`.

An application creates its lights and places them in `Batch3d.lights`; each `begin` reads them as they are then. Its color is 0xAARRGGBB, its alpha ignored, decoded from sRGB and multiplied by its intensity into the light's radiance, which the shaders work in.

**Intensity** is in three.js's units, so a three.js layer passes its lights' through: a directional or hemisphere light's is the light falling on a surface facing it; a point or spot light's is that light at 1 world unit, falling off with the square of the distance. Every light starts at π, at which a white surface facing it (a point or spot light 1 unit away) appears white, as a surface's diffuse light is its light over π.

A directional, spot or point light casts shadows while `castsShadow` is set, as its `shadow` specifies; at most 4 lights of a batch cast, the first 4 casting in `lights`. A hemisphere light doesn't cast any.

**What links the lighting.** Creating a light, setting an ambient light (`Environment3d.setAmbient`), writing a lit `Material3d.shading`, an emissive color or a light map, or compiling a shader that reads the lighting links the lit shaders. An application that doesn't perform any of them doesn't link any of it, and a lit material there is drawn without any light leaving it: black, its alpha retained.

```haxe
var color:Int
var intensity(default, set):Float
var castsShadow(default, set):Bool
final shadow:LightShadow3d
```

- `color`: Gets or sets its color: white until set.
- `intensity`: Gets or sets its intensity, a multiplier of its color, in the units the class specifies: π until set. Below 0 is clamped to 0.
- `castsShadow`: Gets or sets a value indicating whether it casts shadows: false until set, as a shadow map costs a pass and memory. Ignored for a hemisphere light.
- `shadow`: Gets how its shadows are produced, while it casts them.
