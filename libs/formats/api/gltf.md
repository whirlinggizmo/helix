# helix.formats.gltf

[Back to the library](README.md)

## GltfAnimation

*class* in [`libs/formats/src/helix/formats/gltf/GltfAnimation.hx`](../src/helix/formats/gltf/GltfAnimation.hx), `import helix.formats.gltf.GltfAnimation;`

Represents a glTF animation: channels, each moving one property of one node by a sampler's keys.

```haxe
final name:String
final channels:Array<GltfChannel>
final samplers:Array<GltfSampler>
```

- `name`: Gets its name: empty when the file doesn't have one.
- `channels`: Gets its channels.
- `samplers`: Gets its samplers, which the channels name by index.

## GltfChannel

*class* in [`libs/formats/src/helix/formats/gltf/GltfChannel.hx`](../src/helix/formats/gltf/GltfChannel.hx), `import helix.formats.gltf.GltfChannel;`

Represents one channel of a glTF animation: which node's property it moves, by which sampler.

```haxe
final nodeIndex:Int
final path:String
final samplerIndex:Int
```

- `nodeIndex`: Gets the index of the node it moves into `GltfFile.nodes`, or -1 when the file doesn't name one.
- `path`: Gets the property: "translation", "rotation" (a quaternion, x, y, z, w), "scale" or "weights" (morph targets).
- `samplerIndex`: Gets the index of its sampler in its animation's `samplers`.

## GltfFile

*class* in [`libs/formats/src/helix/formats/gltf/GltfFile.hx`](../src/helix/formats/gltf/GltfFile.hx), `import helix.formats.gltf.GltfFile;`

Represents a glTF 2.0 model read from a .gltf or GLB file: its nodes, its scene, its meshes, materials and images, as plain data.

`read` accepts the file's bytes and its path. A buffer contained in the file (a GLB's BIN chunk, a base64 `data:` URI) is read then; one in a file of its own is listed in `missingBuffers`, its path resolved against the model's, for the caller to fetch and pass to `setBuffer`. `nodes`, `sceneNodeIndices` and `materials` are read with the file; `meshes` and `images` read the buffers when requested, and throw while a buffer they require is missing.

Accessors of every component type are read, normalized integers scaled to 0..1 or -1..1; one without a buffer view is zeros, and a sparse accessor throws. Positions and normals are in each mesh's own units: the nodes' transforms aren't applied. Skins and animations are read as the file has them, as `meshes` are; morph targets, cameras, texture samplers and the extensions but `KHR_materials_unlit` (`GltfMaterial.unlit`) are not read yet.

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

## GltfImage

*class* in [`libs/formats/src/helix/formats/gltf/GltfImage.hx`](../src/helix/formats/gltf/GltfImage.hx), `import helix.formats.gltf.GltfImage;`

Represents one image of a glTF model: its encoded file's bytes when the model contains them, or the path of its own file.

An image contained in the model (a buffer view, a base64 `data:` URI) has `encoded` but not `path`; one in a file of its own has `path`, URI-decoded and resolved against the model's directory, but not `encoded`. The image isn't decoded: `encoded` is the PNG or JPEG file.

```haxe
final encoded:Null<haxe.io.Bytes>
final path:Null<String>
final mimeType:Null<String>
```

- `encoded`: Gets the image's encoded file, or null when it is in a file of its own (`path`).
- `path`: Gets the path of the image's own file, resolved against the model's directory, or null when the model contains it (`encoded`).
- `mimeType`: Gets the image's media type as the file writes it (`image/png`, `image/jpeg`), or null when the file doesn't have one.

## GltfMaterial

*class* in [`libs/formats/src/helix/formats/gltf/GltfMaterial.hx`](../src/helix/formats/gltf/GltfMaterial.hx), `import helix.formats.gltf.GltfMaterial;`

Represents one material of a glTF model: its metallic-roughness factors and the images its textures sample.

Each texture is stored as the index of its image in `GltfFile.images`, the image its glTF texture's `source` names; a sampler, a texture coordinate set other than the first and a texture's transform are not read. Factors the file omits use glTF's defaults.

```haxe
final name:String
final hasPbrMetallicRoughness:Bool
final baseColorFactor:Array<Float>
final baseColorImageIndex:Int
final metallic:Float
final roughness:Float
final metallicRoughnessImageIndex:Int
final normalImageIndex:Int
final occlusionImageIndex:Int
final emissiveFactor:Array<Float>
final emissiveImageIndex:Int
final unlit:Bool
final alphaMode:String
final alphaCutoff:Float
```

