# ObjFile

[Back to the library](README.md)

*class* in [`libs/formats/src/helix/formats/obj/ObjFile.hx`](../src/helix/formats/obj/ObjFile.hx), `import helix.formats.obj.ObjFile;`

Represents a Wavefront OBJ model read from an .obj file: its vertex data, its faces and their groups, as the file writes them.

The file's positions, texture coordinates and normals are numbered from 0 in the order of their lines (`v`, `vt`, `vn`); the file's own numbers are converted to these: a positive one names that line of its kind in the whole file, before the face or after it, and a negative one counts back from the lines before the face. A number naming a line the file doesn't have is stored as one past the last (`positionCount` for a position), and `missingIndexCount` counts them, for the caller to refuse the file or proceed with it. A face is a polygon of corners, stored as the file writes it, and each corner names a position by its number, and may name a texture coordinate and a normal. `computeTriangles` splits the faces into triangles.

A face's material is named by the `usemtl` line before it, which applies across `o` and `g` lines until the next `usemtl`. The materials themselves are in the .mtl files `materialLibraryPaths` names, read by `MtlFile`; `computeMaterials` locates each name's. `computeParts` gathers the faces into parts, one for each object, group and material, split into triangles. Points, lines, curves and surfaces are not read; a face of 1 or 2 corners (a point or a line written as a face) is stored as the file writes it, and doesn't produce any triangles.

