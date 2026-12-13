# PointLight3d

[Back to the library](README.md)

*class* in [`libs/render/src/helix/render/PointLight3d.hx`](../src/helix/render/PointLight3d.hx), `import helix.render.PointLight3d;`, extends `Light3d`
Types of other libraries it names: [`import helix.math.Vector3;`](../../math/api/Vector3.md).


Represents a light from a point, in every direction, falling off with the square of the distance and, with a range, to zero at it.

Its intensity is three.js's PointLight's with decay 2 (candela, as glTF's KHR_lights_punctual has it): the light falling on a surface facing it at a distance d is its color times intensity / d². A range fades that smoothly to zero at the range, as glTF's recommended window does: times (1 - (d / range)⁴)², clamped to 0.

```haxe
function new()
final position:Vector3
var range(default, set):Float
```

- `new`: Creates a white point light of intensity π at the origin, without a range: a white surface facing it 1 unit away appears white.
- `position`: Gets its position, in world units: the origin until changed.
- `range`: Gets or sets its range, in world units, past which it doesn't light anything: 0 when it doesn't have one, so it only falls off. 0 until set; below 0 is clamped to 0.
