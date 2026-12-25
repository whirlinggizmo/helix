# PointLight3d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/PointLight3d.hx`](../src/helix/gyre/PointLight3d.hx), `import helix.gyre.PointLight3d;`, extends `Light3d`

Represents a light shining every way from one place, such as a lamp or a torch.

Its position is the node's. Its rotation is ignored. The light dims with the square of the distance and fades to zero at its `range`. Many lamps are drawn faster with a short `range` on each, as a surface is lit by the lamps it is within range of.

With `castsShadows`, shadows are cast every way out to `range`, rendered as six faces, at about six times a directional light's cost.

```haxe
function new()
var range(default, set):Float
```

- `new`: Creates a white light at an intensity of 1, reaching 10 world units.
- `range`: Gets or sets how far the light reaches, in world units, more than 0, clamped. 10 by default. A surface past the range isn't lit by the light.
