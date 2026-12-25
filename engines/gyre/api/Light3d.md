# Light3d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/Light3d.hx`](../src/helix/gyre/Light3d.hx), `import helix.gyre.Light3d;`, extends `Node3d`

Represents a light placed in a layer: a `DirectionalLight3d`, a `PointLight3d` or a `SpotLight3d`. It lights the layer's nodes alone. A surface is lit by every light that reaches it.

A light that isn't visible, or is under a node that isn't, doesn't light anything. A light moved in fixed steps lights from its place drawn between its last two steps.

4 lights of any kind cast shadows in a layer at most, the first 4 in the layer's tree order with `castsShadows` set. A fifth light with `castsShadows` set is logged once and drawn without shadows. The layers of a scene share 24 shadow maps, a point light's six and another light's one, and a light whose maps don't fit after the earlier layers' is logged once and drawn without shadows.

```haxe
var color:Int
var intensity(default, set):Float
var specularIntensity(default, set):Float
var castsShadows(default, set):Bool
```

- `color`: Gets or sets the light's color, `0xAARRGGBB`. White by default. Its alpha is ignored.
- `intensity`: Gets or sets the light's intensity, 0 or more, clamped. 1 by default. At 1, a surface facing the light is drawn at its own color: under a point or spot light, 1 world unit away, and within a spot light's inner cone.
- `specularIntensity`: Gets or sets the intensity of the light's reflections on shiny surfaces, 0 or more, clamped. 1 by default. At 0, the light is drawn faster, and a metal isn't lit by it, as a metal only reflects.
- `castsShadows`: Gets or sets a value indicating whether shadows are cast by the light. False by default. Each kind states where its shadows are cast and what they cost.
  The shadows are cast by the models' opaque surfaces and fall on the lit surfaces, blended ones included. A surface blended by `Alpha` or `Add`, and a `Sprite3d`, doesn't cast.