- `name`: Gets the material's name: empty when the file doesn't have one.
- `hasPbrMetallicRoughness`: Gets whether the material has a `pbrMetallicRoughness` block, which contains its base color, metalness and roughness: when it hasn't, those are glTF's defaults.
- `baseColorFactor`: Gets the base color factor: red, green, blue and alpha, each 0 to 1, multiplying the base color image. Defaults to 1, 1, 1, 1.
- `baseColorImageIndex`: Gets the index of the base color image in `GltfFile.images`, or -1 when there isn't one.
- `metallic`: Gets the metalness factor, 0 to 1. Defaults to 1.
- `roughness`: Gets the roughness factor, 0 to 1. Defaults to 1.
- `metallicRoughnessImageIndex`: Gets the index of the metallic-roughness image in `GltfFile.images`, or -1 when there isn't one: roughness in its green channel, metalness in its blue.
- `normalImageIndex`: Gets the index of the normal map's image in `GltfFile.images`, or -1 when there isn't one.
- `occlusionImageIndex`: Gets the index of the occlusion image in `GltfFile.images`, or -1 when there isn't one: how much light reaches each point, in its red channel.
- `emissiveFactor`: Gets the emissive factor: red, green and blue, each 0 to 1, multiplying the emissive image. Defaults to 0, 0, 0.
- `emissiveImageIndex`: Gets the index of the emissive image in `GltfFile.images`, or -1 when there isn't one.
- `unlit`: Gets whether the material is unlit, the `KHR_materials_unlit` extension: its base color is what it displays, and the rest is unused.
- `alphaMode`: Gets how the base color's alpha is read, glTF's `alphaMode`: `OPAQUE` (alpha ignored), `MASK` (cut out below `alphaCutoff`) or `BLEND` (blended). Defaults to `OPAQUE`.
- `alphaCutoff`: Gets the alpha below which a `MASK` material is cut out, 0 to 1. Defaults to 0.5; read only when `alphaMode` is `MASK`.

## GltfMesh

*class* in [`libs/formats/src/helix/formats/gltf/GltfMesh.hx`](../src/helix/formats/gltf/GltfMesh.hx), `import helix.formats.gltf.GltfMesh;`

Represents one mesh of a glTF model: its name and its primitives, each drawn with a material of its own.

A mesh is read from the file's `meshes`, as `GltfFile.meshes` lists them; nodes name it by its index there.

```haxe
final name:String
final primitives:Array<GltfPrimitive>
```

- `name`: Gets the mesh's name: empty when the file doesn't have one.
- `primitives`: Gets the mesh's primitives, in the file's order.

## GltfNode

*class* in [`libs/formats/src/helix/formats/gltf/GltfNode.hx`](../src/helix/formats/gltf/GltfNode.hx), `import helix.formats.gltf.GltfNode;`

Represents one node of a glTF model: its name, its mesh, its children and its transform relative to its parent.

A node is read from the file's `nodes`, as `GltfFile.nodes` lists them; its children and its mesh are indices into `GltfFile.nodes` and `GltfFile.meshes`. A node's world transform is its own composed with its ancestors', from a root in `GltfFile.sceneNodeIndices` down.

```haxe
final name:String
final meshIndex:Int
final childIndices:Array<Int>
final transform:Matrix4
final local:Transform3D
final skinIndex:Int
```

- `name`: Gets the node's name: empty when the file doesn't have one.
- `meshIndex`: Gets the index of the node's mesh in `GltfFile.meshes`, or -1 when it doesn't have one.
- `childIndices`: Gets the indices of the node's children in `GltfFile.nodes`: empty when it doesn't have any.
- `transform`: Gets the node's transform relative to its parent: its `matrix`, or its scale, then rotation, then translation, applied in that order. Identity when the file doesn't have one.
- `local`: Gets the node's translation, rotation and scale relative to its parent: as the file writes them, or its matrix decomposed; an animation's channels replace these.
- `skinIndex`: Gets the index of the node's skin in `GltfFile.skins`, or -1 when it doesn't have one.

## GltfPrimitive

