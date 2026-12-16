# Mesh3d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/Mesh3d.hx`](../src/helix/gyre/Mesh3d.hx), `import helix.gyre.Mesh3d;`
Types of other libraries it names: [`import helix.formats.gltf.GltfExtras;`](../../../libs/formats/api/GltfExtras.md), [`import helix.geometry.MeshData;`](../../../libs/geometry/api/MeshData.md).


Represents one mesh of a `Model3d`: a mesh's data drawn with a material, placed where its file places it. A model creates its meshes from its data (`Model3d.meshes`).

```haxe
var meshHandle(default, set):ResourceHandle<MeshData>
var materialHandle(default, set):ResourceHandle<Material3d>
var name(default, null):String
var extras(default, null):GltfExtras
var isNavMesh(default, null):Bool
var visible:Bool
var hasCollider(default, null):Bool
function createCollider():Null<Collider3d>
```

- `meshHandle`: Gets or sets the mesh's data drawn, a shared resource. Assigning other data changes this model alone. The mesh retains it.
- `materialHandle`: Gets or sets the material the mesh is drawn with. A file's material is shared with the other models created with the same file's data, until another material is assigned to this mesh (`Resources.cloneMaterial3d` for a copy). When the file changes in development, the mesh is assigned its material in the changed file, unless another material was assigned to it. The mesh retains it.
- `name`: Gets the mesh's name in its file: its glTF node's, or its mesh's when its node doesn't have one (an OBJ file's object's, or its group's), as written, its ending included (`"SpawnZone-hidden"`). Empty for a mesh of `Model3d.fromMesh`.
- `extras`: Gets the mesh's custom properties in its glTF file: its node's (a Blender object's custom properties), or its mesh's when its node doesn't have any. Empty for a mesh of an OBJ file or of `Model3d.fromMesh`.
- `isNavMesh`: Gets a value indicating whether the mesh is a nav mesh, the walkable area of a level: a mesh its file marks `-navmesh` or `navmesh: true` (`Model3d`). A nav mesh isn't drawn and doesn't have a mesh collider.
- `visible`: Gets or sets a value indicating whether the mesh is drawn. True by default, false for a mesh its file marks `-hidden`, `-colonly`, `visible: false` or as a nav mesh (`Model3d`).
- `hasCollider`: Gets a value indicating whether `Model3d.createMeshColliders` creates a collider for this mesh. When any of the model's meshes is marked `-col`, `-colonly` or `collider: true` (`Model3d`), only those have colliders. Otherwise every mesh has one, except a nav mesh.
- `createCollider`: Creates a collider of the triangles of the mesh's data (`MeshShape3d`), placed where the mesh is drawn at rest, as a child of its model, so it moves with it: a level, a building. It is a `Collider3d` as any other, of group 1 and solid, named for the mesh. Models created with the same data share the shape, so each mesh's triangles are read once.
  - returns: The collider, or null when the mesh's model is disposed.
