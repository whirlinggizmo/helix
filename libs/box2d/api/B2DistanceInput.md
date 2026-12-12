# B2DistanceInput

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2DistanceInput.hx`](../src/helix/box2d/B2DistanceInput.hx), `import helix.box2d.B2DistanceInput;`

The input of `b2ComputeShapeDistance`.

```haxe
function new()
var proxyA:B2ShapeProxy
var proxyB:B2ShapeProxy
var transform:B2Transform
var useRadii:Bool
```

- `new`: Creates one, its fields zero.
- `proxyA`: The proxy for shape A.
- `proxyB`: The proxy for shape B.
- `transform`: The pose of shape B in the frame of shape A.
- `useRadii`: Whether the radii of the proxies count in the distance.
