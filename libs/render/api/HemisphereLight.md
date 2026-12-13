# HemisphereLight

[Back to the library](README.md)

*class* in [`libs/render/src/helix/render/HemisphereLight.hx`](../src/helix/render/HemisphereLight.hx), `import helix.render.HemisphereLight;`, extends `Light3d`
Types of other libraries it names: [`import helix.math.Vector3;`](../../math/api/Vector3.md).


Represents light from the sky above and the ground below: a surface facing up receives the sky's color, one facing down the ground's, one between a blend, not from any one direction. It is three.js's HemisphereLight, and doesn't cast shadows.

```haxe
function new()
var groundColor:Int
final up:Vector3
```

- `new`: Creates a hemisphere light of intensity π: a white sky over a dark grey ground.
- `groundColor`: Gets or sets the ground's color, 0xAARRGGBB, its alpha ignored: the sky's is `color`. Dark grey until set.
- `up`: Gets the way up, the sky's side, in world units: +y until changed.
