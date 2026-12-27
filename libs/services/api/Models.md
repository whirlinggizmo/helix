# Models

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/models/Models.hx`](../src/helix/services/models/Models.hx), `import helix.services.models.Models;`

Provides 3D models by path: a glTF 2.0 file (.gltf or .glb) or a Wavefront OBJ file (.obj) read through the assets, with the files it names (a glTF file's buffers and images, an OBJ file's material libraries and their textures) included and its images decoded for the GPU, as one `ModelData`. `loadGltf` and `loadObj` each read one format, so an application includes only the reader it calls. An application that receives a name as it executes chooses between them itself.

The file is read by helix-formats' `GltfFile`. Each node of its scene applies its transform, and its parents', to its meshes' positions, normals and tangents (`MeshData.transform`), so a model's meshes are drawn as they are; a skinned mesh's vertices stay as the file stores them, its skin's matrices placing it. Its skins become a skeleton (`ModelData.skeleton`), and its animations of that skeleton's bones `Animation3d`s. Only triangles are read; morph targets aren't yet.

An OBJ file is read by helix-formats' `ObjFile`, and the .mtl files it names by `MtlFile`: a file whose corners name a position, texture coordinate or normal it doesn't have fails, and a library that can't be read is logged and skipped, its materials' names then standing for materials with every value its default. Its faces become a mesh for each object, group and material (`ObjFile.computeParts`), each corner that differs a vertex of its own, its texture coordinates' v turned to run down the image as glTF's do, and its normals normalized, or computed from the triangles where the file doesn't have one for some of its corners. Its materials are returned as `GltfMaterial`s (`ModelData.materials` states how), and the textures they name decoded. It doesn't have a skeleton or animations.

Each image, contained in the model's file or in a file of its own, is decoded through `Images.decodeForGpu`, so in a page the application never stores its pixels: an `EncodedImageData` contains the decoded image for what uploads it, and the image file's bytes for decoding it again.

Its results arrive as the assets and images it reads through are polled.

```haxe
var models = new Models(assets, images);
models.loadGltf("trophy.glb", model -> trophy = model);
```

```haxe
function new(assets:Assets, images:Images)
function loadGltf(path:String, loaded:ModelData -> Void, ?failed:String -> Void, ?imageLoader:ModelImageLoader):() -> Void
function loadObj(path:String, loaded:ModelData -> Void, ?failed:String -> Void, ?imageLoader:ModelImageLoader):() -> Void
```

- `new`: Creates the models over the assets they are located in and the images that decode theirs.
  - `assets`: The assets the files are read through.
  - `images`: The images a model's are decoded by (`Images.decodeForGpu`).
- `loadGltf`: Loads a glTF 2.0 model (.gltf or .glb), the files it names and its images.
  - `path`: The file, as the assets name it.
  - `loaded`: Receives the model.
  - `failed`: Optional. Receives why it couldn't be loaded. When omitted, the failure is logged.
  - `imageLoader`: Optional. Loads each image that is in a file of its own. When omitted, `Images.loadAsEncoded` does, and the image is the model's alone.
  - returns: A function that aborts the load; the callbacks aren't called after it, and once one was, it doesn't do anything.

  One of `loaded` or `failed` is called once, at a later poll, never during this call. A buffer the file names that can't be read fails the load; an image that can't be read or decoded is null in the model, and logged. A load that fails or is aborted disposes the images it decoded.
- `loadObj`: Loads a Wavefront OBJ model, the material libraries it names and their textures.
  - `path`: The file, as the assets name it.
  - `loaded`: Receives the model.
  - `failed`: Optional. Receives why it couldn't be loaded. When omitted, the failure is logged.
  - `imageLoader`: Optional. Loads each image that is in a file of its own. When omitted, `Images.loadAsEncoded` does, and the image is the model's alone.
  - returns: A function that aborts the load; the callbacks aren't called after it, and once one was, it doesn't do anything.

  The file is read first, then each library it names (one that can't be read logged and skipped), then each texture its materials name, decoded (one that can't be, null in the model and logged). One of `loaded` or `failed` is called once, at a later poll, never during this call. A load that fails or is aborted disposes the images it decoded.
