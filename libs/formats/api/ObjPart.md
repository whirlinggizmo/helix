# ObjPart

[Back to the library](README.md)

*class* in [`libs/formats/src/helix/formats/obj/ObjPart.hx`](../src/helix/formats/obj/ObjPart.hx), `import helix.formats.obj.ObjPart;`

Represents a part of an OBJ model, as `ObjFile.computeParts` gathers them: the faces of one object, group and material, split into triangles.

```haxe
final objectName:String
final groupName:String
final materialIndex:Int
final materialName:String
final cornerIndices:haxe.ds.ReadOnlyArray<Int>
final triangleCount:Int
```

- `objectName`: Gets the object's name, as `ObjGroup.objectName`; "" when parts aren't by group.
- `groupName`: Gets the group's name, as `ObjGroup.groupName`; "" when parts aren't by group.
- `materialIndex`: Gets the material, by its index in `ObjFile.materialNames` (and in what `ObjFile.computeMaterials` returns), or -1 for faces before any `usemtl`.
- `materialName`: Gets the material's name, as the file's `usemtl` names it, or "" for faces before any `usemtl`.
- `cornerIndices`: Gets the triangles, three corners each, by their index in the corner arrays (`ObjFile.cornerPositionIndices` and the others).
- `triangleCount`: Gets how many triangles it has: a third of `cornerIndices`' length.
