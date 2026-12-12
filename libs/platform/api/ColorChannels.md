# ColorChannels

[Back to the library](README.md)

*abstract* in [`libs/platform/src/helix/platform/ColorChannels.hx`](../src/helix/platform/ColorChannels.hx), `import helix.platform.ColorChannels;`

Specifies a set of a color's channels, combined with `|`, such as the ones a pipeline's draws write (`PipelineDesc.colorWrite`).

```haxe
var noAlpha:ColorChannels = Red | Green | Blue;
```

- `ColorChannels.None`: An empty set.
- `ColorChannels.Red`: Red.
- `ColorChannels.Green`: Green.
- `ColorChannels.Blue`: Blue.
- `ColorChannels.Alpha`: Alpha.
- `ColorChannels.All`: Red, green, blue and alpha.

```haxe
function or(other:ColorChannels):ColorChannels
function hasChannels(channels:ColorChannels):Bool
function toString():String
```

- `or`: Returns the channels in either set.
  - `other`: The other set.
  - returns: The channels of both sets together.
- `hasChannels`: Returns whether the set has every channel of another.
  - `channels`: The channels looked for.
  - returns: True when each of them is in the set.
- `toString`: Returns the value's name as written (None, Red): what Std.string, interpolation and trace show.
