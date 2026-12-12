# MtlFile

[Back to the library](README.md)

*class* in [`libs/formats/src/helix/formats/obj/MtlFile.hx`](../src/helix/formats/obj/MtlFile.hx), `import helix.formats.obj.MtlFile;`

Represents a Wavefront material library read from an .mtl file, or several combined: the materials an OBJ model's `usemtl` lines name.

Its text is decoded as UTF-8 when the bytes are UTF-8, and otherwise as Latin-1, each byte the character of its value (U+0000 to U+00FF), as older tools write files in their system's 8-bit encoding; a NUL byte is refused, as text doesn't contain one. A name or path is stored as its characters: a path reaches the file system as a String, which each target spells as its file names are (UTF-8 on Linux and macOS and in URLs, UTF-16 on Windows), so a Latin-1 file's `é` names the file whose name is `é`.

```haxe
var library = MtlFile.read(bytes, "models/house.mtl");
var wall = library.findMaterial("wall");
var color = (wall != null ? wall : MtlMaterial.DEFAULT).computeDiffuse();
```

```haxe
static function combine(libraries:Array<MtlFile>):MtlFile
static function read(bytes:haxe.io.Bytes, path:String):MtlFile
final materials:haxe.ds.ReadOnlyArray<MtlMaterial>
function findMaterial(name:String):Null<MtlMaterial>
```

- `combine`: Returns several libraries as one, as an OBJ model that names them all uses them: their materials in turn, a name already defined by an earlier library omitted.
  - `libraries`: The libraries, in the order the model names them; an empty array returns a library without materials.
  - returns: The library.
- `read`: Reads a material library.
  - `bytes`: The file's bytes: UTF-8 text, or Latin-1.
  - `path`: The file's path, whose directory texture paths are resolved against.
  - returns: The library.
  - throws `String`: Its bytes contain a NUL byte, or a line can't be read, naming its number: read each library apart to skip one that's broken. Only a String is thrown.
- `materials`: Gets the materials, in the file's order: a new one at each `newmtl` line.
- `findMaterial`: Returns the material of a name.
  - `name`: The name, as `newmtl` names it; case counts.
  - returns: The material, the first when several share the name, or null when there isn't one of that name.
