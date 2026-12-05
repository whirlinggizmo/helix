# helix.services.models

[Back to the library](README.md)

## ModelData

*class* in [`libs/services/src/helix/services/models/ModelData.hx`](../src/helix/services/models/ModelData.hx), `import helix.services.models.ModelData;`

Represents a model as `Models` reads it: its meshes, with their nodes' transforms applied to them, its materials, and its images decoded for the GPU (`ModelImage`). A glTF file and an OBJ file produce the same kinds: an OBJ file's materials are converted to glTF materials (`materials`), and it doesn't have a skeleton, skins or animations.

```haxe
final path:String
final meshes:Array<Mesh3d>
final meshMaterialIndices:Array<Int>
final meshSkinIndices:Array<Int>
final meshTransforms:Array<Matrix4>
final skeleton:Null<Skeleton3d>
final skins:Array<Skin3d>
final animations:Array<Animation3d>
final materials:Array<GltfMaterial>
final images:Array<Null<ModelImage>>
function findAnimation(name:String):Int
function dispose():Void
```

- `path`: Gets the file it was read from, as the assets name it.
- `meshes`: Gets the meshes, each node's triangles in the scene's order: its transform in their positions, normals and tangents, but for a skinned mesh's (`meshSkinIndices`), whose vertices are as the file stores them, in the space its skin binds them in, as glTF has it. An OBJ file's are a mesh for each object, group and material (`ObjFile.computeParts`), in the order of their first faces, their texture coordinates' v running down the image as glTF's do.
- `meshMaterialIndices`: Gets the index of each mesh's material in `materials`, beside it in `meshes`; -1 for a mesh without one (an OBJ file's faces before any `usemtl`).
- `meshSkinIndices`: Gets the index of each mesh's skin in `skins`, beside it in `meshes`; -1 for a mesh without one.
- `meshTransforms`: Gets each mesh's node's transform in the model, beside it in `meshes`. A mesh without a skin has it in its vertices already; a skinned one hasn't, and doesn't require it: its skin's matrices place it in the model. It is retained for an engine that places skinned meshes by their nodes anyway, as raylib does. An OBJ file's are identities.
- `skeleton`: Gets the skeleton its skinned meshes follow: every node any of the file's skins names as a joint, and the nodes above them, each a bone (its node's name, its parent, its node's own transform at rest), parents first; null for a model without skins.
- `skins`: Gets the skins, as the file has them, their bones the skeleton's.
- `animations`: Gets the animations of the skeleton's bones, each the file's animation's channels that move them (translation, rotation, scale); a channel moving another node, or morph weights, is omitted. Empty without a skeleton.
- `materials`: Gets the materials, as the file has them; a material names its images by their index in `images`.
  An OBJ file's are its `usemtl` names' materials, in `ObjFile.materialNames`' order, each converted to a glTF material: its name; its diffuse color and opacity (`MtlMaterial.computeDiffuse` and `computeOpacity`) the base color factor, its diffuse texture the base color image; its metalness and roughness `computeMetalness` and `computeRoughness`, without a metallic-roughness image; its normal map `computeNormalTexturePath`'s; its emissive color (`computeEmission`) the emissive factor, white when it names an emissive texture with that color black, and that texture the emissive image. It doesn't have an occlusion image. A name that isn't defined by any library is a material of every default.
- `images`: Gets the images, each decoded for the GPU with its file's bytes, by their index in the file; null for one that couldn't be read or decoded (the failure logged). An OBJ file's are the textures its materials name, each file once, in the order they are first named.
- `findAnimation`: Returns the index of the first animation of a name.
  - `name`: The name.
  - returns: Its index in `animations`, or -1 when there isn't one.
- `dispose`: Frees each image's decoded image still retained (`ModelImage.dispose`): those that weren't uploaded. The meshes, materials and each image's `encoded` stay.

## ModelImage

*class* in [`libs/services/src/helix/services/models/ModelImage.hx`](../src/helix/services/models/ModelImage.hx), `import helix.services.models.ModelImage;`

Represents one of a model's images: its file's bytes, and the image decoded for the GPU from them.

`Models` decodes each image through `Images.decodeForGpu`, so an application draws it without storing its pixels. What uploads it receives the decoded image once (`takeDecoded`) and disposes it once sent. `encoded` stays with the model, so the image can be decoded again (`Images.decodeForGpu`), as a texture lost with the GPU's context is.

```haxe
final path:String
final encoded:haxe.io.Bytes
final width:Int
final height:Int
function takeDecoded():Null<IDecodedImage>
function dispose():Void
```

