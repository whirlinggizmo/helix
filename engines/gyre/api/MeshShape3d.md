# MeshShape3d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/MeshShape3d.hx`](../src/helix/gyre/MeshShape3d.hx), `import helix.gyre.MeshShape3d;`, extends `ColliderShape3d`
Types of other libraries it names: [`import helix.geometry.MeshData;`](../../../libs/geometry/api/MeshData.md).


Represents the triangles of a mesh, the shape of a `Collider3d`: a level, a ramp, a building. They are in the collider node's own space, as a `Model3d` of the same mesh is drawn, so the node's move, turn and scale apply. A `Body3d` doesn't accept it.

```haxe
var level = world.root.add(new Collider3d(new MeshShape3d(levelMeshHandle)));
```

Both sides of each triangle stop bodies. Bodies slide along the triangles, walk up slopes to `Body3d.maxSlope`, climb steps to `Body3d.stepHeight`, and move with a moving or turning mesh collider, as with any solid. `SceneLayer3d.castRay` and `SceneLayer3d.findColliders` meet the triangles, and report the collider.

The triangles are read once for each mesh, into a tree shared by every collider of the shape, and read again when the handle's mesh is replaced (a changed asset loaded again) or another handle is set. Moving the collider doesn't read them again. The shape doesn't retain the mesh: a model drawing it, or the scene that created it, does. While the mesh isn't ready, or once it is released, the colliders of the shape aren't tested. `Model3d.createMeshColliders` creates them for a model's parts.

```haxe
function new(meshHandle:ResourceHandle<MeshData>)
var meshHandle(default, set):ResourceHandle<MeshData>
```

- `new`: Creates a mesh's shape.
  - `meshHandle`: The mesh.
- `meshHandle`: Gets or sets the mesh. The colliders using the shape follow a change, once the mesh is ready.
