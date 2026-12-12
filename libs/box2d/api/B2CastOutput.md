# B2CastOutput

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2CastOutput.hx`](../src/helix/box2d/B2CastOutput.hx), `import helix.box2d.B2CastOutput;`

The output of a low level ray cast or shape cast. Box2D populates it.

```haxe
function new()
var normal:B2Vec2
var point:B2Vec2
var fraction:Float
var iterations:Int
var hit:Bool
```

- `new`: Creates one, its fields zero.
- `normal`: The surface normal at the hit point.
- `point`: The surface hit point.
- `fraction`: The fraction of the input translation at collision.
- `iterations`: The number of iterations used.
- `hit`: Did the cast hit?
