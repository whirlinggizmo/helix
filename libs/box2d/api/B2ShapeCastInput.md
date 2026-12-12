# B2ShapeCastInput

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2ShapeCastInput.hx`](../src/helix/box2d/B2ShapeCastInput.hx), `import helix.box2d.B2ShapeCastInput;`

The input of a shape cast against one shape, in a general form.

```haxe
function new()
var proxy:B2ShapeProxy
var translation:B2Vec2
var maxFraction:Float
var canEncroach:Bool
```

- `new`: Creates one, its fields zero.
- `proxy`: The shape to cast.
- `translation`: The translation of the cast.
- `maxFraction`: The largest fraction of the translation to consider, typically 1.
- `canEncroach`: Whether a shape with a radius may move slightly closer when it already touches.
