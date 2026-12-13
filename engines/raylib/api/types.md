# helix.raylib

[Back to the library](README.md)

## AudioStream

*class* in [`engines/raylib/src/helix/raylib/AudioStream.hx`](../src/helix/raylib/AudioStream.hx), `import helix.raylib.AudioStream;`

Represents raylib's `AudioStream`: samples an application generates progressively, played as `UpdateAudioStream` receives them.

It has two buffers of `SetAudioStreamBufferSizeDefault` frames each, 1470 until set. Each update populates one while the other plays.

```haxe
var sampleRate(default, null):Int
var sampleSize(default, null):Int
var channels(default, null):Int
```

- `sampleRate`: Gets the sample rate, in frames a second.
- `sampleSize`: Gets the bits in a sample: 8 (unsigned), 16 (signed) or 32 (float).
- `channels`: Gets the number of channels: 1 is mono, 2 stereo.

## AutomationEvent

*class* in [`engines/raylib/src/helix/raylib/AutomationEvent.hx`](../src/helix/raylib/AutomationEvent.hx), `import helix.raylib.AutomationEvent;`

Represents raylib's `AutomationEvent`: an input or window event recorded in a frame, to be played back later.

```haxe
function new()
var frame:Int
var type:Int
var params:Array<Int>
```

- `new`: Creates an event, its fields zero.
- `frame`: Gets or sets the frame of the event.
- `type`: Gets or sets what happened, by raylib's AutomationEventType number.
  - 1 and 2: a key up and down.
  - 5 and 6: a mouse button up and down.
  - 7: the mouse moved. 8: the wheel.
  - 11 and 12: a gamepad button up and down. 13: a gamepad axis.
  - 14 and 15: a finger up and down. 16: a finger moved. 17: a gesture.
  - 18 to 21: the window closed, maximized, minimized and resized.
  - 22: a screenshot. 23: the target frames a second.
- `params`: Gets or sets the event's four parameters, by its type: a key, a button, a position, a gamepad and its button or axis and value (times 32768), a size.

## AutomationEventList

*class* in [`engines/raylib/src/helix/raylib/AutomationEventList.hx`](../src/helix/raylib/AutomationEventList.hx), `import helix.raylib.AutomationEventList;`

Represents raylib's `AutomationEventList`: the events recorded, or loaded from a file, to be played.

```haxe
function new()
var capacity:Int
var count:Int
var events:Array<AutomationEvent>
```

