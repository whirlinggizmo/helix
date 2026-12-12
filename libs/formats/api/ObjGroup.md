# ObjGroup

[Back to the library](README.md)

*class* in [`libs/formats/src/helix/formats/obj/ObjGroup.hx`](../src/helix/formats/obj/ObjGroup.hx), `import helix.formats.obj.ObjGroup;`

Represents a run of an OBJ model's faces that are in one object and one group: the faces after an `o` or `g` line, up to the next such line.

```haxe
final objectName:String
final groupName:String
final firstFaceIndex:Int
final faceCount:Int
```

- `objectName`: Gets the object the faces are in: the name the last `o` line names, the whole rest of its line, or "" before the first.
- `groupName`: Gets the group the faces are in: the name the last `g` line in this object names, the whole rest of its line (a line naming several groups retains them as written), or "" when the object doesn't have one yet: an `o` line starts its object without a group.
- `firstFaceIndex`: Gets the index of its first face in the face arrays (`ObjFile.faceVertexCounts` and the others).
- `faceCount`: Gets how many faces it has; at least 1.
