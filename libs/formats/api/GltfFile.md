# GltfFile

[Back to the library](README.md)

*class* in [`libs/formats/src/helix/formats/gltf/GltfFile.hx`](../src/helix/formats/gltf/GltfFile.hx), `import helix.formats.gltf.GltfFile;`

Represents a glTF 2.0 model read from a .gltf or GLB file: its nodes, its scene, its meshes, materials and images, as plain data.

`read` accepts the file's bytes and its path. A buffer contained in the file (a GLB's BIN chunk, a base64 `data:` URI) is read then; one in a file of its own is listed in `missingBuffers`, its path resolved against the model's, for the caller to fetch and pass to `setBuffer`. `nodes`, `sceneNodeIndices` and `materials` are read with the file; `meshes` and `images` read the buffers when requested, and throw while a buffer they require is missing.

Accessors of every component type are read, normalized integers scaled to 0..1 or -1..1; one without a buffer view is zeros, and a sparse accessor throws. Positions and normals are in each mesh's own units: the nodes' transforms aren't applied. Skins and animations are read as the file has them, as `meshes` are; morph targets, cameras, texture samplers and the extensions but `KHR_materials_unlit` (`GltfMaterial.unlit`) and `KHR_materials_emissive_strength` (`GltfMaterial.emissiveStrength`) are not read yet.

```haxe
var model = GltfFile.read(bytes, "models/ship.gltf");
for (missing in model.missingBuffers) model.setBuffer(missing.bufferIndex, fetched(missing.path));
var positions = model.meshes[0].primitives[0].positions;
```

```haxe
static function read(bytes:haxe.io.Bytes, path:String):GltfFile
final nodes:Array<GltfNode>
final sceneNodeIndices:Array<Int>
final materials:Array<GltfMaterial>
var meshes(get, never):Array<GltfMesh>
var skins(get, never):Array<GltfSkin>
var animations(get, never):Array<GltfAnimation>
var images(get, never):Array<GltfImage>
var missingBuffers(get, never):Array<{path:String, bufferIndex:Int}>
function setBuffer(bufferIndex:Int, bytes:haxe.io.Bytes):Void
```

- `read`: Reads a glTF 2.0 model: a .gltf (its JSON, as UTF-8) or a GLB, distinguished by its first bytes.
  - `bytes`: The file's bytes.
  - `path`: The file's path, against whose directory the paths of its buffers and images are resolved.
  - returns: The model.
  - throws `String`: It isn't a glTF 2.0 file or a GLB, or its JSON isn't UTF-8 text or is broken, or a chunk is broken.

  Buffers contained in the file are read now; those in files of their own are listed in `missingBuffers`.
- `nodes`: Gets the model's nodes, in the file's order: nodes name each other, and `sceneNodeIndices` names its roots, by their index here.
- `sceneNodeIndices`: Gets the indices in `nodes` of the default scene's roots: the file's `scene`, or its first scene; without scenes, every node that isn't any node's child.
- `materials`: Gets the model's materials, in the file's order: a primitive names its own by its index here.
- `meshes`: Gets the model's meshes, in the file's order, read from the buffers when first requested.
  - throws `String`: A buffer a mesh requires is missing (`missingBuffers`, which the message names), or an accessor can't be read.
- `skins`: Gets the model's skins, in the file's order: a node names its own by its index here. Read from the buffers when first requested.
  - throws `String`: A buffer a skin's inverse bind matrices require is missing, or an accessor can't be read.
- `animations`: Gets the model's animations, in the file's order, read from the buffers when first requested.
  - throws `String`: A buffer a sampler requires is missing, or an accessor can't be read.
- `images`: Gets the model's images, in the file's order, those contained in a buffer read from it when first requested.
  - throws `String`: A buffer an image requires is missing (`missingBuffers`, which the message names).
- `missingBuffers`: Gets the buffers in files of their own that are still missing, each its index (`bufferIndex`) and its file's path: URI-decoded and resolved against the model's directory. Empty when every buffer is read.
- `setBuffer`: Sets a buffer in a file of its own to that file's bytes, so the meshes and images that require it can be read.
  - `bufferIndex`: The buffer's index, as `missingBuffers` lists it.
  - `bytes`: The buffer's file.
  - throws `String`: The index is out of range, or the bytes are fewer than the buffer's `byteLength`.