- `new`: Creates an empty list with a capacity of 0.
- `capacity`: Gets or sets the most events the list contains: 16384 (raylib's MAX_AUTOMATION_EVENTS) for a list `LoadAutomationEventList` or `LoadAutomationEventListAsync` created.
- `count`: Gets or sets how many events the list contains.
- `events`: Gets or sets the events, `count` of them.

## BoneInfo

*class* in [`engines/raylib/src/helix/raylib/BoneInfo.hx`](../src/helix/raylib/BoneInfo.hx), `import helix.raylib.BoneInfo;`

Represents raylib's `BoneInfo`: one bone of a skeleton, its name and its parent.

_Note that a `BoneInfo` is assigned by reference. `copy()` copies into `out` when provided, otherwise into a new `BoneInfo`._

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{?name:String, ?parent:Int}
```

```haxe
var name:String
var parent:Int
function copy(?out:BoneInfo):BoneInfo
```

- `name`: Gets or sets the name, its node's.
- `parent`: Gets or sets the parent, by its index in the same bones, or -1 for a root.
- `copy`: Returns a separate copy.
  - `out`: Optional. The BoneInfo to copy into instead of creating one; a new one when omitted.
  - returns: The copy: out, when provided.

## BoundingBox

*class* in [`engines/raylib/src/helix/raylib/BoundingBox.hx`](../src/helix/raylib/BoundingBox.hx), `import helix.raylib.BoundingBox;`

Represents raylib's `BoundingBox`: an axis-aligned box by its corners.

_Note that a `BoundingBox` is assigned by reference. `copy()` copies into `out` when provided, otherwise into a new `BoundingBox`._

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{?min:Vector3, ?max:Vector3}
```

```haxe
var min:Vector3
var max:Vector3
function copy(?out:BoundingBox):BoundingBox
```

- `min`: Gets or sets the lowest corner.
- `max`: Gets or sets the highest corner.
- `copy`: Returns a separate copy. Its corners are copied too.
  - `out`: Optional. The BoundingBox to copy into instead of creating one; a new one when omitted.
  - returns: The copy: out, when provided.

## Camera

*typedef* in [`engines/raylib/src/helix/raylib/Camera.hx`](../src/helix/raylib/Camera.hx), `import helix.raylib.Camera;`

Represents raylib's `Camera`, the same type as `Camera3D`.

An alias of [`Camera3D`](types.md#camera3d).

## Camera2D

*class* in [`engines/raylib/src/helix/raylib/Camera2D.hx`](../src/helix/raylib/Camera2D.hx), `import helix.raylib.Camera2D;`

Represents raylib's `Camera2D`: its target, where the target appears on the screen, its rotation and its zoom.

_Note that a `Camera2D` is assigned by reference. `copy()` copies into `out` when provided, otherwise into a new `Camera2D`._

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{?offset:Vector2, ?target:Vector2, ?rotation:Float, ?zoom:Float}
```

```haxe
var offset:Vector2
var target:Vector2
var rotation:Float
var zoom:Float
function copy(?out:Camera2D):Camera2D
```

- `offset`: Gets or sets where the target appears, in the screen's pixels.
- `target`: Gets or sets the camera's target, the point in the world displayed at `offset`.
- `rotation`: Gets or sets the rotation, in degrees.
- `zoom`: Gets or sets the zoom; at 1 the view isn't scaled.
- `copy`: Returns a separate copy. Its offset and target are copied too.
  - `out`: Optional. The Camera2D to copy into instead of creating one; a new one when omitted.
  - returns: The copy: out, when provided.

## Camera3D

*class* in [`engines/raylib/src/helix/raylib/Camera3D.hx`](../src/helix/raylib/Camera3D.hx), `import helix.raylib.Camera3D;`

Represents raylib's `Camera3D`, also its `Camera`: the camera's position, its target and its lens.

_Note that a `Camera3D` is assigned by reference. `copy()` copies into `out` when provided, otherwise into a new `Camera3D`._

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{?position:Vector3, ?target:Vector3, ?up:Vector3, ?fovy:Float, ?projection:Int}
```

```haxe
var position:Vector3
var target:Vector3
var up:Vector3
var fovy:Float
var projection:Int
function copy(?out:Camera3D):Camera3D
```

- `position`: Gets or sets the camera's position.
- `target`: Gets or sets the camera's target, the point in the middle of its view.
- `up`: Gets or sets the camera's up direction.
- `fovy`: Gets or sets the field of view, top to bottom, in degrees, or the height seen in orthographic.
- `projection`: Gets or sets the projection: `CAMERA_PERSPECTIVE` or `CAMERA_ORTHOGRAPHIC`.
- `copy`: Returns a separate copy. Its position, target and up are copied too.
  - `out`: Optional. The Camera3D to copy into instead of creating one; a new one when omitted.
  - returns: The copy: out, when provided.

## Color

*abstract* in [`engines/raylib/src/helix/raylib/Color.hx`](../src/helix/raylib/Color.hx), `import helix.raylib.Color;`

Represents raylib's `Color`: red, green, blue and alpha, each 0 to 255.

A value, as in the C implementation of raylib: assigning a `Color` copies it, so the original remains unchanged when the copy is changed. `c.a = 128` changes the variable or field `c` names.

```haxe
function new(?r:Int = 0, ?g:Int = 0, ?b:Int = 0, ?a:Int = 255)
var r(get, set):Int
var g(get, set):Int
var b(get, set):Int
var a(get, set):Int
static function fromObject(color:{r:Int, g:Int, b:Int, a:Null<Int>}):Color
```

- `new`: Creates a color.
  - `r`: The red, 0 to 255.
  - `g`: The green, 0 to 255.
  - `b`: The blue, 0 to 255.
  - `a`: The alpha, 0 to 255.
- `r`: Gets or sets the red, 0 to 255.
- `g`: Gets or sets the green, 0 to 255.
- `b`: Gets or sets the blue, 0 to 255.
- `a`: Gets or sets the alpha, 0 (clear) to 255 (opaque).
- `fromObject`: Creates a color from an object in braces, where a color is expected: `var red:Color = {r: 230, g: 41, b: 55};`. The alpha defaults to 255.
  - `color`: The red, green, blue and alpha, each 0 to 255.

## FilePathList

*class* in [`engines/raylib/src/helix/raylib/FilePathList.hx`](../src/helix/raylib/FilePathList.hx), `import helix.raylib.FilePathList;`

Represents raylib's `FilePathList`: the paths of a directory's listing or of a drop.

```haxe
function new()
var capacity:Int
var count:Int
var paths:Array<String>
```

- `new`: Creates an empty list.
- `capacity`: Gets or sets the list's capacity, as raylib's: 8192 for `LoadDirectoryFilesExAsync`'s, the count for `LoadDirectoryFilesAsync`'s and 0 for `LoadDroppedFiles`'s.
- `count`: Gets or sets how many paths there are.
- `paths`: Gets or sets the paths.

## Font

*class* in [`engines/raylib/src/helix/raylib/Font.hx`](../src/helix/raylib/Font.hx), `import helix.raylib.Font;`

Represents raylib's `Font`: its glyphs, their places on its texture, and the texture.

```haxe
function new()
var baseSize:Int
var glyphCount:Int
var glyphPadding:Int
var texture:Texture2D
var recs:Array<Rectangle>
var glyphs:Array<GlyphInfo>
```

- `new`: Creates a font, its fields zero or empty. See `LoadFontExAsync` and the other loads for loading a font, and `Raylib.GetFontDefault` for obtaining raylib's default font.
- `baseSize`: Gets or sets the size the font was generated at, its glyphs' height in pixels.
- `glyphCount`: Gets or sets how many glyphs it has.
- `glyphPadding`: Gets or sets the padding around each glyph on its texture, in pixels.
- `texture`: Gets or sets the texture containing the glyphs.
- `recs`: Gets or sets each glyph's rectangle on the texture.
- `glyphs`: Gets or sets each glyph's character, offsets, advance and image.

## GlyphInfo

*class* in [`engines/raylib/src/helix/raylib/GlyphInfo.hx`](../src/helix/raylib/GlyphInfo.hx), `import helix.raylib.GlyphInfo;`

Represents one character of a `Font`: its code point, where it is positioned against the pen, how far the pen moves after it, and its image. `Font.glyphs` contains a font's, and `GetGlyphInfo` returns one.

```haxe
function new()
var value:Int
var offsetX:Int
var offsetY:Int
var advanceX:Int
var image:Image
```

- `new`: Creates a glyph, its fields zero and its image null.
- `value`: Gets or sets the character's code point (Unicode).
- `offsetX`: Gets or sets how far right of the pen the character's image is drawn, in pixels.
- `offsetY`: Gets or sets how far below the line's top the character's image is drawn, in pixels.
- `advanceX`: Gets or sets how far the pen moves right after the character, in pixels; 0 to move by its rectangle's width and `offsetX`.
- `image`: Gets or sets the character's image.

## GuiStyleProp

*class* in [`engines/raylib/src/helix/raylib/GuiStyleProp.hx`](../src/helix/raylib/GuiStyleProp.hx), `import helix.raylib.GuiStyleProp;`

Represents one property of raygui's style, as raygui's `GuiStyleProp` stores it for a style written as code: the control, the property and its value, as `GuiSetStyle` accepts them.

```haxe
function new(?controlId:Int = 0, ?propertyId:Int = 0, ?propertyValue:Int = 0)
var controlId:Int
var propertyId:Int
var propertyValue:Int
```

- `new`: Creates a style property.
  - `controlId`: The control.
  - `propertyId`: The property.
  - `propertyValue`: Its value.
- `controlId`: Gets or sets the control (`DEFAULT`, `BUTTON` and the rest).
- `propertyId`: Gets or sets the property (`BORDER_COLOR_NORMAL`, `TEXT_SIZE` and the rest).
- `propertyValue`: Gets or sets the property's value: a color as 0xRRGGBBAA, a size in pixels, or one of the property's values.

## Image

*class* in [`engines/raylib/src/helix/raylib/Image.hx`](../src/helix/raylib/Image.hx), `import helix.raylib.Image;`

Represents raylib's `Image`: pixels in memory, in one of raylib's pixel formats.

The bytes are laid out as raylib's: rows top first, each pixel `GetPixelDataSize(1, 1, format)` bytes.

16-bit values (the packed formats, the half floats) and 32-bit floats are little-endian.

An image with mipmaps stores its smaller levels after it, each half the size of the last.

The `Image*` functions change an image in place, as raylib's do through its pointer, replacing its fields.

```haxe
function new(?data:haxe.io.Bytes, ?width:Int = 0, ?height:Int = 0, ?mipmaps:Int = 0, ?format:Int = 0)
var data:Null<haxe.io.Bytes>
var width:Int
var height:Int
var mipmaps:Int
var format:Int
```

- `new`: Creates an image's record, its fields zero and its data null unless provided, as raylib's `Image image = { 0 }` is. See the `GenImage*` functions for creating an image, and `LoadImageAsync` for loading one.
  - `data`: Optional. The pixels.
  - `width`: The width, in pixels.
  - `height`: The height, in pixels.
  - `mipmaps`: The number of mipmap levels.
  - `format`: The pixel format (`PIXELFORMAT_*`).
- `data`: Gets or sets the pixels, or null when there aren't any.
- `width`: Gets or sets the width, in pixels.
- `height`: Gets or sets the height, in pixels.
- `mipmaps`: Gets or sets the number of mipmap levels, 1 for the image alone.
- `format`: Gets or sets the pixel format (`PIXELFORMAT_*`).

## Material

*class* in [`engines/raylib/src/helix/raylib/Material.hx`](../src/helix/raylib/Material.hx), `import helix.raylib.Material;`

Represents raylib's `Material`: a shader and its maps (`MATERIAL_MAP_*`).

A draw displays the diffuse map's texture and color.

The application retains a reference until `UnloadMaterial`, and each model using it retains one too. Freed when the last reference is released, which releases its maps' textures and its shader.

```haxe
function new(shader:Shader, maps:Array<MaterialMap>, ?params:Array<Float>)
var shader(default, set):Shader
var maps:Array<MaterialMap>
var params:Array<Float>
```

- `new`: Creates a material. See `Raylib.LoadMaterialDefault` for creating raylib's default material, and `LoadModelAsync` for loading a model's materials.
  - `shader`: The shader.
  - `maps`: The maps.
  - `params`: The values.
- `shader`: Gets or sets the material's shader.
  Assigning retains a copy of the record, counted as one of the shader's holders, and releases the shader it replaces.

  A freed material releases its shader. The default shader is never freed.
- `maps`: Gets the maps, `MAX_MATERIAL_MAPS` of them, by `MATERIAL_MAP_*`.
- `params`: Gets four values for a shader's own use.

## MaterialMap

*class* in [`engines/raylib/src/helix/raylib/MaterialMap.hx`](../src/helix/raylib/MaterialMap.hx), `import helix.raylib.MaterialMap;`

Represents raylib's `MaterialMap`: one of a material's maps (`MATERIAL_MAP_*`), a texture with a color and a value.

Retains a reference to its texture, so a texture the application unloads lives until the map's reference is released.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{?texture:Texture2D, ?color:Color, ?value:Float}
```

```haxe
var texture(default, set):Texture2D
var color:Color
var value:Float
```

- `texture`: Gets or sets the texture, id 0 when there isn't one, which draws as white.
  Assigning retains a copy of the record, counted as one of the texture's holders, and releases the texture it replaces.

  A freed material releases its maps' textures.
- `color`: Gets or sets the color.
- `value`: Gets or sets the value.

## Matrix

*abstract* in [`engines/raylib/src/helix/raylib/Matrix.hx`](../src/helix/raylib/Matrix.hx), `import helix.raylib.Matrix;`

Represents raylib's `Matrix`: 4 by 4, named by rows and stored by columns, as raylib's is. Wraps helix-math's `Matrix4` as raylib's `Matrix`. Operations on a `Matrix` accept an optional `out` argument that receives the result. A `Matrix` is passed as a `Matrix4` without a copy.

`m0, m4, m8, m12` is the first row.

`m0` to `m3` is the first column, stored first and sent to shaders first.

_Note that a `Matrix` is assigned by reference. `copy()` copies into `out` when provided, otherwise into a new `Matrix`._

```haxe
function new(?m0:Float = 0., ?m4:Float = 0., ?m8:Float = 0., ?m12:Float = 0., ?m1:Float = 0., ?m5:Float = 0., ?m9:Float = 0., ?m13:Float = 0., ?m2:Float = 0., ?m6:Float = 0., ?m10:Float = 0., ?m14:Float = 0., ?m3:Float = 0., ?m7:Float = 0., ?m11:Float = 0., ?m15:Float = 0.)
var m0(get, set):Float
var m4(get, set):Float
var m8(get, set):Float
var m12(get, set):Float
var m1(get, set):Float
var m5(get, set):Float
var m9(get, set):Float
var m13(get, set):Float
var m2(get, set):Float
var m6(get, set):Float
var m10(get, set):Float
var m14(get, set):Float
var m3(get, set):Float
var m7(get, set):Float
var m11(get, set):Float
var m15(get, set):Float
static function fromObject(matrix:{m9:Null<Float>, m8:Null<Float>, m7:Null<Float>, m6:Null<Float>, m5:Null<Float>, m4:Null<Float>, m3:Null<Float>, m2:Null<Float>, m15:Null<Float>, m14:Null<Float>, m13:Null<Float>, m12:Null<Float>, m11:Null<Float>, m10:Null<Float>, m1:Null<Float>, m0:Null<Float>}):Matrix
function copy(?out:Matrix):Matrix
```

- `new`: Creates a matrix from its 16 numbers, row by row. Each defaults to 0.
  - `m0`: Row 1, column 1.
  - `m4`: Row 1, column 2.
  - `m8`: Row 1, column 3.
  - `m12`: Row 1, column 4.
  - `m1`: Row 2, column 1.
  - `m5`: Row 2, column 2.
  - `m9`: Row 2, column 3.
  - `m13`: Row 2, column 4.
  - `m2`: Row 3, column 1.
  - `m6`: Row 3, column 2.
  - `m10`: Row 3, column 3.
  - `m14`: Row 3, column 4.
  - `m3`: Row 4, column 1.
  - `m7`: Row 4, column 2.
  - `m11`: Row 4, column 3.
  - `m15`: Row 4, column 4.
- `m0`: Gets or sets row 1, column 1.
- `m4`: Gets or sets row 1, column 2.
- `m8`: Gets or sets row 1, column 3.
- `m12`: Gets or sets row 1, column 4.
- `m1`: Gets or sets row 2, column 1.
- `m5`: Gets or sets row 2, column 2.
- `m9`: Gets or sets row 2, column 3.
- `m13`: Gets or sets row 2, column 4.
- `m2`: Gets or sets row 3, column 1.
- `m6`: Gets or sets row 3, column 2.
- `m10`: Gets or sets row 3, column 3.
- `m14`: Gets or sets row 3, column 4.
- `m3`: Gets or sets row 4, column 1.
- `m7`: Gets or sets row 4, column 2.
- `m11`: Gets or sets row 4, column 3.
- `m15`: Gets or sets row 4, column 4.
- `fromObject`: Creates a matrix from an object in braces, where a matrix is expected: `var m:Matrix = {m0: 1, m5: 1, m10: 1, m15: 1};`. A number left out is 0.
  - `matrix`: The numbers, each named as a `Matrix`'s.
- `copy`: Returns a separate copy.
  - `out`: Optional. The Matrix to copy into instead of creating one; a new one when omitted.
  - returns: The copy: out, when provided.

## Mesh

*class* in [`engines/raylib/src/helix/raylib/Mesh.hx`](../src/helix/raylib/Mesh.hx), `import helix.raylib.Mesh;`

Represents raylib's `Mesh`: vertices, and its triangles' indices when it has them.

`Raylib.UploadMesh` sends a mesh to the GPU. `LoadModelAsync` and the `GenMesh*` functions upload theirs themselves.

The application retains a reference until `UnloadMesh`, and each model using it retains one too. Its GPU buffers are freed when the last reference is released.

```haxe
function new()
var vertexCount:Int
var triangleCount:Int
var vertices:Null<Array<Float>>
var texcoords:Null<Array<Float>>
var texcoords2:Null<Array<Float>>
var normals:Null<Array<Float>>
var tangents:Null<Array<Float>>
var colors:Null<Array<Int>>
var indices:Null<Array<Int>>
var animVertices(get, default):Null<Array<Float>>
var animNormals(get, default):Null<Array<Float>>
var boneIds:Null<Array<Int>>
var boneWeights:Null<Array<Float>>
var boneMatrices:Null<Array<Matrix>>
var boneCount:Int
```

- `new`: Creates an empty mesh.
- `vertexCount`: Gets or sets the number of vertices.
- `triangleCount`: Gets or sets the number of triangles.
- `vertices`: Gets or sets the positions, x, y and z a vertex.
- `texcoords`: Gets or sets the texture coordinates, u and v a vertex, or null when the mesh doesn't have them.
- `texcoords2`: Gets or sets the second texture coordinates, u and v a vertex, or null when the mesh doesn't have them.
- `normals`: Gets or sets the normals, x, y and z a vertex, or null when the mesh doesn't have them.
- `tangents`: Gets or sets the tangents, x, y, z and w a vertex, or null when the mesh doesn't have them.
  w is 1 or -1, the way the bitangent turns.

  `GenMeshTangents` generates them.
- `colors`: Gets or sets the colors, r, g, b and a a vertex, 0 to 255, or null for white.
- `indices`: Gets or sets the indices, three a triangle, or null for vertices read three at a time.
- `animVertices`: Gets or sets the vertices' positions after `UpdateModelAnimation` last moved them, x, y and z a vertex, or null until it has.
  Worked out on the CPU when first read after a call that moved them, from the pose that call left, as raylib's `UpdateModelAnimation` moves them.

  A draw reads them only for a mesh drawn through the CPU path (see `UpdateModelAnimation`), or in wire or point mode.
- `animNormals`: Gets or sets the vertices' normals after `UpdateModelAnimation` last turned them, or null until it has or for a mesh without normals.
  Each is moved by its bones' matrices inverted and transposed, and not normalized, as raylib's are.

  Worked out on the CPU when first read, as `animVertices` are.
- `boneIds`: Gets or sets the bones each vertex follows, four a vertex, as indices into its model's `bones` (0 to 255), or null when the mesh doesn't have them.
  A shader reads them as floats, in the attribute `vertexBoneIds` (raylib 5.5's name) or `vertexBoneIndices` (6.2's).
- `boneWeights`: Gets or sets how much each of a vertex's four bones moves it, or null when the mesh doesn't have them.
  A shader reads them in the attribute `vertexBoneWeights`.
- `boneMatrices`: Gets or sets the bones' matrices, by bone, each moving a vertex from where the skin was bound to where the bone is now, or null for a mesh without bones.
  `UpdateModelAnimationBones` sets them. Shared by a model's meshes.

  A draw passes them to a shader declaring `uniform mat4 boneMatrices[N]`.

  A shader including `<helix/raylib/shaders/skinning.glsl>` reads the pose the model received at its last `UpdateModelAnimation` or `UpdateModelAnimationBones`, not this array. Assigning one model's array to another model's meshes doesn't pose anything, so each model requires its own call.
- `boneCount`: Gets or sets the number of bones, the model's.

## Model

*class* in [`engines/raylib/src/helix/raylib/Model.hx`](../src/helix/raylib/Model.hx), `import helix.raylib.Model;`

Represents raylib's `Model`: meshes, materials, each mesh's material, and a transform.

Retains a reference to each of its meshes and materials, released by `UnloadModel` or by replacing them.

```haxe
function new(meshes:Array<Mesh>, materials:Array<Material>, meshMaterial:Array<Int>)
var transform:Matrix
var meshCount:Int
var materialCount:Int
var meshes(default, set):ModelMeshes
var materials(default, set):ModelMaterials
var meshMaterial:Array<Int>
var boneCount:Int
var bones:Null<Array<BoneInfo>>
var bindPose:Null<Array<Transform>>
```

- `new`: Creates a model containing the meshes and materials. See `LoadModelAsync` for loading a model, and `Raylib.LoadModelFromMesh` for creating one of a mesh.
  - `meshes`: The meshes.
  - `materials`: The materials.
  - `meshMaterial`: Each mesh's material.
- `transform`: Gets or sets the transform applied before `DrawModel`'s position, rotation and scale.
- `meshCount`: Gets the number of meshes, set when `meshes` is.
- `materialCount`: Gets the number of materials, set when `materials` is.
- `meshes`: Gets or sets the meshes, each retained by the model.
  Setting copies the array, retains its meshes, releases the ones it replaces and sets `meshCount`.
- `materials`: Gets or sets the materials, each retained by the model.
  Setting copies the array, retains its materials, releases the ones it replaces and sets `materialCount`.
- `meshMaterial`: Gets the material of each mesh, by its index in `materials`.
- `boneCount`: Gets or sets the number of bones, the joints of the file's first skin, or 0 for a model without one.
- `bones`: Gets or sets the bones, or null without a skin.
  The file's first skin's joints, in its order, each parent the nearest joint above it.
- `bindPose`: Gets or sets each bone's transform in the model as the skin was bound to it, or null without a skin.
  Each is its inverse bind matrix inverted, or its node's at rest for a file that doesn't have one.

## ModelAnimation

*class* in [`engines/raylib/src/helix/raylib/ModelAnimation.hx`](../src/helix/raylib/ModelAnimation.hx), `import helix.raylib.ModelAnimation;`

Represents raylib's `ModelAnimation`: a skeleton's poses, frame by frame.

`LoadModelAnimationsAsync` creates them at 60 frames a second.

`Raylib.UpdateModelAnimation` poses a model by one.

```haxe
function new()
var boneCount:Int
var frameCount:Int
var bones:Null<Array<BoneInfo>>
var framePoses:Null<Array<Array<Transform>>>
var name:String
```

- `new`: Creates an animation without frames.
- `boneCount`: Gets or sets the number of bones. A model the animation moves has the same number (`Raylib.IsModelAnimationValid`).
- `frameCount`: Gets or sets the number of frames.
- `bones`: Gets or sets the bones, as the model's are.
- `framePoses`: Gets or sets each frame's pose: for each bone, its transform in the model, not relative to its parent (the parent's is already in it).
- `name`: Gets or sets the name, the file's, or empty.

## ModelMaterials

*abstract* in [`engines/raylib/src/helix/raylib/ModelMaterials.hx`](../src/helix/raylib/ModelMaterials.hx), `import helix.raylib.ModelMaterials;`

Represents a model's materials, raylib's `model.materials`: read and written by index (`model.materials[0] = material`), iterated, and with a `length`.

An array assigned to `Model.materials` is copied, so changing the array afterwards doesn't change the model.

## ModelMeshes

*abstract* in [`engines/raylib/src/helix/raylib/ModelMeshes.hx`](../src/helix/raylib/ModelMeshes.hx), `import helix.raylib.ModelMeshes;`

Represents a model's meshes, raylib's `model.meshes`: read and written by index (`model.meshes[0] = mesh`), iterated, and with a `length`.

An array assigned to `Model.meshes` is copied, so changing the array afterwards doesn't change the model.

## Music

*class* in [`engines/raylib/src/helix/raylib/Music.hx`](../src/helix/raylib/Music.hx), `import helix.raylib.Music;`

Represents raylib's `Music`: a sound played as it is read, never stored whole, through helix-services' `Audio.stream`.

```haxe
var looping:Bool
var frameCount(get, never):Int
```

- `looping`: Gets or sets a value indicating whether the music starts again from its beginning when it ends. Defaults to true, as raylib's.
- `frameCount`: Gets the number of frames, at 44100 a second, or 0 until the length is known (`GetMusicTimeLength`).

## NPatchInfo

*class* in [`engines/raylib/src/helix/raylib/NPatchInfo.hx`](../src/helix/raylib/NPatchInfo.hx), `import helix.raylib.NPatchInfo;`

Represents raylib's `NPatchInfo`: how `DrawTextureNPatch` cuts a texture into a nine-patch or a three-patch.

_Note that a `NPatchInfo` is assigned by reference. `copy()` copies into `out` when provided, otherwise into a new `NPatchInfo`._

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{?source:Rectangle, ?left:Int, ?top:Int, ?right:Int, ?bottom:Int, ?layout:Int}
```

```haxe
var source:Rectangle
var left:Int
var top:Int
var right:Int
var bottom:Int
var layout:Int
function copy(?out:NPatchInfo):NPatchInfo
```

- `source`: Gets or sets the patch's rectangle on the texture, in texels.
- `left`: Gets or sets the left border's width, in texels.
- `top`: Gets or sets the top border's height, in texels.
- `right`: Gets or sets the right border's width, in texels.
- `bottom`: Gets or sets the bottom border's height, in texels.
- `layout`: Gets or sets the layout (`NPATCH_*`): nine patches, or three across or down.
- `copy`: Returns a separate copy. Its source rectangle is copied too.
  - `out`: Optional. The NPatchInfo to copy into instead of creating one; a new one when omitted.
  - returns: The copy: out, when provided.

## Quaternion

*typedef* in [`engines/raylib/src/helix/raylib/Quaternion.hx`](../src/helix/raylib/Quaternion.hx), `import helix.raylib.Quaternion;`
Types of other libraries it names: [`import helix.math.Quaternion;`](../../../libs/math/api/Quaternion.md).


Represents raylib's `Quaternion`: a rotation in three dimensions. An alias of helix-math's `Quaternion`. Operations on a `Quaternion` accept an optional `out` argument that receives the result.

Unlike the C implementation of raylib, `Quaternion` and `Vector4` are separate types.

_Note that a `Quaternion` is assigned by reference. `copy()` copies into `out` when provided, otherwise into a new `Quaternion`._

An alias of [`Quaternion`](../../../libs/math/api/Quaternion.md).

## Ray

*class* in [`engines/raylib/src/helix/raylib/Ray.hx`](../src/helix/raylib/Ray.hx), `import helix.raylib.Ray;`

Represents raylib's `Ray`: an origin and a direction.

_Note that a `Ray` is assigned by reference. `copy()` copies into `out` when provided, otherwise into a new `Ray`._

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{?position:Vector3, ?direction:Vector3}
```

```haxe
var position:Vector3
var direction:Vector3
function copy(?out:Ray):Ray
```

- `position`: Gets or sets the origin.
- `direction`: Gets or sets the direction, of length 1.
- `copy`: Returns a separate copy. Its position and direction are copied too.
  - `out`: Optional. The Ray to copy into instead of creating one; a new one when omitted.
  - returns: The copy: out, when provided.

## RayCollision

*class* in [`engines/raylib/src/helix/raylib/RayCollision.hx`](../src/helix/raylib/RayCollision.hx), `import helix.raylib.RayCollision;`

Represents raylib's `RayCollision`: whether and where a ray hit.

_Note that a `RayCollision` is assigned by reference. `copy()` copies into `out` when provided, otherwise into a new `RayCollision`._

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{?hit:Bool, ?distance:Float, ?point:Vector3, ?normal:Vector3}
```

```haxe
var hit:Bool
var distance:Float
var point:Vector3
var normal:Vector3
function copy(?out:RayCollision):RayCollision
```

- `hit`: Gets or sets a value indicating whether the ray hit.
- `distance`: Gets or sets the distance to the hit.
- `point`: Gets or sets the point hit.
- `normal`: Gets or sets the surface's normal there.
- `copy`: Returns a separate copy. Its point and normal are copied too.
  - `out`: Optional. The RayCollision to copy into instead of creating one; a new one when omitted.
  - returns: The copy: out, when provided.

## Raygui

*class* in [`engines/raylib/src/helix/raylib/Raygui.hx`](../src/helix/raylib/Raygui.hx), `import helix.raylib.Raygui;`

Provides raygui's API, raylib's immediate-mode GUI, from `raygui.h`. Imported alongside `Raylib`:

```haxe
import helix.raylib.Raylib.*;
import helix.raylib.Raygui.*;
```

_Note that controls that change the value of an `Int`, `Float`, `Bool`, `String` or `Color` argument expect the argument provided within a single element array:_

```haxe
var checked = [false];
GuiCheckBox(bounds, "On", checked);
if (checked[0]) ...
```

Its members are on their own page: [raygui.md](raygui.md).

### Unsupported in helix-raylib

Each of these is raylib's name (or emscripten's, which raylib's web applications call), and a call to it is unsupported, its message stating what to use instead.

`GuiLoadIcons`.

## Raylib

*class* in [`engines/raylib/src/helix/raylib/Raylib.hx`](../src/helix/raylib/Raylib.hx), `import helix.raylib.Raylib;`

Provides raylib 5.5's functions, constants and colors from `raylib.h`. Imported with `import helix.raylib.Raylib.*;`.

_Note that an application loops as raylib's does: `while (!WindowShouldClose()) { BeginDrawing(); ...; EndDrawing(); }`._

Its members are on their own pages:

- [constants.md](constants.md): Raylib's constants
- [core.md](core.md): rcore: the window and frame, input, files, cameras and shaders
- [shapes.md](shapes.md): rshapes: 2D shapes and collisions
- [textures.md](textures.md): rtextures: textures, render textures and colors
- [text.md](text.md): rtext: text
- [models.md](models.md): rmodels: 3D shapes, models, meshes and rays
- [audio.md](audio.md): raudio: sound

### Unsupported in helix-raylib

Each of these is raylib's name (or emscripten's, which raylib's web applications call), and a call to it is unsupported, its message stating what to use instead.

`GetWindowHandle`, `GetMonitorPhysicalWidth`, `GetMonitorPhysicalHeight`, `MemAlloc`, `MemRealloc`, `MemFree`, `emscripten_set_main_loop`, `emscripten_set_main_loop_arg`, `emscripten_cancel_main_loop`, `emscripten_run_script`, `emscripten_run_script_int`, `emscripten_run_script_string`, `emscripten_get_now`, `emscripten_sleep`, `LoadShader`, `LoadShaderFromMemory`, `LoadImageFromMemory`, `LoadImageAnimFromMemory`, `LoadFontFromMemory`, `LoadFontData`, `TextCopy`, `TextAppend`, `LoadWaveFromMemory`, `AttachAudioStreamProcessor`, `DetachAudioStreamProcessor`, `AttachAudioMixedProcessor`, `DetachAudioMixedProcessor`.

## Raylib6

*class* in [`engines/raylib/src/helix/raylib/Raylib6.hx`](../src/helix/raylib/Raylib6.hx), `import helix.raylib.Raylib6;`

Provides a collection of functions introduced with raylib 6.0. Imported alongside `Raylib`:

```haxe
import helix.raylib.Raylib.*;
import helix.raylib.Raylib6.*;
```

Its members are on their own page: [raylib6.md](raylib6.md).

## Raymath

*class* in [`engines/raylib/src/helix/raylib/Raymath.hx`](../src/helix/raylib/Raymath.hx), `import helix.raylib.Raymath;`

Provides raymath's API from `raymath.h`. Imported alongside `Raylib`:

```haxe
import helix.raylib.Raylib.*;
import helix.raylib.Raymath.*;
```

Each function returning a vector, a quaternion, a matrix or an array has an optional out as its last argument. With one, the result is written into it and it is returned, so a call each frame doesn't allocate anything. The out may be any argument of its type.

Its members are on their own page: [raymath.md](raymath.md).

## Rectangle

*class* in [`engines/raylib/src/helix/raylib/Rectangle.hx`](../src/helix/raylib/Rectangle.hx), `import helix.raylib.Rectangle;`

Represents raylib's `Rectangle`: its top-left corner and its size.

_Note that a `Rectangle` is assigned by reference. `copy()` copies into `out` when provided, otherwise into a new `Rectangle`._

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{?x:Float, ?y:Float, ?width:Float, ?height:Float}
```

```haxe
var x:Float
var y:Float
var width:Float
var height:Float
function copy(?out:Rectangle):Rectangle
```

- `x`: Gets or sets the left edge.
- `y`: Gets or sets the top edge.
- `width`: Gets or sets the width.
- `height`: Gets or sets the height.
- `copy`: Returns a separate copy.
  - `out`: Optional. The Rectangle to copy into instead of creating one; a new one when omitted.
  - returns: The copy: out, when provided.

## RenderTexture

*class* in [`engines/raylib/src/helix/raylib/RenderTexture.hx`](../src/helix/raylib/RenderTexture.hx), `import helix.raylib.RenderTexture;`

Represents raylib's `RenderTexture`, also its `RenderTexture2D`: a texture drawn into between `BeginTextureMode` and `EndTextureMode`.

The texture is upside down, as in raylib. Drawing it with a negative source height displays it the right way up.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{?id:Int, ?texture:Texture2D, ?depth:Texture2D}
```

```haxe
var id:Int
var texture:Texture2D
var depth:Texture2D
```

- `id`: Gets the render target's handle, 0 when there isn't one.
- `texture`: Gets the color the render texture contains.
- `depth`: Gets the depth the render texture is drawn with, which can't be sampled, so its id is 0.

## RenderTexture2D

*typedef* in [`engines/raylib/src/helix/raylib/RenderTexture2D.hx`](../src/helix/raylib/RenderTexture2D.hx), `import helix.raylib.RenderTexture2D;`

Represents raylib's `RenderTexture2D`, the same type as `RenderTexture`.

An alias of [`RenderTexture`](types.md#rendertexture).

## Rlgl

*class* in [`engines/raylib/src/helix/raylib/Rlgl.hx`](../src/helix/raylib/Rlgl.hx), `import helix.raylib.Rlgl;`

Provides rlgl's API from `rlgl.h`. Imported alongside `Raylib`:

```haxe
import helix.raylib.Raylib.*;
import helix.raylib.Rlgl.*;
```

Its members are on their own page: [rlgl.md](rlgl.md).

### Unsupported in helix-raylib

Each of these is raylib's name (or emscripten's, which raylib's web applications call), and a call to it is unsupported, its message stating what to use instead.

`rlEnableVertexArray`, `rlDisableVertexArray`, `rlEnableVertexBuffer`, `rlDisableVertexBuffer`, `rlEnableVertexBufferElement`, `rlDisableVertexBufferElement`, `rlEnableVertexAttribute`, `rlDisableVertexAttribute`, `rlEnableStatePointer`, `rlDisableStatePointer`, `rlActiveTextureSlot`, `rlEnableTexture`, `rlDisableTexture`, `rlEnableTextureCubemap`, `rlDisableTextureCubemap`, `rlTextureParameters`, `rlCubemapParameters`, `rlEnableShader`, `rlDisableShader`, `rlEnableFramebuffer`, `rlDisableFramebuffer`, `rlGetActiveFramebuffer`, `rlActiveDrawBuffers`, `rlBlitFramebuffer`, `rlBindFramebuffer`, `rlCheckErrors`, `rlglInit`, `rlglClose`, `rlLoadExtensions`, `rlGetVersion`, `rlGetTextureIdDefault`, `rlGetShaderIdDefault`, `rlGetShaderLocsDefault`, `rlLoadRenderBatch`, `rlUnloadRenderBatch`, `rlDrawRenderBatch`, `rlSetRenderBatchActive`, `rlLoadVertexArray`, `rlLoadVertexBuffer`, `rlLoadVertexBufferElement`, `rlUpdateVertexBuffer`, `rlUpdateVertexBufferElements`, `rlUnloadVertexArray`, `rlUnloadVertexBuffer`, `rlSetVertexAttribute`, `rlSetVertexAttributeDivisor`, `rlSetVertexAttributeDefault`, `rlDrawVertexArray`, `rlDrawVertexArrayElements`, `rlDrawVertexArrayInstanced`, `rlDrawVertexArrayElementsInstanced`, `rlLoadTexture`, `rlLoadTextureDepth`, `rlLoadTextureCubemap`, `rlUpdateTexture`, `rlGetGlTextureFormats`, `rlUnloadTexture`, `rlGenTextureMipmaps`, `rlReadTexturePixels`, `rlReadScreenPixels`, `rlLoadFramebuffer`, `rlFramebufferAttach`, `rlFramebufferComplete`, `rlUnloadFramebuffer`, `rlLoadShaderCode`, `rlCompileShader`, `rlLoadShaderProgram`, `rlUnloadShaderProgram`, `rlGetLocationUniform`, `rlGetLocationAttrib`, `rlSetUniform`, `rlSetUniformMatrix`, `rlSetUniformMatrices`, `rlSetUniformSampler`, `rlSetShader`, `rlLoadComputeShaderProgram`, `rlComputeShaderDispatch`, `rlLoadShaderBuffer`, `rlUnloadShaderBuffer`, `rlUpdateShaderBuffer`, `rlBindShaderBuffer`, `rlReadShaderBuffer`, `rlCopyShaderBuffer`, `rlGetShaderBufferSize`, `rlBindImageTexture`, `rlLoadDrawCube`, `rlLoadDrawQuad`.

## Shader

*class* in [`engines/raylib/src/helix/raylib/Shader.hx`](../src/helix/raylib/Shader.hx), `import helix.raylib.Shader;`

Represents raylib's `Shader`: a program and the locations of what it declares.

Created by `LoadCompiledShaderAsync` or `LoadCompiledShaderFromMemory`, or by helix-raylib's own, such as `LoadPbrShader` (`helix.raylib.extras.Lighting`).

```haxe
var id(default, null):Int
var locs(default, null):Array<Int>
```

- `id`: Gets the program's handle, 0 when there isn't one.
- `locs`: Gets the locations of the values raylib sets itself, by `SHADER_LOC_*`, -1 for each the shader doesn't declare.
  An application may set them, as raylib's applications do. Values are located by name here, so setting them doesn't change anything.

## Sound

*class* in [`engines/raylib/src/helix/raylib/Sound.hx`](../src/helix/raylib/Sound.hx), `import helix.raylib.Sound;`

Represents raylib's `Sound`: a sound stored whole, played by `Raylib.PlaySound`, over helix-services' `Audio`.

```haxe
var frameCount(default, null):Int
```

- `frameCount`: Gets the number of frames, at 44100 a second, or 0 until the sound is loaded.

## Texture

*typedef* in [`engines/raylib/src/helix/raylib/Texture.hx`](../src/helix/raylib/Texture.hx), `import helix.raylib.Texture;`

Represents raylib's `Texture`, the same type as `Texture2D`.

An alias of [`Texture2D`](types.md#texture2d).

## Texture2D

*class* in [`engines/raylib/src/helix/raylib/Texture2D.hx`](../src/helix/raylib/Texture2D.hx), `import helix.raylib.Texture2D;`

Represents raylib's `Texture2D`: an image on the GPU.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{?id:Int, ?width:Int, ?height:Int, ?mipmaps:Int, ?format:Int}
```

```haxe
var id:Int
var width:Int
var height:Int
var mipmaps:Int
var format:Int
```

- `id`: Gets the texture's handle, 0 when there isn't one.
- `width`: Gets the width, in pixels.
- `height`: Gets the height, in pixels.
- `mipmaps`: Gets the number of mipmap levels, 1 when the texture doesn't have mipmaps.
- `format`: Gets the pixel format: the image's for a texture created from one (`LoadTextureFromImage`), or `PIXELFORMAT_UNCOMPRESSED_R8G8B8A8` for the rest.
  A glTF model's roughness and metalness maps are `PIXELFORMAT_UNCOMPRESSED_GRAYSCALE`.

  The pixels are RGBA on the GPU whatever the format.

## TextureCubemap

*typedef* in [`engines/raylib/src/helix/raylib/TextureCubemap.hx`](../src/helix/raylib/TextureCubemap.hx), `import helix.raylib.TextureCubemap;`

Represents raylib's `TextureCubemap`, the same type as `Texture`: a cubemap's record.

Created by `Raylib.LoadTextureCubemap`.

An alias of [`Texture`](types.md#texture).

## Transform

*class* in [`engines/raylib/src/helix/raylib/Transform.hx`](../src/helix/raylib/Transform.hx), `import helix.raylib.Transform;`

Represents raylib's `Transform`: a translation, a rotation and a scale, as a bone's pose stores them.

_Note that a `Transform` is assigned by reference. `copy()` copies into `out` when provided, otherwise into a new `Transform`._

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{?translation:Vector3, ?rotation:Quaternion, ?scale:Vector3}
```

```haxe
var translation:Vector3
var rotation:Quaternion
var scale:Vector3
function copy(?out:Transform):Transform
```

- `translation`: Gets or sets the translation.
- `rotation`: Gets or sets the rotation, a quaternion.
- `scale`: Gets or sets the scale on each axis.
- `copy`: Returns a separate copy. Its vectors are copied too.
  - `out`: Optional. The Transform to copy into instead of creating one; a new one when omitted.
  - returns: The copy: out, when provided.

## Vector2

*typedef* in [`engines/raylib/src/helix/raylib/Vector2.hx`](../src/helix/raylib/Vector2.hx), `import helix.raylib.Vector2;`
Types of other libraries it names: [`import helix.math.Vector2;`](../../../libs/math/api/Vector2.md).


Represents raylib's `Vector2`: a point or a direction in two dimensions. An alias of helix-math's `Vector2`. Operations on a `Vector2` accept an optional `out` argument that receives the result.

_Note that a `Vector2` is assigned by reference. `copy()` copies into `out` when provided, otherwise into a new `Vector2`._

An alias of [`Vector2`](../../../libs/math/api/Vector2.md).

## Vector3

*typedef* in [`engines/raylib/src/helix/raylib/Vector3.hx`](../src/helix/raylib/Vector3.hx), `import helix.raylib.Vector3;`
Types of other libraries it names: [`import helix.math.Vector3;`](../../../libs/math/api/Vector3.md).


Represents raylib's `Vector3`: a point or a direction in three dimensions. An alias of helix-math's `Vector3`. Operations on a `Vector3` accept an optional `out` argument that receives the result.

_Note that a `Vector3` is assigned by reference. `copy()` copies into `out` when provided, otherwise into a new `Vector3`._

An alias of [`Vector3`](../../../libs/math/api/Vector3.md).

## Vector4

*typedef* in [`engines/raylib/src/helix/raylib/Vector4.hx`](../src/helix/raylib/Vector4.hx), `import helix.raylib.Vector4;`
Types of other libraries it names: [`import helix.math.Vector4;`](../../../libs/math/api/Vector4.md).


Represents raylib's `Vector4`: four components. An alias of helix-math's `Vector4`. Operations on a `Vector4` accept an optional `out` argument that receives the result. `Quaternion` is a separate type.

_Note that a `Vector4` is assigned by reference. `copy()` copies into `out` when provided, otherwise into a new `Vector4`._

An alias of [`Vector4`](../../../libs/math/api/Vector4.md).

## VrDeviceInfo

*class* in [`engines/raylib/src/helix/raylib/VrDeviceInfo.hx`](../src/helix/raylib/VrDeviceInfo.hx), `import helix.raylib.VrDeviceInfo;`

Represents raylib's `VrDeviceInfo`: a head-mounted display's parameters.

`LoadVrStereoConfig` creates a stereo config from them.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{?hResolution:Int, ?vResolution:Int, ?hScreenSize:Float, ?vScreenSize:Float, ?eyeToScreenDistance:Float, ?lensSeparationDistance:Float, ?interpupillaryDistance:Float, ?lensDistortionValues:Array<Float>, ?chromaAbCorrection:Array<Float>}
```

```haxe
var hResolution:Int
var vResolution:Int
var hScreenSize:Float
var vScreenSize:Float
var eyeToScreenDistance:Float
var lensSeparationDistance:Float
var interpupillaryDistance:Float
var lensDistortionValues:Array<Float>
var chromaAbCorrection:Array<Float>
```

- `hResolution`: Gets or sets the horizontal resolution, in pixels.
- `vResolution`: Gets or sets the vertical resolution, in pixels.
- `hScreenSize`: Gets or sets the screen's horizontal size, in meters.
- `vScreenSize`: Gets or sets the screen's vertical size, in meters.
- `eyeToScreenDistance`: Gets or sets the distance from the eyes to the screen, in meters.
- `lensSeparationDistance`: Gets or sets the distance between the lenses' centers, in meters.
- `interpupillaryDistance`: Gets or sets the distance between the pupils, in meters.
- `lensDistortionValues`: Gets or sets the lenses' four distortion constants.
- `chromaAbCorrection`: Gets or sets the four chromatic aberration correction parameters.

## VrStereoConfig

*class* in [`engines/raylib/src/helix/raylib/VrStereoConfig.hx`](../src/helix/raylib/VrStereoConfig.hx), `import helix.raylib.VrStereoConfig;`

Represents raylib's `VrStereoConfig`: each eye's projection and view offset for `BeginVrStereoMode`, and the values a distortion shader reads.

`LoadVrStereoConfig` computes them from a `VrDeviceInfo`.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{?projection:Array<Matrix>, ?viewOffset:Array<Matrix>, ?leftLensCenter:Array<Float>, ?rightLensCenter:Array<Float>, ?leftScreenCenter:Array<Float>, ?rightScreenCenter:Array<Float>, ?scale:Array<Float>, ?scaleIn:Array<Float>}
```

```haxe
var projection:Array<Matrix>
var viewOffset:Array<Matrix>
var leftLensCenter:Array<Float>
var rightLensCenter:Array<Float>
var leftScreenCenter:Array<Float>
var rightScreenCenter:Array<Float>
var scale:Array<Float>
var scaleIn:Array<Float>
```

- `projection`: Gets or sets each eye's projection, the first drawn in the left half.
- `viewOffset`: Gets or sets each eye's view offset, applied after the view.
- `leftLensCenter`: Gets or sets the left lens's center, x and y, 0 to 1 across the render target.
- `rightLensCenter`: Gets or sets the right lens's center.
- `leftScreenCenter`: Gets or sets the left screen half's center.
- `rightScreenCenter`: Gets or sets the right screen half's center.
- `scale`: Gets or sets the distortion's scale, x and y.
- `scaleIn`: Gets or sets the distortion's input scale, x and y.

## Wave

*class* in [`engines/raylib/src/helix/raylib/Wave.hx`](../src/helix/raylib/Wave.hx), `import helix.raylib.Wave;`

Represents raylib's `Wave`: sound samples in memory, as `LoadWaveAsync` reads them and `LoadSoundFromWave` plays them.

The samples are interleaved, a frame a sample for each channel, left first.

A sample is 8-bit unsigned, 16-bit signed or 32-bit float, little-endian.

The `Wave*` functions change a wave in place, as raylib's do through its pointer, replacing its fields.

```haxe
function new(?frameCount:Int = 0, ?sampleRate:Int = 0, ?sampleSize:Int = 0, ?channels:Int = 0, ?data:haxe.io.Bytes)
var frameCount:Int
var sampleRate:Int
var sampleSize:Int
var channels:Int
var data:Null<haxe.io.Bytes>
```

- `new`: Creates a wave's record, its fields zero and its data null unless provided, as raylib's `Wave wave = { 0 }` is.
  - `frameCount`: The number of frames.
  - `sampleRate`: The frames a second.
  - `sampleSize`: The bits in a sample.
  - `channels`: The number of channels.
  - `data`: Optional. The samples.
- `frameCount`: Gets or sets the number of frames, a sample for each channel.
- `sampleRate`: Gets or sets the frames a second.
- `sampleSize`: Gets or sets the bits in a sample: 8, 16 or 32.
- `channels`: Gets or sets the number of channels: 1 is mono, 2 stereo.
- `data`: Gets or sets the samples, or null when there aren't any.
