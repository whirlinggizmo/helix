# GltfMesh

[Back to the library](README.md)

*class* in [`libs/formats/src/helix/formats/gltf/GltfMesh.hx`](../src/helix/formats/gltf/GltfMesh.hx), `import helix.formats.gltf.GltfMesh;`

Represents one mesh of a glTF model: its name and its primitives, each drawn with a material of its own.

A mesh is read from the file's `meshes`, as `GltfFile.meshes` lists them; nodes name it by its index there.

```haxe
final name:String
final primitives:Array<GltfPrimitive>
final extras:GltfExtras
```

- `name`: Gets the mesh's name: empty when the file doesn't have one.
- `primitives`: Gets the mesh's primitives, in the file's order.
- `extras`: Gets the mesh's custom properties, its `extras`: a Blender mesh's custom properties. Empty when it doesn't have any.
