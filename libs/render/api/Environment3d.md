# Environment3d

[Back to the library](README.md)

*class* in [`libs/render/src/helix/render/Environment3d.hx`](../src/helix/render/Environment3d.hx), `import helix.render.Environment3d;`

Represents a place's light apart from its lights: the ambient light reaching every surface evenly, an environment map lighting and reflecting the lit materials, and the background behind everything.

A `Batch3d` lights by its `environment`, which several batches may share; each `begin` reads it as it is then. It starts without any light: lighting is what the application sets.

```haxe
function new()
var ambientColor(default, null):Int
var ambientIntensity(default, null):Float
var map(default, null):Null<EnvironmentMap3d>
var mapIntensity(default, null):Float
var rotation(default, null):Float
var background(default, null):Null<EnvironmentMap3d>
var backgroundBlur(default, null):Float
function setAmbient(color:Int, intensity:Float):Bool
function setMap(map:Null<EnvironmentMap3d>, ?intensity:Float = 1., ?rotation:Float = 0.):Bool
function setMapAndBackground(map:Null<EnvironmentMap3d>, ?intensity:Float = 1., ?rotation:Float = 0., ?blur:Float = 0.):Bool
function setBackground(map:Null<EnvironmentMap3d>, ?blur:Float = 0.):Bool
```

- `new`: Creates an environment without any light: without an ambient light, a map or a background.
- `ambientColor`: Gets the ambient light's color, 0xAARRGGBB, its alpha ignored: white until set.
- `ambientIntensity`: Gets the ambient light's intensity: 0 until set, so there isn't any ambient light until the application sets it.
- `map`: Gets the environment map lighting the lit materials, or null when there isn't one: null until set.
- `mapIntensity`: Gets how strongly the map lights, and the background appears: 1, as its picture has it, until set.
- `rotation`: Gets how far the map and the background are turned about +y, in radians: 0 until set.
- `background`: Gets the environment map displayed behind everything by `Batch3d.drawBackground`, or null when there isn't one.
- `backgroundBlur`: Gets how blurred the background is: 0 sharp, at the picture's own resolution, to 1, a few texels.
- `setAmbient`: Sets the ambient light: its color decoded from sRGB, times its intensity, reaching every surface alike from every side.
  - `color`: The color, as 0xAARRGGBB; its alpha is ignored.
  - `intensity`: The intensity.
  - returns: False, without changing anything, for an intensity below 0.

  Its intensity is three.js's AmbientLight's: the light falling on a surface whatever way it faces, so at π a white surface appears white, as under a light of π (`Light3d`). It lights the diffuse part of a lit material, darkened by its occlusion map.
- `setMap`: Sets the environment map the lit materials are lit and reflect by, beside the lights and the ambient light: diffuse light from its irradiance, reflections from its prefiltered cube, sharp to blurred by roughness.
  - `map`: The map, or null when there isn't one.
  - `intensity`: Optional. How strongly it lights, and the background appears; defaults to 1.
  - `rotation`: Optional. Its turn about +y, in radians, which the background shares; defaults to 0.
  - returns: False, without changing anything, for an intensity below 0 or a rotation that isn't finite.
- `setMapAndBackground`: Sets one environment map as both the light and the background, as a sky picture usually is: `setMap` and `setBackground` in one call.
  - `map`: The map, or null when there isn't one for either.
  - `intensity`: Optional. How strongly it lights, and the background appears; defaults to 1.
  - `rotation`: Optional. Its turn about +y, in radians; defaults to 0.
  - `blur`: Optional. How blurred the background is, 0 sharp to 1 its blurriest; defaults to 0.
  - returns: False, without changing anything, for an intensity below 0, a rotation that isn't finite, or a blur outside 0 to 1.
- `setBackground`: Sets the environment map `Batch3d.drawBackground` displays behind everything, turned and as bright as `setMap` specifies.
  - `map`: The map, or null when there isn't one.
  - `blur`: Optional. 0 sharp to 1 its blurriest; defaults to 0.
  - returns: False, without changing anything, for a blur outside 0 to 1.