*class* in [`libs/formats/src/helix/formats/gltf/GltfPrimitive.hx`](../src/helix/formats/gltf/GltfPrimitive.hx), `import helix.formats.gltf.GltfPrimitive;`

Represents one primitive of a glTF mesh: its vertices, read from their accessors, its indices and its material.

Each attribute is every component of every vertex in order, as floats: a normalized integer is scaled to 0..1 when unsigned and -1..1 when signed, any other value is as the file has it. Positions, normals and tangents are in the mesh's own units: the nodes' transforms aren't applied. Only the first set of texture coordinates (`TEXCOORD_0`), of colors (`COLOR_0`) and of joints and weights (`JOINTS_0`, `WEIGHTS_0`) is read.

```haxe
final mode:Int
final positions:Array<Float>
final normals:Null<Array<Float>>
final tangents:Null<Array<Float>>
final jointIndices:Null<Array<Int>>
final weights:Null<Array<Float>>
final texCoords:Null<Array<Float>>
final colors:Null<Array<Float>>
final indices:Null<Array<Int>>
final materialIndex:Int
```

- `mode`: Gets what the primitive draws, glTF's `mode`: 0 points, 1 lines, 2 a line loop, 3 a line strip, 4 triangles, 5 a triangle strip, 6 a triangle fan. Defaults to 4.
- `positions`: Gets the vertices' positions, `POSITION`: x, y and z for each vertex. Empty when the primitive doesn't have any.
- `normals`: Gets the vertices' normals, `NORMAL`: x, y and z for each vertex, or null when the primitive doesn't have any.
- `tangents`: Gets the vertices' tangents, `TANGENT`: x, y, z and w for each vertex, w 1 or -1 for the bitangent's side, or null when the primitive doesn't have any.
- `jointIndices`: Gets the vertices' joints, `JOINTS_0`: four indices into its node's skin's `jointIndices` for each vertex, or null when it doesn't have any.
- `weights`: Gets the vertices' weights, `WEIGHTS_0`: four for each vertex, one for each of its joints, or null when it doesn't have any.
- `texCoords`: Gets the vertices' texture coordinates, `TEXCOORD_0`: u and v for each vertex, v down from the image's top, or null when the primitive doesn't have any.
- `colors`: Gets the vertices' colors, `COLOR_0`: red, green, blue and alpha for each vertex, each 0 to 1 (alpha 1 when the file has three components), or null when the primitive doesn't have any.
- `indices`: Gets the vertices' indices, or null when the primitive doesn't have any and its vertices are drawn in order.
- `materialIndex`: Gets the index of the primitive's material in `GltfFile.materials`, or -1 when it doesn't have one (glTF's default material).

## GltfSampler

*class* in [`libs/formats/src/helix/formats/gltf/GltfSampler.hx`](../src/helix/formats/gltf/GltfSampler.hx), `import helix.formats.gltf.GltfSampler;`

Represents a glTF animation sampler: keys at times, and how to go between them.

```haxe
final input:Array<Float>
final output:Array<Float>
final interpolation:String
```

- `input`: Gets the keys' times, in seconds, rising.
- `output`: Gets the keys' values, as floats, one value's components after another (for "CUBICSPLINE", each key's in-tangent, value and out-tangent); normalized integers scaled as `GltfPrimitive`'s are.
- `interpolation`: Gets how to go between keys: "LINEAR", "STEP" or "CUBICSPLINE".

## GltfSkin

*class* in [`libs/formats/src/helix/formats/gltf/GltfSkin.hx`](../src/helix/formats/gltf/GltfSkin.hx), `import helix.formats.gltf.GltfSkin;`

Represents a glTF skin: the nodes a skinned mesh's vertices follow, and how the mesh was bound to them.

```haxe
final name:String
final jointIndices:Array<Int>
final inverseBindMatrices:Array<Matrix4>
final skeletonIndex:Int
```

- `name`: Gets its name: empty when the file doesn't have one.
- `jointIndices`: Gets the indices of its joints in `GltfFile.nodes`; a vertex's `GltfPrimitive.jointIndices` index this.
- `inverseBindMatrices`: Gets each joint's inverse bind matrix, moving a vertex from the mesh's space to the joint's at rest; identities when the file doesn't have any.
- `skeletonIndex`: Gets the node at the skeleton's root, an index into `GltfFile.nodes`, or -1 when the file doesn't name one.
