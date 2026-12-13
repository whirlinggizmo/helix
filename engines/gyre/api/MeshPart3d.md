# MeshPart3d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/MeshPart3d.hx`](../src/helix/gyre/MeshPart3d.hx), `import helix.gyre.MeshPart3d;`
Types of other libraries it names: [`import helix.geometry.Mesh3d;`](../../../libs/geometry/api/Mesh3d.md).


Represents one part of a `Model3d`: a mesh drawn with a material.

```haxe
var meshHandle(default, set):ResourceHandle<Mesh3d>
var materialHandle(default, set):ResourceHandle<Material3d>
var name(default, null):String
var visible:Bool
```

- `meshHandle`: Gets or sets the mesh drawn, a shared resource. Assigning another mesh changes this model alone. The part retains it.
- `materialHandle`: Gets or sets the material the mesh is drawn with. A file's material is shared with the other models created with the same file's data, until another material is assigned to this part (`Resources.cloneMaterial3d` for a copy). When the file changes in development, the part is assigned its mesh's material in the changed file, unless another material was assigned to it. The part retains it.
- `name`: Gets the part's name in its file: its glTF node's, or its mesh's when its node doesn't have one (an OBJ file's object's, or its group's), as written, its ending included (`"SpawnZone-hidden"`). Empty for a part of `Model3d.fromMesh`.
- `visible`: Gets or sets a value indicating whether the part is drawn. True by default, false for a part a glTF file marks `-hidden` or `-colonly` (`Model3d`).
