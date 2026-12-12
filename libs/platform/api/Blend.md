# Blend

[Back to the library](README.md)

*abstract* in [`libs/platform/src/helix/platform/Blend.hx`](../src/helix/platform/Blend.hx), `import helix.platform.Blend;`

Represents how a pipeline's colors are combined with the colors already in the target: a factor for each side and an operation, for red, green and blue, and for alpha.

The source is the color a draw writes, and the destination the color in the target. Each channel becomes `source * sourceFactor` combined by the operation with `destination * destinationFactor`, then clamped to what the target stores (0 to 1 in an RGBA8 target). Colors are straight alpha, not premultiplied, unless an application premultiplies its own. It is a small value, like `Sampling`; adapters maintain a GPU blend state for each value used.

```haxe
var multiply = new Blend(DestinationColor, OneMinusSourceAlpha);
var keepAlpha = new Blend(SourceAlpha, OneMinusSourceAlpha, Add, Zero, One);
```

```haxe
function new(colorSource:BlendFactor, colorDestination:BlendFactor, ?colorOperation:BlendOperation = Add, ?alphaSource:BlendFactor, ?alphaDestination:BlendFactor, ?alphaOperation:BlendOperation)
static inline var OPAQUE:Blend
static inline var ALPHA:Blend
static inline var ADDITIVE:Blend
var colorSource(get, never):BlendFactor
var colorDestination(get, never):BlendFactor
var alphaSource(get, never):BlendFactor
var alphaDestination(get, never):BlendFactor
var colorOperation(get, never):BlendOperation
var alphaOperation(get, never):BlendOperation
```

- `new`: Creates a blend.
  - `colorSource`: The factor for the source's red, green and blue.
  - `colorDestination`: The factor for the destination's red, green and blue.
  - `colorOperation`: Optional. How red, green and blue are combined; defaults to Add.
  - `alphaSource`: Optional. The factor for the source's alpha; defaults to colorSource.
  - `alphaDestination`: Optional. The factor for the destination's alpha; defaults to colorDestination.
  - `alphaOperation`: Optional. How the alphas are combined; defaults to colorOperation.
- `OPAQUE`: Without blending: the color replaces the target's.
- `ALPHA`: The color blended over the target's by its alpha. The target's alpha becomes `a + destination alpha * (1 - a)`, so what is drawn over a clear target stays as opaque as it was drawn.
- `ADDITIVE`: The color, multiplied by its alpha, added to the target's. It suits light, fire and glows.
- `colorSource`: Gets the factor for the source's red, green and blue.
- `colorDestination`: Gets the factor for the destination's red, green and blue.
- `alphaSource`: Gets the factor for the source's alpha.
- `alphaDestination`: Gets the factor for the destination's alpha.
- `colorOperation`: Gets how red, green and blue are combined.
- `alphaOperation`: Gets how the alphas are combined.
