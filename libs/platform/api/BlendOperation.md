# BlendOperation

[Back to the library](README.md)

*abstract* in [`libs/platform/src/helix/platform/BlendOperation.hx`](../src/helix/platform/BlendOperation.hx), `import helix.platform.BlendOperation;`

Specifies how a blend combines its two sides, each already multiplied by its factor.

The source is the color a draw writes, and the destination the color already in the target. Min and Max use the two colors as they are, and their factors are ignored.

- `BlendOperation.Add`: The source plus the destination.
- `BlendOperation.Subtract`: The source minus the destination.
- `BlendOperation.ReverseSubtract`: The destination minus the source.
- `BlendOperation.Min`: The smaller of the source and the destination, channel by channel.
- `BlendOperation.Max`: The larger of the source and the destination, channel by channel.

```haxe
function toString():String
```

- `toString`: Returns the value's name as written (Add, Subtract): what Std.string, interpolation and trace show.
