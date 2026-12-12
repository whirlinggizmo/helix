# B2TOIInput

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2TOIInput.hx`](../src/helix/box2d/B2TOIInput.hx), `import helix.box2d.B2TOIInput;`

The input of `b2ComputeTimeOfImpact`.

```haxe
function new()
var proxyA:B2ShapeProxy
var proxyB:B2ShapeProxy
var sweepA:B2Sweep
var sweepB:B2Sweep
var maxFraction:Float
```

- `new`: Creates one, its fields zero.
- `proxyA`: The proxy for shape A.
- `proxyB`: The proxy for shape B.
- `sweepA`: The movement of shape A.
- `sweepB`: The movement of shape B.
- `maxFraction`: The end of the sweep interval, which extends from 0 to this fraction.
