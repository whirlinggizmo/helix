# B2RayCastInput

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2RayCastInput.hx`](../src/helix/box2d/B2RayCastInput.hx), `import helix.box2d.B2RayCastInput;`

Low level ray cast input data.

```haxe
function new(?origin:B2Vec2, ?translation:B2Vec2, ?maxFraction:Float = 0.)
var origin:B2Vec2
var translation:B2Vec2
var maxFraction:Float
```

- `new`: Creates one, as C's initializer lists its fields.
  - `origin`: Optional. Start point of the ray cast.
  - `translation`: Optional. Translation of the ray cast.
  - `maxFraction`: Optional. The maximum fraction of the translation to consider, typically 1.
- `origin`: Start point of the ray cast.
- `translation`: Translation of the ray cast.
- `maxFraction`: The maximum fraction of the translation to consider, typically 1.
