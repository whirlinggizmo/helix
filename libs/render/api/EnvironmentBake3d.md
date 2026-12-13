# EnvironmentBake3d

[Back to the library](README.md)

*class* in [`libs/render/src/helix/render/EnvironmentBake3d.hx`](../src/helix/render/EnvironmentBake3d.hx), `import helix.render.EnvironmentBake3d;`
Types of other libraries it names: [`import helix.services.images.ImageData;`](../../services/api/ImageData.md).


Represents the preparing of an environment map on the CPU, a step at a time, so that it spreads over frames: from a picture of all around, its light for image-based lighting and its background.

It produces what glTF viewers light by: the irradiance (the light a surface facing each way receives from all around) as 9 spherical-harmonic coefficients; a 128-texel cube prefiltered for roughness 0 to 1 (GGX, a mip a step); and a background cube at the picture's own resolution with box-filtered mips for blur; both cubes RGBA half floats. An application executes it a little each frame (`run`) until it is `done`, then passes it to `Renderer.createEnvironmentMap`. It is the same on every target, and doesn't require a float render target or a cube pass.

```haxe
var bake = EnvironmentBake3d.fromImage(sky); // an equirectangular image
// each frame, until done:
if (bake != null && bake.run(4)) {
	batch.environment.setMap(renderer.createEnvironmentMap(bake), 1, 0);
	bake = null;
}
```

```haxe
static function fromImage(image:ImageData):EnvironmentBake3d
static function fromPixels(width:Int, height:Int, pixels:haxe.io.Bytes):EnvironmentBake3d
static function fromCubeImages(faces:Array<ImageData>):EnvironmentBake3d
var done(default, null):Bool
var progress(default, null):Float
function run(budgetMs:Float):Bool
```

- `fromImage`: Returns a bake of an equirectangular picture (2:1, latitude and longitude) of 8-bit sRGB colors, as linear light up to 1.
  - `image`: The picture.
  - returns: The bake, not started.
  - throws `String`: An image that isn't twice as wide as it is high.
- `fromPixels`: Returns a bake of an equirectangular picture of linear light, which may exceed 1, as a Radiance .hdr stores it.
  - `width`: The width, in pixels: twice the height.
  - `height`: The height, in pixels.
  - `pixels`: Red, green and blue a pixel, rows top first, as little-endian 32-bit floats: `width * height * 12` bytes.
  - returns: The bake, not started.
  - throws `String`: A size that isn't 2:1, or pixels too short.
- `fromCubeImages`: Returns a bake of six square pictures, a cube's faces, of 8-bit sRGB colors.
  - `faces`: The faces, in the order +X, -X, +Y, -Y, +Z, -Z, as a cube's faces are seen from inside it, each the same size.
  - returns: The bake, not started.
  - throws `String`: Not six faces, or faces not square and alike.
- `done`: Gets a value indicating whether it is finished.
- `progress`: Gets how far it is, 0 to 1.
- `run`: Works its steps until it is done or a time has passed, at least one step.
  - `budgetMs`: The time to work for, in milliseconds.
  - returns: True once it is done.
