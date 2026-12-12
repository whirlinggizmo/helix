# FxaaEffect

[Back to the library](README.md)

*class* in [`libs/render/src/helix/render/effects/FxaaEffect.hx`](../src/helix/render/effects/FxaaEffect.hx), `import helix.render.effects.FxaaEffect;`, extends `ScreenEffect`

Represents FXAA: edges smoothed by their contrast in the encoded frame, an antialiasing for a frame drawn without multisampling.

A render target is multisampled as the screen is unless created with another count (`RenderTarget2d.msaaSampleCount`), so a frame drawn into one requires FXAA only where its count is 1: a phone, an application that doesn't request multisampling, a target created with 1. It works after the resolve, best last.

```haxe
function new()
```

- `new`: Creates the effect.
