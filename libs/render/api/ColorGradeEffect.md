# ColorGradeEffect

[Back to the library](README.md)

*class* in [`libs/render/src/helix/render/effects/ColorGradeEffect.hx`](../src/helix/render/effects/ColorGradeEffect.hx), `import helix.render.effects.ColorGradeEffect;`, extends `ScreenEffect`

Represents color grading on encoded colors, after the resolve: brightness, contrast and saturation, then a look-up table.

The table is a strip of square slices, its height the size of each (16 or 32 a side as editors export them): red across a slice, green down it, blue from slice to slice, each texel the color its place maps to.

```haxe
function new()
var brightness(default, set):Float
var contrast(default, set):Float
var saturation(default, set):Float
var lut:Null<Texture2d>
var lutIntensity(default, set):Float
```

- `new`: Creates grading that doesn't change anything until set.
- `brightness`: Gets or sets the brightness added: 0 until set, -1 to 1. Clamped to -1 to 1.
- `contrast`: Gets or sets the contrast, a multiplier about mid grey: 1 until set. Below 0 is clamped to 0.
- `saturation`: Gets or sets the saturation, a multiplier: 1 until set, 0 grey. Below 0 is clamped to 0.
- `lut`: Gets or sets the look-up table, or null when there isn't one.
- `lutIntensity`: Gets or sets how much of the table's color replaces the color: 1 until set. Clamped to 0 to 1.
