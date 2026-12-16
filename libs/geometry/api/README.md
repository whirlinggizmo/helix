# helix.geometry

Generated from the doc comments by `tools/gen_apidoc.py`.

## Packages

- `helix.geometry`
  - [Aabb2d](Aabb2d.md): Represents an axis-aligned box in 2 dimensions: its least and greatest coordinate on each axis.
  - [Aabb3d](Aabb3d.md):  Represents an axis-aligned box in 3 dimensions: its least and greatest coordinate on each axis.
  - [Animation3d](Animation3d.md):  Represents an animation of a skeleton: tracks moving its bones over time.
  - [AnimationEvent](AnimationEvent.md): Represents a named moment of an animation: an attack's moment of striking, a footstep.
  - [AnimationProperty3d](AnimationProperty3d.md): Specifies which part of a bone's transform an animation's track moves.
  - [AnimationTrack3d](AnimationTrack3d.md): Represents one track of an animation: keys moving one part of one bone's transform.
  - [Bone3d](Bone3d.md):  Represents a bone of a skeleton: its name, its parent, and where it is at rest.
  - [Camera2d](Camera2d.md):  Represents a view of a 2D world: where it looks and how it is turned (a `Transform2d`), how near it is, and where in the view the point it looks at appears.
  - [Camera3d](Camera3d.md):  Represents a view of a 3D world: where it is and which way it looks (a `Transform3d`), and how it projects what is in its view.
  - [Frustum](Frustum.md):  Represents the volume in a view: six planes bounding a volume, from any view-projection matrix.
  - [Geometry2d](Geometry2d.md):  Provides tests on points, segments, triangles, polygons and circles in a plane, their points passed as plain numbers.
  - [Geometry3d](Geometry3d.md):  Provides tests on points, segments and triangles in space, their points passed as plain numbers, as `Geometry2d` does in a plane.
  - [KeyInterpolation](KeyInterpolation.md): Specifies how an animation's track proceeds from one key to the next.
  - [MeshData](MeshData.md):  Represents a mesh's data in memory: a surface composed of triangles, as arrays a GPU or a file uses: positions, and for each vertex its normal, texture coordinates, tangent and color when it has them; and the indices of each triangle's corners, unless the vertices are the triangles in order.
  - [Plane](Plane.md):  Represents a plane: a point is on the plane when `normal` dot the point, plus `distance`, is 0, and in front of the plane when that sum is above 0.
  - [Ray3d](Ray3d.md):  Represents a ray: a point it starts from and a direction it extends in, for picking and line of sight.
  - [RayHit3d](RayHit3d.md):  Represents where a ray meets something (`Ray3d`'s tests): how far along it, the point, and the surface's normal there.
  - [Skeleton3d](Skeleton3d.md):  Represents a skeleton: bones, each a parent's child or a root, that skinned meshes' vertices follow, through skins.
  - [Skin3d](Skin3d.md):  Represents a skin: the bones of a skeleton a mesh's vertices follow, and how each vertex was bound to them.
  - [Sphere](Sphere.md):  Represents a sphere: a center and a radius.
