# SpotLight3d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/SpotLight3d.hx`](../src/helix/gyre/SpotLight3d.hx), `import helix.gyre.SpotLight3d;`, extends `Light3d`

Represents a light shining in a cone from one place, such as a flashlight or a stage light.

Its position is the node's, and its direction is the node's forward direction, which is set with `transform.lookAt`. The cone is full within `innerAngle` and fades to zero at `outerAngle`. The light dims with the square of the distance and fades to zero at its `range`. Each draw is lit by the 8 lights reaching its bounds most, scored by brightness (color times intensity), by the falloff at the bounds' nearest point, and by the cone.

With `castsShadows`, shadows are cast within the cone out to `range`, at the cost of one depth pass.

```haxe
function new()
var range(default, set):Float
var innerAngle(default, set):Float
var outerAngle(default, set):Float
```

- `new`: Creates a white light at an intensity of 1, reaching 10 world units, pointing down, its cone full to π/6 and fading out at π/4.
- `range`: Gets or sets how far the light reaches, in world units, more than 0, clamped. 10 by default. A draw whose bounds lie past the range isn't lit by the light.
- `innerAngle`: Gets or sets the angle from the cone's middle within which the light is full, in radians, from 0 to `outerAngle`, clamped. π/6 by default.
- `outerAngle`: Gets or sets the angle from the cone's middle at which the light fades to zero, in radians, from 0 to just under π/2, clamped. π/4 by default.
