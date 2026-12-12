# B2ShapeCastPairInput

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2ShapeCastPairInput.hx`](../src/helix/box2d/B2ShapeCastPairInput.hx), `import helix.box2d.B2ShapeCastPairInput;`

The input of `b2CastShape`, which casts one shape against another.

```haxe
function new()
var proxyA:B2ShapeProxy
var proxyB:B2ShapeProxy
var transform:B2Transform
var translationB:B2Vec2
var maxFraction:Float
var canEncroach:Bool
```

- `new`: Creates one, its fields zero.
- `proxyA`: The proxy for shape A.
- `proxyB`: The proxy for shape B.
- `transform`: The pose of shape B in the frame of shape A.
- `translationB`: The translation of shape B, in the frame of shape A.
- `maxFraction`: The largest fraction of the translation to consider, typically 1.
- `canEncroach`: Whether shapes with a radius may move slightly closer when they already touch.