- `path`: Gets the path of the image's own file, as the assets name it, or "" for an image contained in the model's file.
- `encoded`: Gets the image file's bytes: the file at `path`, or the model's bytes containing the image (a glTF buffer view, or a `data:` URI decoded). `Images.decodeForGpu` decodes them again.
- `width`: Gets its width, in pixels.
- `height`: Gets its height, in pixels.
- `takeDecoded`: Returns the image decoded for the GPU, once: the caller owns it, uploads it (`IGraphics.createTextureFromImage`) or reads its pixels, and disposes it after.
  - returns: The decoded image, or null once it was returned or disposed.
- `dispose`: Frees the decoded image while it is retained. `encoded` stays.

## Models

*class* in [`libs/services/src/helix/services/models/Models.hx`](../src/helix/services/models/Models.hx), `import helix.services.models.Models;`

Provides 3D models by path: a glTF 2.0 file (.gltf or .glb) or a Wavefront OBJ file (.obj) read through the assets, with the files it names (a glTF file's buffers and images, an OBJ file's material libraries and their textures) included and its images decoded for the GPU, as one `ModelData`. `loadGltf` and `loadObj` each read one format, so an application includes only the reader it calls. An application that receives a name as it executes chooses between them itself.

The file is read by helix-formats' `GltfFile`. Each node of its scene applies its transform, and its parents', to its meshes' positions, normals and tangents (`Mesh3d.transform`), so a model's meshes are drawn as they are; a skinned mesh's vertices stay as the file stores them, its skin's matrices placing it. Its skins become a skeleton (`ModelData.skeleton`), and its animations of that skeleton's bones `Animation3d`s. Only triangles are read; morph targets aren't yet.

An OBJ file is read by helix-formats' `ObjFile`, and the .mtl files it names by `MtlFile`: a file whose corners name a position, texture coordinate or normal it doesn't have fails, and a library that can't be read is logged and skipped, its materials' names then standing for materials with every value its default. Its faces become a mesh for each object, group and material (`ObjFile.computeParts`), each corner that differs a vertex of its own, its texture coordinates' v turned to run down the image as glTF's do, and its normals normalized, or computed from the triangles where the file doesn't have one for some of its corners. Its materials are returned as `GltfMaterial`s (`ModelData.materials` states how), and the textures they name decoded. It doesn't have a skeleton or animations.

Each image, contained in the model's file or in a file of its own, is decoded through `Images.decodeForGpu`, so in a page the application never stores its pixels: a `ModelImage` contains the decoded image for what uploads it, and the image file's bytes for decoding it again.

Its results arrive as the assets and images it reads through are polled.

```haxe
var models = new Models(assets, images);
models.loadGltf("trophy.glb", model -> trophy = model);
```

```haxe
function new(assets:Assets, images:Images)
function loadGltf(path:String, loaded:ModelData -> Void, ?failed:String -> Void):() -> Void
function loadObj(path:String, loaded:ModelData -> Void, ?failed:String -> Void):() -> Void
```

- `new`: Creates the models over the assets they are located in and the images that decode theirs.
  - `assets`: The assets the files are read through.
  - `images`: The images a model's are decoded by (`Images.decodeForGpu`).
- `loadGltf`: Loads a glTF 2.0 model (.gltf or .glb), the files it names and its images.
  - `path`: The file, as the assets name it.
  - `loaded`: Receives the model.
  - `failed`: Optional. Receives why it couldn't be loaded. When omitted, the failure is logged.
  - returns: A function that aborts the load; the callbacks aren't called after it, and once one was, it doesn't do anything.

  One of `loaded` or `failed` is called once, at a later poll, never during this call. A buffer the file names that can't be read fails the load; an image that can't be read or decoded is null in the model, and logged. A load that fails or is aborted disposes the images it decoded.
- `loadObj`: Loads a Wavefront OBJ model, the material libraries it names and their textures.
  - `path`: The file, as the assets name it.
  - `loaded`: Receives the model.
  - `failed`: Optional. Receives why it couldn't be loaded. When omitted, the failure is logged.
  - returns: A function that aborts the load; the callbacks aren't called after it, and once one was, it doesn't do anything.

  The file is read first, then each library it names (one that can't be read logged and skipped), then each texture its materials name, decoded (one that can't be, null in the model and logged). One of `loaded` or `failed` is called once, at a later poll, never during this call. A load that fails or is aborted disposes the images it decoded.
