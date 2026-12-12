# BloomEffect

[Back to the library](README.md)

*class* in [`libs/render/src/helix/render/effects/BloomEffect.hx`](../src/helix/render/effects/BloomEffect.hx), `import helix.render.effects.BloomEffect;`, extends `ScreenEffect`

Represents bloom: light past a threshold spread around it, as a bright light glows in a lens or an eye. It works on linear light.

The light past `threshold`, eased in over a soft knee, is drawn into half the frame's size and down a chain of halving targets through a 13-tap filter, each level then added to the one above through a 3 x 3 tent filter, and the result added to the frame times `intensity`. In an RGBA8 frame it blooms what remains after the tone mapping, past the threshold of display colors.

```haxe
function new()
var threshold(default, set):Float
var intensity(default, set):Float
var radius(default, set):Float
```

- `new`: Creates bloom at a threshold of 1, an intensity of 0.5 and a radius of 0.5.
- `threshold`: Gets or sets the brightness past which light blooms, in linear light: 1 until set. Below 0 is clamped to 0.
- `intensity`: Gets or sets how much of the bloom is added: 0.5 until set. Below 0 is clamped to 0.
- `radius`: Gets or sets how far it spreads, 0 to 1, the levels' blend: 0.5 until set. Clamped to 0 to 1.
