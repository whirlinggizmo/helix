# Resources

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/Resources.hx`](../src/helix/gyre/Resources.hx), `import helix.gyre.Resources;`
Types of other libraries it names: [`import helix.geometry.MeshData;`](../../../libs/geometry/api/MeshData.md), [`import helix.services.audio.AudioData;`](../../../libs/services/api/AudioData.md), [`import helix.services.audio.AudioStream;`](../../../libs/services/api/AudioStream.md), [`import helix.services.fonts.FontData;`](../../../libs/services/api/FontData.md), [`import helix.services.images.ImageData;`](../../../libs/services/api/ImageData.md), [`import helix.services.models.ModelData;`](../../../libs/services/api/ModelData.md), [`import helix.services.shaders.Shader;`](../../../libs/services/api/Shader.md), [`import helix.services.tilemaps.TileMapData;`](../../../libs/services/api/TileMapData.md).


Provides an application's resources: those loaded from its assets (a model's data, animations, images, sounds, fonts, text and sprite sheets), and those created in code (meshes, images, sounds, sprite sheets, surface shaders and materials).

An asset is a file the application ships. A resource is reusable data, loaded or created in code, shared through a handle and counted by its users. An object, such as a node or an audio player, is the application's own, and uses resources. A glTF file is an asset, the meshes, textures and materials read from it are resources, and each `Model3d` placed in a scene is an object.

Each kind of resource is read by its own load call, and the code that reads a kind is included in an application only when it calls that kind's load: `loadModelData` alone includes the glTF and OBJ readers, `loadFontData` alone the font rasterizer, `loadSpriteSheet` alone Aseprite's reader, and `loadTileMapData` alone Tiled's.

Each resource is retained here and referred to by a `ResourceHandle`, returned at once by a request. A node, a material or a skin is assigned the handle, and doesn't draw the resource until the resource is ready. A model's meshes and an image aren't drawn while they load. An image whose load failed is drawn solid magenta, so the failure stands out. An application works with handles, and the objects have the properties it reads. A resource requested during `Scene.preload` is ready before that scene's `enter` is called.

There is one resource for each path. A second request for the same path returns the same handle, and the file isn't loaded again. A resource created in code is retained in the same way, without a path (`createMeshData`, `createImageData`, `createAudioData`, `createShader`, `createMaterial3d`, `cloneMaterial3d`, `createSpriteSheet`). Every resource is counted alike. The scene whose code requests or creates it retains it, and so does each object it is assigned to: a model, a part, a sprite, a UI node, an audio player, a material using a texture or a shader, or a sprite sheet using its image. It is released with its last use, and its copy on the GPU with it. A material's own uses of its texture and its shader end when it is released. A request or a creation is the current scene's, wherever it is issued: in `preload`, `enter` or `update`. A resource requested or created before the first scene's `preload` is retained while the application runs. On a scene change, the next scene's requests are issued before the current scene's uses end, so a resource both scenes request isn't loaded again. A scene's use of a resource created in code ends early with `release`. A resource is replaced on an object by assigning another handle (`model.meshes[0].meshHandle = other`).

A failed load is logged with the asset's path and the reason, and the handle doesn't refer to any data.

A changed asset is loaded again once the assets are notified of the change (`Assets.notifyChanged`, which a page's development build calls), and its handle refers to the new data from the start of the next frame, so every object that uses it displays the new contents. The old data is retained when the new fails to load. A failed asset that is changed and then loads becomes ready. The requested file is watched, and the images a model's file names. A change of another file that a glTF, OBJ or BMFont file names, such as its buffer or a page, isn't detected. A tile map's tilesets' files and its images are watched with it. A stream isn't loaded again.

```haxe
var pendingCount(default, null):Int
function loadModelData(path:String):ResourceHandle<ModelData>
function loadAnimationData(path:String):ResourceHandle<AnimationData>
function loadAudioData(path:String):ResourceHandle<AudioData>
function loadAudioStream(path:String):ResourceHandle<AudioStream>
function loadImageData(path:String):ResourceHandle<ImageData>
function loadFontData(path:String, size:Int):ResourceHandle<FontData>
function loadBmFontData(path:String):ResourceHandle<FontData>
function loadTextData(path:String):ResourceHandle<TextData>
function loadSpriteSheet(path:String):ResourceHandle<SpriteSheet>
function createSpriteSheet(imageHandle:ResourceHandle<ImageData>, cellWidth:Int, cellHeight:Int):ResourceHandle<SpriteSheet>
function createMeshData(mesh:MeshData):ResourceHandle<MeshData>
function createImageData(image:ImageData):ResourceHandle<ImageData>
function createAudioData(samples:haxe.io.Bytes, channelCount:Int):ResourceHandle<AudioData>
function createShader(shader:Shader):ResourceHandle<Shader>
function createMaterial3d(?shaderHandle:ResourceHandle<Shader>):ResourceHandle<Material3d>
function cloneMaterial3d(materialHandle:ResourceHandle<Material3d>, ?shaderHandle:ResourceHandle<Shader>):ResourceHandle<Material3d>
function release(handle:ResourceHandle<T>):Void
function loadTileMapData(path:String):ResourceHandle<TileMapData>
```

- `pendingCount`: Gets the count of resources requested that aren't ready yet and haven't failed.
- `loadModelData`: Requests a model's data from a glTF (`.gltf` or `.glb`) or OBJ (`.obj`) asset: its meshes, textures, skeleton and animations, shared by every `Model3d` created with it.
  - `path`: The asset's path, relative to the application's directory.
  - returns: The model's data's handle.
  - throws `String`: Another extension.

  An image in a file of its own is shared by every model whose file names it: it is read once and has one copy on the GPU. Models that use the same images are smaller as `.gltf` files than as `.glb` files that each contain a copy.
- `loadAnimationData`: Requests the animations of a glTF asset (`.gltf` or `.glb`), to be played by a model created from another asset (`AnimationLibrary.addAnimations`).
  - `path`: The asset's path, relative to the application's directory.
  - returns: The animations.
  - throws `String`: Another extension.
- `loadAudioData`: Requests a sound from a WAV, Ogg Vorbis, MP3 or FLAC asset, decoded whole.
  - `path`: The asset's path, relative to the application's directory.
  - returns: The sound's data.
- `loadAudioStream`: Requests a sound that is streamed from its asset as it plays, for music. A stream isn't shared: each request returns a stream of its own.
  - `path`: The asset's path, relative to the application's directory.
  - returns: The stream.
- `loadImageData`: Requests an image from a PNG, JPEG, BMP, TGA or GIF asset (its first frame), uploaded as a texture.
  - `path`: The asset's path, relative to the application's directory.
  - returns: The image.
- `loadFontData`: Requests a font from a TrueType or OpenType asset, rasterized as the application runs. Its text is sharp at any size (`UiLabel.size`, `Text2d.size`) and in a window of any size, so one is loaded for each typeface. There is one resource for each path and size. The first call includes the platform's font rasterizer in the application. A font baked ahead (`loadBmFontData`) doesn't.
  - `path`: The asset's path, relative to the application's directory.
  - `size`: The height of a line of text whose own size isn't set, from the font's ascent to its descent, in design pixels.
  - returns: The font.

  The glyphs rasterized are printable ASCII (U+0020 to U+007E) and Latin-1's (U+00A0 to U+00FF).
- `loadBmFontData`: Requests a font baked ahead into a BMFont: its `.fnt` in the text format, and its pages, PNG images the `.fnt` names beside it. The glyphs are read as they were baked, so the application doesn't include a font rasterizer. A TrueType or OpenType font is baked so as the application builds, by `helix.services.tools.FontBaker.bake`.
  - `path`: The `.fnt` asset's path, relative to the application's directory.
  - returns: The font.

  The font's size is the `.fnt`'s line height, and its ascent the `.fnt`'s base. A page that is gray and opaque everywhere is read as coverage, white with the gray as alpha. A `.fnt` with a distance field of type sdf and range 4 (as `BmFontFile` reads one) is read as signed distances (`FontKind.Distance`). Another distance field (psdf, msdf, mtsdf, or another range) fails to load, its type or range logged. Only the `.fnt` is watched: a changed page isn't detected.
- `loadTextData`: Requests the text of an asset, read as UTF-8.
  - `path`: The asset's path, relative to the application's directory.
  - returns: The text resource.

  A byte-order mark at the start is skipped. An asset that isn't UTF-8 text fails to load, the first byte that isn't logged.
- `loadSpriteSheet`: Requests a sprite sheet exported by Aseprite: its JSON (`.json`, in the hash form or the array form) and the image its `meta.image` names, beside it. Each frame is a cell, in the file's order, shown for its `duration`. Each tag is a clip of its frames, in its direction: `forward`, `reverse`, `pingpong` (forward then back, its ends shown once) or `pingpong_reverse`. A second tag of a name is skipped, and a file without tags has one clip, `default`, of every frame. A trimmed frame is drawn at its place in its untrimmed source. A tag's `repeat`, its layers and its slices are ignored.
  - `path`: The JSON asset's path, relative to the application's directory.
  - returns: The sheet's handle, for `AnimatedSprite2d`.
  - throws `String`: Another extension.

  The sheet is ready once its image is: the image is decoded with it, and isn't shared with a `loadImageData` of the same path. A file that isn't Aseprite's sheet, a rotated frame, a direction of another name, a frame outside its image, or an image that fails to load fails the sheet, the reason logged. Only the JSON is watched: a changed image is read again with the JSON once the JSON changes.
- `createSpriteSheet`: Creates a sprite sheet of equal cells cut from an image, counted from the top left along each row, and retains it as a resource. Its clips are added in code (`SpriteSheet.addClip`). The sheet is ready at once, and retains its image, which may still load. Each call creates another sheet.
  - `imageHandle`: The image's handle.
  - `cellWidth`: A cell's width, in the image's pixels.
  - `cellHeight`: A cell's height, in the image's pixels.
  - returns: The sheet's handle, for `AnimatedSprite2d`.
  - throws `String`: `ResourceHandle.none`, a released image's handle, or a cell less than a pixel across.
- `createMeshData`: Retains a mesh created in code, such as `MeshData.fromSphere(0.1, 8, 6)`, as a resource, so it and its copy on the GPU are counted and released as a loaded one is. One mesh used by many nodes is retained once: a second call with the same mesh returns the same handle.
  - `mesh`: The mesh.
  - returns: The mesh's handle.
- `createImageData`: Retains an image created in code as a resource, so it is drawn by a sprite, a UI image or a material, and it and its copy on the GPU are counted and released as a loaded one is. A second call with the same image returns the same handle.
  - `image`: The image.
  - returns: The image's handle.
- `createAudioData`: Creates a sound from samples and retains it as a resource, stored whole as a loaded sound is. Each call creates another sound. Once the sound is released, its memory is released.
  - `samples`: 32-bit float PCM at 44100 Hz, -1 to 1, interleaved when stereo. The samples are copied, and a partial frame at the end is ignored.
  - `channelCount`: The channels, 1 (mono) or 2 (stereo).
  - returns: The sound's handle.
  - throws `String`: When channelCount isn't 1 or 2, or the samples don't contain a whole frame.
- `createShader`: Retains a surface shader as a resource, so materials share it and its programs on the GPU are counted and released as a loaded resource is. A second call with the same shader returns the same handle. In development, the shader is replaced in place when its file changes, and its handle remains the same.
  - `shader`: The shader, from `Material3d.compileSurface`.
  - returns: The shader's handle, for `createMaterial3d` and `cloneMaterial3d`.
  - throws `String`: A shader that isn't from `Material3d.compileSurface`.

  ```haxe
  var flashHandle = resources.createShader(Material3d.compileSurface("shaders/flash.glsl"));
  ```
- `createMaterial3d`: Creates a material: white, rough and not metallic, opaque, and lit. Its values are set through its handle's resource, which is ready at once (`materialHandle.resource.color = 0xFFFF0000`). The material retains its shader and its texture.
  - `shaderHandle`: Optional. A surface shader's handle, from `createShader`. When omitted, the material is shaded by its values alone.
  - returns: The material's handle, for `Model3d.materialHandle`, `Mesh3d.materialHandle`, `Sprite3d.materialHandle` and `Model3d.fromMesh`.
  - throws `String`: A handle that isn't a shader's from `createShader`, or a released shader's handle.
- `cloneMaterial3d`: Creates a copy of a material: its shader, its values and its textures, those read from a model's file included. A change to one isn't applied to the other, so a file's material is changed for one model through a copy assigned to its parts.
  - `materialHandle`: The material copied, from `createMaterial3d`, `cloneMaterial3d` or a model's part (`Mesh3d.materialHandle`).
  - `shaderHandle`: Optional. A surface shader's handle, from `createShader`, which shades the copy in place of the material's own. Every value and texture is copied, so a file's material is flashed or tinted by a shader and retains its maps.
  - returns: The copy's handle.
  - throws `String`: `ResourceHandle.none`, a released material's handle, or a shader's handle that isn't from `createShader`.
- `release`: Ends the use of a resource created in code by the scenes whose code created it, before those scenes end, for an application that creates resources over a long scene. For a resource created before the first scene's `preload`, the application's use ends. The resource is released at once, unless an object retains it, and its handle isn't valid after that. A loaded resource is released by its scenes, and doesn't require it.
  - `handle`: The resource's handle, from a `create` or `clone` call.
  - throws `String`: A handle of a loaded resource, a handle whose scene's use has ended already, `ResourceHandle.none`, or a released resource's handle.
- `loadTileMapData`: Requests a map created in Tiled, saved as JSON (`.tmj`, or `.json`): its tilesets in `.tsj` files of their own beside it, and the images its tilesets, tiles and image layers name, decoded, for `TileMap2d`. A tileset that can't be read fails the map, logged. An image that can't be read or decoded is logged, and its tiles are drawn magenta.
  - `path`: The map's path, relative to the application's directory.
  - returns: The map's data's handle, for `TileMap2d`.
  - throws `String`: Another extension.

  The map's file, its tilesets' files and its images are watched: a change of any of them loads the map again with every file it names, and each `TileMap2d` of the map creates its layers again from the new data, the cells set by the application discarded.