Values are as the file writes them: texture coordinates are not flipped (v is 0 at the image's bottom, as OBJ has it), normals are not normalized, and a face's corners proceed counter-clockwise viewed from its front, as OBJ has them. Paths are resolved against the file's directory and normalized: `/` between parts, `.` and `..` removed; an absolute path remains unchanged, and a `..` above the root is retained at its start. The arrays are the file's own, read-only.

Its text is decoded as UTF-8 when the bytes are UTF-8, and otherwise as Latin-1, each byte the character of its value (U+0000 to U+00FF), as older tools write files in their system's 8-bit encoding; a NUL byte is refused, as text doesn't contain one. A name or path is stored as its characters: a path reaches the file system as a String, which each target spells as its file names are (UTF-8 on Linux and macOS and in URLs, UTF-16 on Windows), so a Latin-1 file's `é` names the file whose name is `é`.

```haxe
var obj = ObjFile.read(bytes, "models/house.obj");
var libraries = [];
for (path in obj.materialLibraryPaths) {
	var found = files.get(path); // a library that can't be located is the caller's to skip, as here, or refuse
	if (found != null)
		libraries.push(MtlFile.read(found, path));
}
var materials = obj.computeMaterials(MtlFile.combine(libraries));
for (part in obj.computeParts(true)) {
	var material = part.materialIndex >= 0 ? materials[part.materialIndex] : MtlMaterial.DEFAULT;
	trace('${part.materialName}: ${material.defined ? "found" : "not found"}, ${part.triangleCount} triangles');
	var first = part.cornerIndices[0]; // the first triangle's first corner
	var x = obj.positions[3 * obj.cornerPositionIndices[first]];
}
```

```haxe
static function read(bytes:haxe.io.Bytes, path:String):ObjFile
final positionCount:Int
final positions:haxe.ds.ReadOnlyArray<Float>
final colors:Null<haxe.ds.ReadOnlyArray<Float>>
final texCoordCount:Int
final texCoords:haxe.ds.ReadOnlyArray<Float>
final normalCount:Int
final normals:haxe.ds.ReadOnlyArray<Float>
final faceCount:Int
final faceVertexCounts:haxe.ds.ReadOnlyArray<Int>
final faceFirstCornerIndices:haxe.ds.ReadOnlyArray<Int>
final faceMaterialIndices:haxe.ds.ReadOnlyArray<Int>
final cornerCount:Int
final cornerPositionIndices:haxe.ds.ReadOnlyArray<Int>
final cornerTexCoordIndices:haxe.ds.ReadOnlyArray<Int>
final cornerNormalIndices:haxe.ds.ReadOnlyArray<Int>
final missingIndexCount:Int
final materialNames:haxe.ds.ReadOnlyArray<String>
final materialLibraryPaths:haxe.ds.ReadOnlyArray<String>
final groups:Array<ObjGroup>
function computeTriangles(firstFaceIndex:Int, faceCount:Int):Array<Int>
function computeMaterials(library:MtlFile):Array<MtlMaterial>
function computeParts(byGroup:Bool):Array<ObjPart>
```

- `read`: Reads an OBJ model.
  - `bytes`: The file's bytes: UTF-8 text, or Latin-1.
  - `path`: The file's path, whose directory `mtllib` paths are resolved against.
  - returns: The model.
  - throws `String`: The file is refused, never read in part: its bytes contain a NUL byte, or a line can't be read (naming its number), a corner numbered 0 among them. A corner naming a position, texture coordinate or normal the file doesn't have is read (`missingIndexCount`). Only a String is thrown.
- `positionCount`: Gets how many positions the file has: one for each `v` line.
- `positions`: Gets the positions, three values for each (as every array here, the file's own: read it, don't change it): position i's x, y and z at `positions[3 * i]`, `[3 * i + 1]` and `[3 * i + 2]`. A fourth value a `v` line may have, w, is discarded.
- `colors`: Gets the positions' colors, three values for each, red, green and blue from 0 to 1: position i's at `colors[3 * i]` on, so a corner's color is its position's. Null unless every `v` line has six values (a common extension): a file where only some do doesn't have any.
- `texCoordCount`: Gets how many texture coordinates the file has: one for each `vt` line.
- `texCoords`: Gets the texture coordinates, two values for each: coordinate i's u and v at `texCoords[2 * i]` and `[2 * i + 1]`. A third value, w, is discarded.
- `normalCount`: Gets how many normals the file has: one for each `vn` line.
- `normals`: Gets the normals, three values for each: normal i's x, y and z at `normals[3 * i]` on, as written, not normalized.
- `faceCount`: Gets how many faces the file has: one for each `f` line.
- `faceVertexCounts`: Gets how many corners each face has, in the file's order: 3 for a triangle, more for a polygon, 1 or 2 for a point or a line written as a face.
- `faceFirstCornerIndices`: Gets where each face's corners start in the corner arrays: face f's corners are from `faceFirstCornerIndices[f]` up to, but not including, that plus `faceVertexCounts[f]`.
- `faceMaterialIndices`: Gets each face's material, by its index in `materialNames`, or -1 for a face before any `usemtl`.
- `cornerCount`: Gets how many corners the faces have in all: the length of each corner array.
- `cornerPositionIndices`: Gets each corner's position, by its number (0 to `positionCount` - 1), the corners of each face in turn; `positionCount` when the corner names one the file doesn't have.
- `cornerTexCoordIndices`: Gets each corner's texture coordinate, by its number (0 to `texCoordCount` - 1); -1 when the corner doesn't name one, and `texCoordCount` when it names one the file doesn't have.
- `cornerNormalIndices`: Gets each corner's normal, by its number (0 to `normalCount` - 1); -1 when the corner doesn't name one, and `normalCount` when it names one the file doesn't have.
- `missingIndexCount`: Gets how many of the corners' numbers name a position, texture coordinate or normal the file doesn't have: a positive number past the last line of its kind, or a negative one reaching back before the first. Each is stored as one past the last; 0 for a file whose corners all name what it has.
- `materialNames`: Gets the material names the `usemtl` lines name, each once, in the order the file first uses them, matched as written (case counts).
- `materialLibraryPaths`: Gets the paths of the .mtl files the `mtllib` lines name, in the file's order, ready to load: a line naming several files adds a path for each, split at spaces, so a file name can't contain one.
- `groups`: Gets the file's groups of faces, in the file's order: the faces before the first `o` or `g` line, and those after each such line up to the next. Each line starts a group of its own, whatever it names, so a name used twice with faces after each (`g a`, faces, `g a`, faces) is two groups, and so is a name recurring later (`g a`, `g b`, `g a` are three); `computeParts` joins them. A line without faces after it, before the next such line or the end, doesn't start a group: a group has at least 1 face. A `usemtl` line doesn't start a group: a group's faces may have several materials.
- `computeTriangles`: Returns some faces split into triangles, each polygon a fan from its first corner (corners 0, i and i + 1), as most readers split them: a face of n corners produces n - 2 triangles, in the faces' order, and one of 1 or 2 corners doesn't produce any.
  - `firstFaceIndex`: The first face.
  - `faceCount`: How many faces, from it.
  - returns: Three corners for each triangle, by their index in the corner arrays.
- `computeMaterials`: Returns the material of each name in `materialNames`, from a library: the library's of that name, or, for a name it doesn't define, a material of that name with every value its default (as `MtlMaterial.DEFAULT`'s). Whether a name was located is `library.findMaterial(name) != null`.
  - `library`: The library: those `materialLibraryPaths` names, read and combined (`MtlFile.combine`).
  - returns: A material for each of `materialNames`, in its order, so `faceMaterialIndices` and `ObjPart.materialIndex` index it too; never null.
- `computeParts`: Returns the faces gathered into parts, each split into triangles as `computeTriangles` splits them: one part for each object, group and material, the faces of a name that recurs later in the file joined to its part. Parts are ordered as their first faces are. A face that doesn't produce any triangles (1 or 2 corners) is omitted, and so a part has at least one triangle.
  - `byGroup`: True for a part for each object, group and material; false for one for each material alone, the objects and groups ignored (their names "" in the parts).
  - returns: The parts; an empty array for a file without faces.

  Faces before any `usemtl` form a part of their own, its `materialIndex` -1 and its `materialName` "".
