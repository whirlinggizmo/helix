# SpotLight3d

[Back to the library](README.md)

*class* in [`libs/render/src/helix/render/SpotLight3d.hx`](../src/helix/render/SpotLight3d.hx), `import helix.render.SpotLight3d;`, extends `Light3d`
Types of other libraries it names: [`import helix.math.Vector3;`](../../math/api/Vector3.md).


Represents a point light shining in a cone: full inside its inner cone, fading to zero at its outer, falling off with distance as a `PointLight3d` does.

```haxe
function new()
final position:Vector3
final direction:Vector3
var range(default, set):Float
var innerCone(default, null):Float
var outerCone(default, null):Float
function setCone(innerCone:Float, outerCone:Float):Bool
```

- `new`: Creates a white spot light of intensity π at the origin shining straight down, without a range, and with cones of 0.3 and 0.4 radians.
- `position`: Gets its position, in world units: the origin until changed.
- `direction`: Gets the direction it shines in, its cone's axis; it needn't be of length 1. Straight down until changed.
- `range`: Gets or sets its range, in world units, past which it doesn't light anything: 0 when it doesn't have one. 0 until set; below 0 is clamped to 0.
- `innerCone`: Gets its inner cone, in radians from its axis: full light inside it. 0.3 until set.
- `outerCone`: Gets its outer cone, in radians from its axis: the light doesn't reach past the outer cone. 0.4 until set.
- `setCone`: Sets its cones.
  - `innerCone`: The inner cone, in radians from its axis.
  - `outerCone`: The outer cone, in radians from its axis.
  - returns: False, without changing anything, unless 0 <= innerCone <= outerCone < π / 2.
