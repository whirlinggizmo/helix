# MeshData

[Back to the library](README.md)

*class* in [`libs/geometry/src/helix/geometry/MeshData.hx`](../src/helix/geometry/MeshData.hx), `import helix.geometry.MeshData;`
Types of other libraries it names: [`import helix.math.Matrix4;`](../../math/api/Matrix4.md).


Represents a mesh's data in memory: a surface composed of triangles, as arrays a GPU or a file uses: positions, and for each vertex its normal, texture coordinates, tangent and color when it has them; and the indices of each triangle's corners, unless the vertices are the triangles in order. A triangle's front is the side its corners are counterclockwise from.

The `fromX` functions create the usual shapes, centered on the origin, +y up, a shape about an axis turning about y, and two triangles across each cell of their slices and stacks. Each has normals of length 1 from the shape itself, texture coordinates (u along the slices from 0 to 1, v from the top, 0, to the bottom, 1, as images are stored), and indices, without tangents or colors; the vertices on a seam are doubled, so each side has its own texture coordinates. They use `Trig`, so a shape is the same on every target. Each accepts an optional out, last, whose arrays it reuses.

A model read from a file (helix-services' `ModelData`) stores its meshes as these, each with its material's index beside it.

```haxe
function new()
static function fromBox(width:Float, height:Float, depth:Float, ?out:MeshData):MeshData
static function fromPlane(width:Float, depth:Float, columnCount:Int, rowCount:Int, ?out:MeshData):MeshData
static function fromDisk(radius:Float, sliceCount:Int, ?out:MeshData):MeshData
static function fromSphere(radius:Float, sliceCount:Int, stackCount:Int, ?out:MeshData):MeshData
static function fromHemisphere(radius:Float, sliceCount:Int, stackCount:Int, ?out:MeshData):MeshData
static function fromCylinder(bottomRadius:Float, topRadius:Float, height:Float, sliceCount:Int, stackCount:Int, capped:Bool, ?out:MeshData):MeshData
static function fromCapsule(radius:Float, height:Float, sliceCount:Int, stackCount:Int, ?out:MeshData):MeshData
static function fromTorus(radius:Float, tubeRadius:Float, sliceCount:Int, sideCount:Int, ?out:MeshData):MeshData
static function fromTorusKnot(radius:Float, tubeRadius:Float, sliceCount:Int, sideCount:Int, p:Int, q:Int, ?out:MeshData):MeshData
static function merge(meshes:Array<MeshData>, ?out:MeshData):MeshData
var positions:Array<Float>
var normals:Null<Array<Float>>
var texCoords:Null<Array<Float>>
var tangents:Null<Array<Float>>
var colors:Null<Array<Float>>
var indices:Null<Array<Int>>
var jointIndices:Null<Array<Int>>
var weights:Null<Array<Float>>
var vertexCount(get, never):Int
var triangleCount(get, never):Int
function tint(color:Int, ?out:MeshData):MeshData
function remapJointIndices(newJointIndices:Array<Int>, ?out:MeshData):MeshData
function copyFrom(other:MeshData):MeshData
function transform(matrix:Matrix4, ?out:MeshData):MeshData
function toUnindexed(?out:MeshData):MeshData
function computeNormals(?weldDistance:Float, ?out:Array<Float>):Array<Float>
function computeTangents(?out:Array<Float>):Null<Array<Float>>
function computeSkinned(skinning:Array<Matrix4>, ?out:MeshData):MeshData
function computeBounds(?out:Aabb3d):Aabb3d
```

- `new`: Creates an empty mesh, without positions or anything else.
- `fromBox`: Returns a box.
  - `width`: Its size along x.
  - `height`: Along y.
  - `depth`: Along z.
  - `out`: Optional. Set to the box.
  - returns: The box: four vertices a face, each face's texture its whole.
- `fromPlane`: Returns a flat rectangle on the XZ plane, facing +y.
  - `width`: Its size along x.
  - `depth`: Along z.
  - `columnCount`: Cells along x, at least 1.
  - `rowCount`: Cells along z, at least 1.
  - `out`: Optional. Set to the plane.
  - returns: The plane; its texture's top at -z.
- `fromDisk`: Returns a flat disk on the XZ plane, facing +y; with few slices, a regular polygon.
  - `radius`: Its radius.
  - `sliceCount`: Its sides, at least 3.
  - `out`: Optional. Set to the disk.
  - returns: The disk: a vertex at its center and one at each corner, the texture a circle touching its edges.
- `fromSphere`: Returns a sphere, its poles on y.
  - `radius`: Its radius.
  - `sliceCount`: Around, at least 3.
  - `stackCount`: Pole to pole, at least 2.
  - `out`: Optional. Set to the sphere.
  - returns: The sphere.
- `fromHemisphere`: Returns the top half of a sphere, open at its base, its pole at +y and its base on the XZ plane.
  - `radius`: Its radius.
  - `sliceCount`: Around, at least 3.
  - `stackCount`: Pole to base, at least 1.
  - `out`: Optional. Set to the hemisphere.
  - returns: The hemisphere.
- `fromCylinder`: Returns a cylinder along y, or a cone or a truncated one when the radii differ.
  - `bottomRadius`: Its base's radius, at -height / 2.
  - `topRadius`: Its top's, at height / 2; 0 produces a cone.
  - `height`: Its height.
  - `sliceCount`: Around, at least 3.
  - `stackCount`: Base to top, at least 1.
  - `capped`: Whether its ends are closed, each by a disk; an end of radius 0 doesn't have one.
  - `out`: Optional. Set to the cylinder.
  - returns: The cylinder.
- `fromCapsule`: Returns a capsule along y: a cylinder with half a sphere on each end.
  - `radius`: Its radius.
  - `height`: Its height between the two half spheres' centers; its whole height is this and two radii.
  - `sliceCount`: Around, at least 3.
  - `stackCount`: In each half sphere, at least 1.
  - `out`: Optional. Set to the capsule.
  - returns: The capsule.
- `fromTorus`: Returns a torus about y, lying on the XZ plane.
  - `radius`: From its center to the middle of its tube.
  - `tubeRadius`: The tube's radius.
  - `sliceCount`: Around the ring, at least 3.
  - `sideCount`: Around the tube, at least 3.
  - `out`: Optional. Set to the torus.
  - returns: The torus.
- `fromTorusKnot`: Returns a tube wound into a (p, q) torus knot about y: p times about the y axis while q times through the ring; p 2 and q 3 produce a trefoil.
  - `radius`: The ring's radius, from its center to the tube's middle at its widest.
  - `tubeRadius`: The tube's radius.
  - `sliceCount`: Along the knot, at least 3.
  - `sideCount`: Around the tube, at least 3.
  - `p`: Turns about the y axis, at least 1.
  - `q`: Turns through the ring, at least 1.
  - `out`: Optional. Set to the knot.
  - returns: The knot.
- `merge`: Returns the provided meshes merged into one, each mesh's vertices after the previous mesh's.
  - `meshes`: The meshes, in order.
  - `out`: Optional. Set to the merged mesh. May be one of the meshes.
  - returns: The merged mesh.

  A mesh lacking an attribute that another mesh has receives default values: normals (0, 1, 0), texture coordinates (0, 0), white colors, and joint indices 0 with weights 0. A vertex with weights 0 stays where it is when the merged mesh is posed.

  Tangents are retained when every mesh has them. The merged mesh has indices when any mesh has them. An empty list produces an empty mesh.
- `positions`: Gets or sets the positions, x, y and z each.
- `normals`: Gets or sets the normals, x, y and z a vertex, of length 1; null when there aren't any.
- `texCoords`: Gets or sets the texture coordinates, u and v a vertex; null when there aren't any.
- `tangents`: Gets or sets the tangents, x, y, z and w a vertex: the way u grows along the surface, square to the normal, w 1 or -1 for the way v grows (the bitangent is the normal crossed with the tangent, times w); null when there aren't any.
- `colors`: Gets or sets the colors, red, green, blue and alpha a vertex, 0 to 1; null when there aren't any.
- `indices`: Gets or sets the indices, three a triangle; null when the vertices are the triangles in order.
- `jointIndices`: Gets or sets the joints, four a vertex: indices of the bones its position follows in its skin (`Skin3d.boneIndices`); null when there aren't any.
- `weights`: Gets or sets the weights, four a vertex, one for each of its joints, adding up to 1; null when there aren't any.
- `vertexCount`: Gets the number of vertices.
- `triangleCount`: Gets the number of triangles.
- `tint`: Returns the mesh with each vertex's color multiplied by `color`. A mesh without colors receives `color` at every vertex.
  - `color`: The color, `0xAARRGGBB`.
  - `out`: Optional. Set to the tinted mesh. May be this one.
  - returns: The tinted mesh.
- `remapJointIndices`: Returns the mesh with each joint index replaced by its new index.
  - `newJointIndices`: The new index of each joint, by its old index, or -1.
  - `out`: Optional. Set to the remapped mesh. May be this one.
  - returns: The remapped mesh.

  Mapping a joint to -1 sets its weight to 0 and scales the vertex's other weights to add up to 1. A vertex left with weights 0 stays where it is when the mesh is posed.
- `copyFrom`: Copies another mesh into this one, its arrays copied.
  - `other`: The mesh.
  - returns: This mesh.
- `transform`: Returns the mesh moved by a transform: its positions as points, its normals by the transform's inverse transposed, normalized again, and its tangents' directions as directions; its joints and weights stay. A transform that turns it inside out (a negative scale on one axis) turns its triangles round, so their fronts stay outside.
  - `matrix`: The transform.
  - `out`: Optional. Set to the moved mesh; may be this one.
  - returns: The moved mesh.
- `toUnindexed`: Returns the mesh without indices: each triangle's three vertices its own, in order. With `computeNormals` after it, a shape whose triangles' normals are each their own, so its faces look flat.
  - `out`: Optional. Set to the result; may be this one.
  - returns: The mesh.
- `computeNormals`: Returns normals from the triangles: each vertex's the sum of the triangles it is a corner of, weighted by their areas, normalized. With a weld distance, vertices nearer each other than it share one normal, so a shape with doubled vertices on its seams stays smooth across them.
  - `weldDistance`: Optional. How near vertices share a normal, 0 for those at the very same point. Omitted, vertices don't share one: a vertex's normal is its own triangles' alone, so a mesh without indices (`toUnindexed`) has a flat normal on each triangle.
  - `out`: Optional. Set to the normals, x, y and z a vertex.
  - returns: The normals; assign them to `normals` to use them.
- `computeTangents`: Returns tangents from the positions, texture coordinates and normals, for normal mapping: for each vertex, the way u grows across the triangles it is a corner of, orthogonalized against its normal, and w the way v grows. It reads the triangles by their indices, or the vertices three at a time when there aren't any.
  - `out`: Optional. Set to the tangents, x, y, z and w a vertex.
  - returns: The tangents, to assign to `tangents`; null for a mesh without texture coordinates or normals.
- `computeSkinned`: Returns the mesh moved by its skin: each vertex's position, normal and tangent moved by its joints' matrices (from `Skin3d.computeSkinning`), blended by its weights (linear blend skinning), on the CPU. A vertex whose weights are all 0, or a mesh without joints or weights, remains where it is. Normals and tangents are normalized again.
  - `skinning`: Each of its skin's bones' matrix, as `Skin3d.computeSkinning` returns them.
  - `out`: Optional. Set to the moved mesh: its positions, normals and tangents its own, reused and grown or shrunk to fit; its other arrays this mesh's own, not copied, so a mesh moved every frame doesn't allocate. It may not be this mesh.
  - returns: The moved mesh.
  - throws `String`: The out is this mesh.
- `computeBounds`: Returns the bounds of its positions.
  - `out`: Optional. Set to the bounds.
  - returns: The bounds; empty for a mesh without positions.
