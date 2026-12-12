# PointLight3d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/PointLight3d.hx`](../src/helix/gyre/PointLight3d.hx), `import helix.gyre.PointLight3d;`, extends `Light3d`

Represents a light shining every way from one place, such as a lamp or a torch.

Its position is the node's. Its rotation is ignored. The light dims with the square of the distance and fades to zero at its `range`. Each draw is lit by the 8 lights reaching its bounds most, scored by brightness (color times intensity) and by the falloff at the bounds' nearest point. A short `range` on each of many lamps lights each draw by the lamps near it.

With `castsShadows`, shadows are cast every way out to `range`, rendered as six faces, at about six times a directional light's cost.

```haxe
function new()
var range(default, set):Float
```

- `new`: Creates a white light at an intensity of 1, reaching 10 world units.
- `range`: Gets or sets how far the light reaches, in world units, more than 0, clamped. 10 by default. A draw whose bounds lie past the range isn't lit by the light.
