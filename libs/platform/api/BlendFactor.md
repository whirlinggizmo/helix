# BlendFactor

[Back to the library](README.md)

*abstract* in [`libs/platform/src/helix/platform/BlendFactor.hx`](../src/helix/platform/BlendFactor.hx), `import helix.platform.BlendFactor;`

Specifies what one side of a blend is multiplied by.

The source is the color a draw writes, and the destination the color already in the target. Each factor is a value per channel.

- `BlendFactor.Zero`: 0: the side doesn't add anything.
- `BlendFactor.One`: 1: the side as it is.
- `BlendFactor.SourceColor`: The source color, channel by channel.
- `BlendFactor.OneMinusSourceColor`: 1 minus the source color, channel by channel.
- `BlendFactor.DestinationColor`: The destination color, channel by channel.
- `BlendFactor.OneMinusDestinationColor`: 1 minus the destination color, channel by channel.
- `BlendFactor.SourceAlpha`: The source's alpha.
- `BlendFactor.OneMinusSourceAlpha`: 1 minus the source's alpha.
- `BlendFactor.DestinationAlpha`: The destination's alpha.
- `BlendFactor.OneMinusDestinationAlpha`: 1 minus the destination's alpha.
- `BlendFactor.SourceAlphaSaturated`: The smaller of the source's alpha and 1 minus the destination's alpha for red, green and blue, and 1 for alpha.

```haxe
function toString():String
```

- `toString`: Returns the value's name as written (Zero, One): what Std.string, interpolation and trace show.
