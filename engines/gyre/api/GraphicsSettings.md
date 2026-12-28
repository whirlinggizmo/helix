# GraphicsSettings

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/GraphicsSettings.hx`](../src/helix/gyre/GraphicsSettings.hx), `import helix.gyre.GraphicsSettings;`

Represents how an application's scenes are drawn, for a graphics menu or a machine's speed. Each setting may be changed while the application runs, and is applied from the next frame.

A light's own settings are on the light, such as `Light3d.castsShadows` and `Light3d.specularIntensity`.

```haxe
var graphics = application.graphicsSettings;
graphics.resolutionScale = .75;
graphics.msaaSampleCount = 4;
graphics.shadowMapSize = 1024;
graphics.shadowFilter = Soft;
graphics.maxLightsPerPixel = 8;
graphics.decalQuality = Simple;
graphics.bloomEnabled = false;
```

```haxe
var resolutionScale(default, set):Float
var msaaSampleCount(default, set):Int
var shadowMapSize(default, set):Int
var shadowFilter:ShadowFilter
var maxLightsPerPixel(default, set):Null<Int>
var decalQuality:DecalQuality
var bloomEnabled:Bool
```

- `resolutionScale`: Gets or sets the size the 3D layers are drawn at, as a share of the window's width and height in pixels, from 0.25 to 2, clamped. 1 by default. Below 1, a frame is drawn faster and the 3D layers are blurred. Above 1, they are drawn slower and sharper.
  The UI is drawn at the window's size, and so is a 2D layer drawn over the last 3D layer. A 2D layer drawn under a 3D layer is drawn at the 3D layers' size.
- `msaaSampleCount`: Gets or sets the number of samples a pixel of the layers is drawn with, by which the edges of their shapes are smoothed: 1, 2, 4 or 8. Another number is rounded down to one of them, and a number this GPU doesn't draw to the largest it does. 1 by default: the edges aren't smoothed. The UI is drawn with 1 sample.
- `shadowMapSize`: Gets or sets the width and height of each shadow map, in texels, from 256 to 4096, clamped. 2048 by default. A larger map draws sharper shadows. Each light that casts shadows has a map of 4 bytes a texel on the GPU, 16 MB at 2048. A point light's shadows are a third as sharp as a spot light's, as the six ways it shines share its map.
- `shadowFilter`: Gets or sets how soft the edges of the shadows are. `Soft` by default.
- `maxLightsPerPixel`: Gets or sets the most point and spot lights a pixel is lit by, 1 or more, clamped, or null for every light that reaches it. Null by default. Past this number, the brightest lights there are retained, those that cast shadows before the others.
  A lower number is drawn faster where many lights overlap, and the lights left out can leave visible edges on a surface. Directional and hemisphere lights aren't counted.
- `decalQuality`: Gets or sets how decals (`Decal3d`) are drawn. `Full` by default.
- `bloomEnabled`: Gets or sets a value indicating whether the layers' bright colors glow, as each layer states (`SceneLayer3d.bloomStrength`). True by default.
