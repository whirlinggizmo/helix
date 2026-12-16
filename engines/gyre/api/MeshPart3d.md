# MeshPart3d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/MeshPart3d.hx`](../src/helix/gyre/MeshPart3d.hx), `import helix.gyre.MeshPart3d;`
Types of other libraries it names: [`import helix.formats.gltf.GltfExtras;`](../../../libs/formats/api/GltfExtras.md), [`import helix.geometry.MeshData;`](../../../libs/geometry/api/MeshData.md).


Represents one part of a `Model3d`: a mesh drawn with a material.

```haxe
var meshHandle(default, set):ResourceHandle<MeshData>
var materialHandle(default, set):ResourceHandle<Material3d>
var name(default, null):String
var extras(default, null):GltfExtras
var isNavMesh(default, null):Bool
var visible:Bool
```

- `meshHandle`: Gets or sets the mesh drawn, a shared resource. Assigning another mesh changes this model alone. The part retains it.
- `materialHandle`: Gets or sets the material the mesh is drawn with. A file's material is shared with the other models created with the same file's data, until another material is assigned to this part (`Resources.cloneMaterial3d` for a copy). When the file changes in development, the part is assigned its mesh's material in the changed file, unless another material was assigned to it. The part retains it.
- `name`: Gets the part's name in its file: its glTF node's, or its mesh's when its node doesn't have one (an OBJ file's object's, or its group's), as written, its ending included (`"SpawnZone-hidden"`). Empty for a part of `Model3d.fromMesh`.
- `extras`: Gets the part's custom properties in its glTF file: its node's (a Blender object's custom properties), or its mesh's when its node doesn't have any. Empty for a part of an OBJ file or of `Model3d.fromMesh`.
- `isNavMesh`: Gets a value indicating whether the part is a nav mesh, the walkable area of a level: a part its file marks `-navmesh` or `navmesh: true` (`Model3d`). A nav mesh isn't drawn and doesn't have a mesh collider.
- `visible`: Gets or sets a value indicating whether the part is drawn. True by default, false for a part its file marks `-hidden`, `-colonly`, `visible: false` or as a nav mesh (`Model3d`).
