# helix.geometry

[Back to the library](README.md)

## Aabb2d

*class* in [`libs/geometry/src/helix/geometry/Aabb2d.hx`](../src/helix/geometry/Aabb2d.hx), `import helix.geometry.Aabb2d;`

Represents an axis-aligned box in 2 dimensions: its least and greatest coordinate on each axis.

A new box is empty (its least coordinates past its greatest), so expanding it by a first point sets it to that point. `set`, `copyFrom`, `makeEmpty` and `expand` change this box and return it. `union` and `intersection` write their result into an optional out, the last argument, and return it: a new box when it is omitted, this one remaining unchanged; the out may be this box or the other. Its space is its maker's.

```haxe
function new()
var minX:Float
var maxX:Float
var minY:Float
var maxY:Float
function set(minX:Float, minY:Float, maxX:Float, maxY:Float):Aabb2d
function makeEmpty():Aabb2d
function copyFrom(other:Aabb2d):Aabb2d
var isEmpty(get, never):Bool
var width(get, never):Float
var height(get, never):Float
var centerX(get, never):Float
var centerY(get, never):Float
function expand(x:Float, y:Float):Aabb2d
function union(other:Aabb2d, ?out:Aabb2d):Aabb2d
function contains(x:Float, y:Float):Bool
function intersection(other:Aabb2d, ?out:Aabb2d):Aabb2d
function intersects(other:Aabb2d):Bool
```

- `new`: Creates an empty box.
- `minX`: Gets or sets the least x coordinate; infinity while empty.
- `maxX`: Gets or sets the greatest x coordinate; minus infinity while empty.
- `minY`: Gets or sets the least y coordinate; infinity while empty.
- `maxY`: Gets or sets the greatest y coordinate; minus infinity while empty.
- `set`: Sets the box's coordinates.
  - `minX`: The least x coordinate.
  - `minY`: The least y coordinate.
  - `maxX`: The greatest x coordinate.
  - `maxY`: The greatest y coordinate.
  - returns: This box.
- `makeEmpty`: Sets the box to empty: it doesn't contain any point.
  - returns: This box.
- `copyFrom`: Sets the box's coordinates to another box's.
  - `other`: The box to copy.
  - returns: This box.
- `isEmpty`: Gets a value indicating whether the box doesn't contain anything: its least coordinate is past its greatest on an axis, as when created or emptied (`makeEmpty`).
- `width`: Gets the width, maxX - minX; 0 while empty.
- `height`: Gets the height, maxY - minY; 0 while empty.
- `centerX`: Gets the center's x coordinate; NaN while empty.
- `centerY`: Gets the center's y coordinate; NaN while empty.
- `expand`: Grows the box to contain a point.
  - `x`: The point's x coordinate.
  - `y`: The point's y coordinate.
  - returns: This box.
- `union`: Returns the smallest box containing this box and another.
  - `other`: The other box.
  - `out`: Optional. The box to populate; a new one when omitted. It may be this box or the other.
  - returns: The union.

  An empty box doesn't add anything: the union with one is the other box.
- `contains`: Returns whether a point is in the box, its edges included.
  - `x`: The point's x coordinate.
  - `y`: The point's y coordinate.
  - returns: True when the point is in the box; false for an empty box.
- `intersection`: Returns where this box and another overlap: a box without width or height where they only touch, an empty one where they don't.
  - `other`: The other box.
  - `out`: Optional. The box to populate; a new one when omitted. It may be this box or the other.
  - returns: The overlap.
- `intersects`: Returns whether the box and another overlap, touching edges included.
  - `other`: The other box.
  - returns: True when they overlap; false when either is empty.

## Aabb3d

*class* in [`libs/geometry/src/helix/geometry/Aabb3d.hx`](../src/helix/geometry/Aabb3d.hx), `import helix.geometry.Aabb3d;`

Represents an axis-aligned box in 3 dimensions: its least and greatest coordinate on each axis.

A new box is empty (its least coordinates past its greatest), so expanding it by a first point sets it to that point. `set`, `copyFrom`, `makeEmpty` and `expand` change this box and return it. `union` and `getClosestPoint` write their result into an optional out, the last argument, and return it: a new value when omitted, this box remaining unchanged. `union`'s out may be this box or the other. Its space is its maker's.

```haxe
function new()
var minX:Float
var maxX:Float
var minY:Float
var maxY:Float
var minZ:Float
var maxZ:Float
function set(minX:Float, minY:Float, minZ:Float, maxX:Float, maxY:Float, maxZ:Float):Aabb3d
function makeEmpty():Aabb3d
function copyFrom(other:Aabb3d):Aabb3d
var isEmpty(get, never):Bool
var width(get, never):Float
var height(get, never):Float
var depth(get, never):Float
var centerX(get, never):Float
var centerY(get, never):Float
var centerZ(get, never):Float
function expand(x:Float, y:Float, z:Float):Aabb3d
function union(other:Aabb3d, ?out:Aabb3d):Aabb3d
function contains(x:Float, y:Float, z:Float):Bool
function intersects(other:Aabb3d):Bool
function intersectsSphere(sphere:Sphere):Bool
function getClosestPoint(x:Float, y:Float, z:Float, ?out:Vector3):Vector3
```

- `new`: Creates an empty box.
- `minX`: Gets or sets the least x coordinate; infinity while empty.
- `maxX`: Gets or sets the greatest x coordinate; minus infinity while empty.
- `minY`: Gets or sets the least y coordinate; infinity while empty.
- `maxY`: Gets or sets the greatest y coordinate; minus infinity while empty.
- `minZ`: Gets or sets the least z coordinate; infinity while empty.
- `maxZ`: Gets or sets the greatest z coordinate; minus infinity while empty.
- `set`: Sets the box's coordinates.
  - `minX`: The least x coordinate.
  - `minY`: The least y coordinate.
  - `minZ`: The least z coordinate.
  - `maxX`: The greatest x coordinate.
  - `maxY`: The greatest y coordinate.
  - `maxZ`: The greatest z coordinate.
  - returns: This box.
- `makeEmpty`: Sets the box to empty: it doesn't contain any point.
  - returns: This box.
- `copyFrom`: Sets the box's coordinates to another box's.
  - `other`: The box to copy.
  - returns: This box.
- `isEmpty`: Gets a value indicating whether the box doesn't contain anything: its least coordinate is past its greatest on an axis, as when created or emptied (`makeEmpty`).
- `width`: Gets the width, maxX - minX; 0 while empty.
- `height`: Gets the height, maxY - minY; 0 while empty.
- `depth`: Gets the depth, maxZ - minZ; 0 while empty.
- `centerX`: Gets the center's x coordinate; NaN while empty.
- `centerY`: Gets the center's y coordinate; NaN while empty.
- `centerZ`: Gets the center's z coordinate; NaN while empty.
- `expand`: Grows the box to contain a point.
  - `x`: The point's x coordinate.
  - `y`: The point's y coordinate.
  - `z`: The point's z coordinate.
  - returns: This box.
- `union`: Returns the smallest box containing this box and another.
  - `other`: The other box.
  - `out`: Optional. The box to populate; a new one when omitted. It may be this box or the other.
  - returns: The union.

  An empty box doesn't add anything: the union with one is the other box.
- `contains`: Returns whether a point is in the box, its faces included.
  - `x`: The point's x coordinate.
  - `y`: The point's y coordinate.
  - `z`: The point's z coordinate.
  - returns: True when the point is in the box; false for an empty box.
- `intersects`: Returns whether the box and another overlap, touching faces included.
  - `other`: The other box.
  - returns: True when they overlap; false when either is empty.
- `intersectsSphere`: Returns whether the box and a sphere overlap, touching included.
  - `sphere`: The sphere.
  - returns: True when they overlap; false when either is empty.
- `getClosestPoint`: Returns the point in the box nearest a point.
  - `x`: The point's x coordinate.
  - `y`: The point's y coordinate.
  - `z`: The point's z coordinate.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The nearest point: the point itself when in the box, and NaN on each axis for an empty box.

## Animation3d

*class* in [`libs/geometry/src/helix/geometry/Animation3d.hx`](../src/helix/geometry/Animation3d.hx), `import helix.geometry.Animation3d;`

Represents an animation of a skeleton: tracks moving its bones over time.

```haxe
function new(name:String, tracks:Array<AnimationTrack3d>)
final name:String
final tracks:Array<AnimationTrack3d>
var duration(get, never):Float
function computePose(skeleton:Skeleton3d, time:Float, ?out:Array<Transform3d>):Array<Transform3d>
```

- `new`: Creates an animation.
  - `name`: Its name.
  - `tracks`: Its tracks.
- `name`: Gets its name: empty when it doesn't have one.
- `tracks`: Gets its tracks.
- `duration`: Gets how long it lasts, in seconds: the latest key of all its tracks; 0 without keys.
- `computePose`: Returns a skeleton's pose at a time: its rest pose, with each track's part of its bone's transform at that time; a bone that isn't moved by any track retains its rest. Before a track's first key it retains the first; after its last, the last, so playing it over and over is the caller's (the time modulo `duration`).
  - `skeleton`: The skeleton.
  - `time`: The time, in seconds.
  - `out`: Optional. Set to the pose, its transforms reused, grown or shrunk to fit.
  - returns: Each bone's transform relative to its parent.

## AnimationProperty3d

*enum* in [`libs/geometry/src/helix/geometry/AnimationProperty3d.hx`](../src/helix/geometry/AnimationProperty3d.hx), `import helix.geometry.AnimationProperty3d;`

Specifies which part of a bone's transform an animation's track moves.

- `Translation`: Its position: three numbers a key.
- `Rotation`: Its rotation, a quaternion: four numbers a key, x, y, z and w.
- `Scale`: Its scale: three numbers a key.

## AnimationTrack3d

*class* in [`libs/geometry/src/helix/geometry/AnimationTrack3d.hx`](../src/helix/geometry/AnimationTrack3d.hx), `import helix.geometry.AnimationTrack3d;`

Represents one track of an animation: keys moving one part of one bone's transform.

```haxe
function new(boneIndex:Int, property:AnimationProperty3d, interpolation:KeyInterpolation, times:Array<Float>, values:Array<Float>)
final boneIndex:Int
final property:AnimationProperty3d
final interpolation:KeyInterpolation
final times:Array<Float>
final values:Array<Float>
```

- `new`: Creates a track.
  - `boneIndex`: The index of the bone it moves.
  - `property`: The part it moves.
  - `interpolation`: How it proceeds between keys.
  - `times`: The keys' times, rising.
  - `values`: The keys' values.
- `boneIndex`: Gets the index of the bone it moves in the skeleton's `bones`.
- `property`: Gets the part it moves.
- `interpolation`: Gets how it proceeds between keys.
- `times`: Gets the keys' times, in seconds, rising.
- `values`: Gets the keys' values: three numbers a key for a translation or scale, four (x, y, z, w) for a rotation; for `CubicSpline`, each key's in-tangent, value and out-tangent, one after another.

## Bone3d

*class* in [`libs/geometry/src/helix/geometry/Bone3d.hx`](../src/helix/geometry/Bone3d.hx), `import helix.geometry.Bone3d;`

Represents a bone of a skeleton: its name, its parent, and where it is at rest.

```haxe
function new(name:String, parentIndex:Int, rest:Transform3d)
final name:String
final parentIndex:Int
final rest:Transform3d
```

- `new`: Creates a bone.
  - `name`: Its name.
  - `parentIndex`: Its parent's index, before it; -1 for a root.
  - `rest`: Where it is at rest.
- `name`: Gets its name: empty when it doesn't have one.
- `parentIndex`: Gets the index of its parent in its skeleton's `bones`, before it; -1 for a root.
- `rest`: Gets where it is at rest, relative to its parent; for a root, relative to the model, with whatever placed it there.

## Camera2d

*class* in [`libs/geometry/src/helix/geometry/Camera2d.hx`](../src/helix/geometry/Camera2d.hx), `import helix.geometry.Camera2d;`

Represents a view of a 2D world: where it looks and how it is turned (a `Transform2d`), how near it is, and where in the view the point it looks at appears.

It is steered by its transform as any object is: `transform.moveForward`, `rotate`, `lookAt`. Turning it turns the world the other way in the view. Its transform's scale is ignored; `zoom` sizes what it displays. A view is measured in view units from its top left, y downward: the screen's pixels when it is drawn to the screen. The view matrix and the conversions use `Trig`, so they are computed identically on every target, and `worldToView` and `viewToWorld` pass through the view matrix, so a point selected is where it was drawn.

raylib's `Camera2d` is one whose position is raylib's target, whose rotation is raylib's in radians and negated (raylib's turns the world, this one turns itself), and whose zoom and offset are raylib's.

```haxe
var camera = new Camera2d();
camera.offset.set(width / 2, height / 2);
camera.transform.position.copyFrom(player.position);
camera.zoom = 2;
var view = camera.computeViewMatrix(viewScratch);
var shown = camera.computeBounds(width, height, boundsScratch);
var pointed = camera.viewToWorld(mouseX, mouseY, pointerScratch);
```

```haxe
function new()
final transform:Transform2d
var zoom:Float
final offset:Vector2
function copyFrom(other:Camera2d):Camera2d
function computeViewMatrix(?out:Matrix3):Matrix3
function worldToView(x:Float, y:Float, ?out:Vector2):Vector2
function viewToWorld(x:Float, y:Float, ?out:Vector2):Null<Vector2>
function computeBounds(viewWidth:Float, viewHeight:Float, ?out:Aabb2d):Aabb2d
```

- `new`: Creates a camera at the origin, unturned, at zoom 1, its position appearing at the view's top left.
- `transform`: Gets where it looks, in world units, and how it is turned, in radians; its scale is ignored.
- `zoom`: Gets or sets how near it is: 1 until set. More than 1 displays less of the world, larger; less than 0 displays it turned half round. At 0 it doesn't display anything, and a point in the view doesn't have a place in the world (`viewToWorld`).
- `offset`: Gets where in the view its position appears, in view units from the view's top left; the top left until changed. Half the view's size centers it.
- `copyFrom`: Sets this camera to another's transform, zoom and offset.
  - `other`: The camera to copy.
  - returns: This camera.
- `computeViewMatrix`: Returns the matrix that transforms the world into the view: it moves the position to the origin, turns the world back by the rotation, scales it by the zoom, and moves it to the offset.
  - `out`: Optional. The matrix to write into; a new one when omitted.
  - returns: The view matrix, from world units to view units.
- `worldToView`: Returns where a point in the world appears in the view.
  - `x`: The point's x, in world units.
  - `y`: The point's y.
  - `out`: Optional. The vector to write into; a new one when omitted.
  - returns: The point, in view units.
- `viewToWorld`: Returns where in the world a point in the view is, as a pointer selects.
  - `x`: The point's x, in view units.
  - `y`: The point's y.
  - `out`: Optional. The vector to write into; a new one when omitted.
  - returns: The point, in world units; null at zoom 0, where it doesn't have one, the out unchanged.
- `computeBounds`: Returns the part of the world in a view of a size, to skip what is outside it before drawing.
  - `viewWidth`: The view's width, in view units.
  - `viewHeight`: The view's height.
  - `out`: Optional. The box to write into; a new one when omitted.
  - returns: The box, in world units; empty at zoom 0, where the camera doesn't display anything.

  When the camera is turned, the box is the axis-aligned one that contains the turned view, so it contains a little more than is displayed.

## Camera3d

*class* in [`libs/geometry/src/helix/geometry/Camera3d.hx`](../src/helix/geometry/Camera3d.hx), `import helix.geometry.Camera3d;`

Represents a view of a 3D world: where it is and which way it looks (a `Transform3d`), and how it projects what is in its view.

It is steered by its transform as any object is: `transform.moveForward`, `yaw`, `pitch`, `orbit`, `lookAt`. Its scale is ignored, as a scaled view would stretch what it displays. The projection is perspective unless `orthographic` is set. The aspect, width over height, is passed to each call that projects rather than stored, since it changes with the window.

```haxe
var camera = new Camera3d();
camera.transform.position.set(0, 2, 8);
camera.transform.lookAt(0, 0, 0);
var view = camera.computeViewMatrix(viewScratch);
var projection = camera.computeProjectionMatrix(width / height, projectionScratch);
```

```haxe
function new()
final transform:Transform3d
var orthographic:Bool
var fieldOfView:Float
var orthographicHeight:Float
var near:Float
var far:Float
function copyFrom(other:Camera3d):Camera3d
function computeViewMatrix(?out:Matrix4):Matrix4
function computeProjectionMatrix(aspect:Float, ?out:Matrix4):Matrix4
function computeFrustum(aspect:Float, ?out:Frustum):Frustum
function project(x:Float, y:Float, z:Float, aspect:Float, ?out:Vector3):Vector3
function computeRay(viewX:Float, viewY:Float, aspect:Float, ?out:Ray3d):Ray3d
```

- `new`: Creates a camera at the origin looking down -z.
- `transform`: Gets where it is and which way it looks: down its -z, its +y up.
- `orthographic`: Gets or sets a value indicating whether it projects without perspective, things the same size however far; false until set.
- `fieldOfView`: Gets or sets the field of view, top to bottom, in radians, for a perspective projection; pi / 4 until set.
- `orthographicHeight`: Gets or sets how much it displays top to bottom, in world units, for an orthographic projection; 10 until set.
- `near`: Gets or sets the nearest distance it displays, in world units; 0.1 until set.
- `far`: Gets or sets the farthest distance it displays, in world units; 1000 until set.
- `copyFrom`: Sets this camera to another's transform and projection.
  - `other`: The camera to copy.
  - returns: This camera.
- `computeViewMatrix`: Returns the matrix that transforms the world into the camera's space, its transform undone, its scale ignored.
  - `out`: Optional. The matrix to write into; a new one when omitted.
  - returns: The view matrix.
- `computeProjectionMatrix`: Returns the matrix that projects the camera's space into GL's clip space (depth -1 to 1), which every helix-platform adapter uses.
  - `aspect`: The view's width over its height.
  - `out`: Optional. The matrix to write into; a new one when omitted.
  - returns: The projection matrix.
- `computeFrustum`: Returns the volume in the camera's view, to test what is in view before drawing it.
  - `aspect`: The view's width over its height.
  - `out`: Optional. The frustum to write into; a new one when omitted.
  - returns: The frustum, in world units.
- `project`: Returns where a point in the world lands in the view, from -1 to 1 across and up, with its depth.
  - `x`: The point's x, in world units.
  - `y`: The point's y.
  - `z`: The point's z.
  - `aspect`: The view's width over its height.
  - `out`: Optional. The vector to write into: x and y from -1 (left, bottom) to 1, z the depth from -1 (near) to 1 (far); a new one when omitted.
  - returns: The point; outside -1 to 1 when it isn't in view.

  A point behind a perspective camera has a depth past 1. One level with its position, which doesn't land anywhere, has infinities or NaN.
- `computeRay`: Returns the ray from the camera through a point of its view, for picking: from the camera's position for a perspective camera, and from the point on its near plane, along its forward, for an orthographic one.
  - `viewX`: The point's x, -1 at the view's left to 1 at its right.
  - `viewY`: Its y, -1 at the bottom to 1 at the top.
  - `aspect`: The view's width over its height.
  - `out`: Optional. Set to the ray.
  - returns: The ray, its direction of length 1.

## Frustum

*class* in [`libs/geometry/src/helix/geometry/Frustum.hx`](../src/helix/geometry/Frustum.hx), `import helix.geometry.Frustum;`

Represents the volume in a view: six planes bounding a volume, from any view-projection matrix.

It reports whether something is in view, so what isn't can be skipped before it is drawn: a camera's (`Camera3d.computeFrustum`), a light's that casts shadows, or a box dragged out to select with. Each test errs toward "in view": something near a corner outside it may be counted in, but a thing in it is never counted out.

```haxe
camera.computeFrustum(aspect, frustum);
for (thing in things)
	if (frustum.intersectsBounds(thing.bounds))
		draw(thing);
```

```haxe
function new()
static function fromMatrix(viewProjection:Matrix4, ?out:Frustum):Frustum
final planes:Array<Float>
function copyFrom(other:Frustum):Frustum
function contains(x:Float, y:Float, z:Float):Bool
function intersectsSphere(sphere:Sphere):Bool
function intersectsBounds(bounds:Aabb3d):Bool
function getPlane(index:Int, ?out:Plane):Plane
```

- `new`: Creates a frustum that contains everything until it is set from a matrix (`fromMatrix`).
- `fromMatrix`: Returns the volume a view-projection matrix displays: what lands inside GL's clip space, -1 to 1 on each axis.
  - `viewProjection`: The view matrix composed with the projection (`Matrix4.compose(view, projection)`).
  - `out`: Optional. The frustum to populate; a new one when omitted.
  - returns: The frustum.
- `planes`: Gets the planes' 24 numbers: left, right, bottom, top, near and far, each a, b, c and d, where a point (x, y, z) is on the inside when a x + b y + c z + d is 0 or more. Each plane's (a, b, c) is of length 1, so that sum is the distance from it.
- `copyFrom`: Sets this frustum to another's planes.
  - `other`: The frustum to copy.
  - returns: This frustum.
- `contains`: Returns whether a point is inside.
  - `x`: The point's x, in the matrix's world units.
  - `y`: The point's y.
  - `z`: The point's z.
  - returns: True when it is inside or on a plane.
- `intersectsSphere`: Returns whether a sphere is at least partly inside.
  - `sphere`: The sphere, in the matrix's world units.
  - returns: True when some of it may be inside.

  An empty sphere is never inside.
- `intersectsBounds`: Returns whether a box is at least partly inside.
  - `bounds`: The box, in the matrix's world units.
  - returns: True when some of it may be inside.

  An empty box is never inside.
- `getPlane`: Returns one of the six planes, facing into the frustum.
  - `index`: Which plane: 0 the left, 1 the right, 2 the bottom, 3 the top, 4 the near and 5 the far.
  - `out`: Optional. The plane to populate; a new one when omitted.
  - returns: The plane, a point inside the frustum in front of it.

## Geometry2d

*class* in [`libs/geometry/src/helix/geometry/Geometry2d.hx`](../src/helix/geometry/Geometry2d.hx), `import helix.geometry.Geometry2d;`

Provides tests on points, segments, triangles, polygons and circles in a plane, their points passed as plain numbers.

Lines that are parallel within a ten-millionth (by the cross product of their directions) don't cross.

```haxe
static function intersectSegments(ax:Float, ay:Float, bx:Float, by:Float, cx:Float, cy:Float, dx:Float, dy:Float, ?out:Vector2):Bool
static function isPointInTriangle(x:Float, y:Float, ax:Float, ay:Float, bx:Float, by:Float, cx:Float, cy:Float):Bool
static function isPointInPolygon(x:Float, y:Float, points:Array<Float>):Bool
static function getDistanceToSegment(x:Float, y:Float, ax:Float, ay:Float, bx:Float, by:Float):Float
static function intersectsCircleSegment(cx:Float, cy:Float, radius:Float, ax:Float, ay:Float, bx:Float, by:Float):Bool
```

- `intersectSegments`: Returns whether two segments cross, and where. Parallel segments, overlapping ones too, don't.
  - `ax`: The first segment's start x.
  - `ay`: Its start y.
  - `bx`: Its end x.
  - `by`: Its end y.
  - `cx`: The second segment's start x.
  - `cy`: Its start y.
  - `dx`: Its end x.
  - `dy`: Its end y.
  - `out`: Optional. Set to where they cross, when they do: on the first segment, at its fraction.
  - returns: True when they cross, their ends included.

  Each segment is a start plus a fraction of its direction, and they cross when both fractions are from 0 to 1, so a nearly vertical or nearly horizontal segment is tested as any other.
- `isPointInTriangle`: Returns whether a point is inside a triangle, its edges not included.
  - `x`: The point's x.
  - `y`: Its y.
  - `ax`: The triangle's first corner's x.
  - `ay`: Its y.
  - `bx`: The second corner's x.
  - `by`: Its y.
  - `cx`: The third corner's x.
  - `cy`: Its y.
  - returns: True when it is inside; false for a triangle without area.
- `isPointInPolygon`: Returns whether a point is inside a polygon, by how many of its edges a ray from the point crosses. A point on an edge may count either way.
  - `x`: The point's x.
  - `y`: Its y.
  - `points`: The polygon's corners in order, flat: x, y, x, y.
  - returns: True when it is inside; false for fewer than 3 corners.
- `getDistanceToSegment`: Returns how far a point is from the nearest point of a segment.
  - `x`: The point's x.
  - `y`: Its y.
  - `ax`: The segment's start x.
  - `ay`: Its start y.
  - `bx`: Its end x.
  - `by`: Its end y.
  - returns: The distance.
- `intersectsCircleSegment`: Returns whether a circle and a segment touch.
  - `cx`: The circle's center x.
  - `cy`: Its center y.
  - `radius`: Its radius.
  - `ax`: The segment's start x.
  - `ay`: Its start y.
  - `bx`: Its end x.
  - `by`: Its end y.
  - returns: True when they touch, the circle's edge included.

## Geometry3d

*class* in [`libs/geometry/src/helix/geometry/Geometry3d.hx`](../src/helix/geometry/Geometry3d.hx), `import helix.geometry.Geometry3d;`

Provides tests on points, segments and triangles in space, their points passed as plain numbers, as `Geometry2d` does in a plane.

```haxe
// How far a ball is from a rail, and the point of the rail the ball is nearest.
var nearest = Geometry3d.getClosestPointOnSegment(ball.x, ball.y, ball.z, 0, 1, 0, 10, 1, 0);
```

Each test that returns a point writes it into an optional out, the last argument, and returns it: a new vector when omitted.

```haxe
static function getClosestPointOnSegment(x:Float, y:Float, z:Float, ax:Float, ay:Float, az:Float, bx:Float, by:Float, bz:Float, ?out:Vector3):Vector3
static function getDistanceToSegment(x:Float, y:Float, z:Float, ax:Float, ay:Float, az:Float, bx:Float, by:Float, bz:Float):Float
static function getClosestPointOnTriangle(x:Float, y:Float, z:Float, ax:Float, ay:Float, az:Float, bx:Float, by:Float, bz:Float, cx:Float, cy:Float, cz:Float, ?out:Vector3):Vector3
static function getClosestPointsBetweenSegments(a1x:Float, a1y:Float, a1z:Float, a2x:Float, a2y:Float, a2z:Float, b1x:Float, b1y:Float, b1z:Float, b2x:Float, b2y:Float, b2z:Float, ?outA:Vector3, ?outB:Vector3):Float
```

- `getClosestPointOnSegment`: Returns the point on a segment nearest a point.
  - `x`: The point's x.
  - `y`: The point's y.
  - `z`: The point's z.
  - `ax`: The segment's start x.
  - `ay`: The start's y.
  - `az`: The start's z.
  - `bx`: The segment's end x.
  - `by`: The end's y.
  - `bz`: The end's z.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The nearest point; the start for a segment of length 0.
- `getDistanceToSegment`: Returns how far a point is from a segment.
  - `x`: The point's x.
  - `y`: The point's y.
  - `z`: The point's z.
  - `ax`: The segment's start x.
  - `ay`: The start's y.
  - `az`: The start's z.
  - `bx`: The segment's end x.
  - `by`: The end's y.
  - `bz`: The end's z.
  - returns: The distance.
- `getClosestPointOnTriangle`: Returns the point on a triangle nearest a point: inside the triangle, on an edge or at a corner.
  - `x`: The point's x.
  - `y`: The point's y.
  - `z`: The point's z.
  - `ax`: The first corner's x.
  - `ay`: The first corner's y.
  - `az`: The first corner's z.
  - `bx`: The second corner's x.
  - `by`: The second corner's y.
  - `bz`: The second corner's z.
  - `cx`: The third corner's x.
  - `cy`: The third corner's y.
  - `cz`: The third corner's z.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The nearest point. A triangle without area is treated as the segment or the point its corners form.
- `getClosestPointsBetweenSegments`: Determines where two segments are nearest each other.
  - `a1x`: The first segment's start x.
  - `a1y`: The first segment's start y.
  - `a1z`: The first segment's start z.
  - `a2x`: The first segment's end x.
  - `a2y`: The first segment's end y.
  - `a2z`: The first segment's end z.
  - `b1x`: The second segment's start x.
  - `b1y`: The second segment's start y.
  - `b1z`: The second segment's start z.
  - `b2x`: The second segment's end x.
  - `b2y`: The second segment's end y.
  - `b2z`: The second segment's end z.
  - `outA`: Optional. Set to the point on the first segment.
  - `outB`: Optional. Set to the point on the second segment.
  - returns: How far apart the two points are: 0 when the segments cross. Parallel segments produce the first segment's start and the point of the second nearest that start, or the nearest pair of ends when that start is past the second segment.

## KeyInterpolation

*enum* in [`libs/geometry/src/helix/geometry/KeyInterpolation.hx`](../src/helix/geometry/KeyInterpolation.hx), `import helix.geometry.KeyInterpolation;`

Specifies how an animation's track proceeds from one key to the next.

- `Step`: Retains each key until the next.
- `Linear`: Moves straight between keys; a rotation along the shorter arc (slerp).
- `CubicSpline`: Along a cubic curve through the keys, by each key's in and out tangents (glTF's CUBICSPLINE); a rotation normalized after.

## Mesh3d

*class* in [`libs/geometry/src/helix/geometry/Mesh3d.hx`](../src/helix/geometry/Mesh3d.hx), `import helix.geometry.Mesh3d;`

Represents a mesh: a surface composed of triangles, as arrays a GPU or a file uses: positions, and for each vertex its normal, texture coordinates, tangent and color when it has them; and the indices of each triangle's corners, unless the vertices are the triangles in order. A triangle's front is the side its corners are counterclockwise from.

The `fromX` functions create the usual shapes, centered on the origin, +y up, a shape about an axis turning about y, and two triangles across each cell of their slices and stacks. Each has normals of length 1 from the shape itself, texture coordinates (u along the slices from 0 to 1, v from the top, 0, to the bottom, 1, as images are stored), and indices, without tangents or colors; the vertices on a seam are doubled, so each side has its own texture coordinates. They use `Trig`, so a shape is the same on every target. Each accepts an optional out, last, whose arrays it reuses.

A model read from a file (helix-services' `ModelData`) stores its meshes as these, each with its material's index beside it.

```haxe
function new()
static function fromBox(width:Float, height:Float, depth:Float, ?out:Mesh3d):Mesh3d
static function fromPlane(width:Float, depth:Float, columnCount:Int, rowCount:Int, ?out:Mesh3d):Mesh3d
static function fromDisk(radius:Float, sliceCount:Int, ?out:Mesh3d):Mesh3d
static function fromSphere(radius:Float, sliceCount:Int, stackCount:Int, ?out:Mesh3d):Mesh3d
static function fromHemisphere(radius:Float, sliceCount:Int, stackCount:Int, ?out:Mesh3d):Mesh3d
static function fromCylinder(bottomRadius:Float, topRadius:Float, height:Float, sliceCount:Int, stackCount:Int, capped:Bool, ?out:Mesh3d):Mesh3d
static function fromCapsule(radius:Float, height:Float, sliceCount:Int, stackCount:Int, ?out:Mesh3d):Mesh3d
static function fromTorus(radius:Float, tubeRadius:Float, sliceCount:Int, sideCount:Int, ?out:Mesh3d):Mesh3d
static function fromTorusKnot(radius:Float, tubeRadius:Float, sliceCount:Int, sideCount:Int, p:Int, q:Int, ?out:Mesh3d):Mesh3d
static function merge(meshes:Array<Mesh3d>, ?out:Mesh3d):Mesh3d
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
function tint(color:Int, ?out:Mesh3d):Mesh3d
function remapJointIndices(newJointIndices:Array<Int>, ?out:Mesh3d):Mesh3d
function copyFrom(other:Mesh3d):Mesh3d
function transform(matrix:Matrix4, ?out:Mesh3d):Mesh3d
function toUnindexed(?out:Mesh3d):Mesh3d
function computeNormals(?weldDistance:Float, ?out:Array<Float>):Array<Float>
function computeTangents(?out:Array<Float>):Null<Array<Float>>
function computeSkinned(skinning:Array<Matrix4>, ?out:Mesh3d):Mesh3d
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

## Plane

*class* in [`libs/geometry/src/helix/geometry/Plane.hx`](../src/helix/geometry/Plane.hx), `import helix.geometry.Plane;`

Represents a plane: a point is on the plane when `normal` dot the point, plus `distance`, is 0, and in front of the plane when that sum is above 0.

```haxe
var floor = Plane.fromPointNormal(0, 2, 0, 0, 1, 0); // facing up, 2 above the origin
var height = floor.getDistanceTo(player.x, player.y, player.z); // below 0 under the floor
```

`set` and `copyFrom` change this plane and return it. The others write their result into an optional out, the last argument, and return it: a new value when omitted.

```haxe
function new(?normalX:Float = 0., ?normalY:Float = 1., ?normalZ:Float = 0., ?distance:Float = 0.)
static function fromPointNormal(x:Float, y:Float, z:Float, normalX:Float, normalY:Float, normalZ:Float, ?out:Plane):Plane
static function fromPoints(ax:Float, ay:Float, az:Float, bx:Float, by:Float, bz:Float, cx:Float, cy:Float, cz:Float, ?out:Plane):Plane
static function intersectPlanes(a:Plane, b:Plane, c:Plane, ?out:Vector3):Null<Vector3>
final normal:Vector3
var distance:Float
function set(normalX:Float, normalY:Float, normalZ:Float, distance:Float):Plane
function copyFrom(other:Plane):Plane
function getDistanceTo(x:Float, y:Float, z:Float):Float
function getClosestPoint(x:Float, y:Float, z:Float, ?out:Vector3):Vector3
function intersectSegment(ax:Float, ay:Float, az:Float, bx:Float, by:Float, bz:Float, ?out:Vector3):Null<Vector3>
function intersectsSphere(sphere:Sphere):Bool
function intersectsBounds(bounds:Aabb3d):Bool
function transform(matrix:Matrix4, ?out:Plane):Plane
```

- `new`: Creates a plane, the ground facing up (+y) unless specified.
  - `normalX`: Optional. The x of the direction the plane faces, of length 1; defaults to 0.
  - `normalY`: Optional. The direction's y; defaults to 1.
  - `normalZ`: Optional. The direction's z; defaults to 0.
  - `distance`: Optional. How far the origin is in front of the plane; defaults to 0.
- `fromPointNormal`: Returns the plane through a point, facing a direction.
  - `x`: The point's x.
  - `y`: The point's y.
  - `z`: The point's z.
  - `normalX`: The x of the direction the plane faces, of any length.
  - `normalY`: The direction's y.
  - `normalZ`: The direction's z.
  - `out`: Optional. The plane to populate; a new one when omitted.
  - returns: The plane. A direction of length 0 produces a plane facing up (+y).
- `fromPoints`: Returns the plane through three points, facing the side the points proceed counterclockwise on.
  - `ax`: The first point's x.
  - `ay`: The first point's y.
  - `az`: The first point's z.
  - `bx`: The second point's x.
  - `by`: The second point's y.
  - `bz`: The second point's z.
  - `cx`: The third point's x.
  - `cy`: The third point's y.
  - `cz`: The third point's z.
  - `out`: Optional. The plane to populate; a new one when omitted.
  - returns: The plane. Three points in a line produce a plane through the first point, facing up (+y).
- `intersectPlanes`: Returns the point three planes share.
  - `a`: The first plane.
  - `b`: The second plane.
  - `c`: The third plane.
  - `out`: Optional. The vector to populate when the planes share a point; a new one when omitted.
  - returns: The point; null when the planes don't share exactly one point (two of them parallel, or all three along one line), the out unchanged.
- `normal`: Gets the direction the plane faces, of length 1.
- `distance`: Gets or sets how far the origin is in front of the plane.
- `set`: Sets the plane's normal and distance.
  - `normalX`: The x of the direction the plane faces, of length 1.
  - `normalY`: The direction's y.
  - `normalZ`: The direction's z.
  - `distance`: How far the origin is in front of the plane.
  - returns: This plane.
- `copyFrom`: Sets the plane's normal and distance to another plane's.
  - `other`: The plane to copy.
  - returns: This plane.
- `getDistanceTo`: Returns how far a point is in front of the plane.
  - `x`: The point's x.
  - `y`: The point's y.
  - `z`: The point's z.
  - returns: The distance: 0 on the plane, below 0 behind the plane.
- `getClosestPoint`: Returns the point on the plane nearest a point.
  - `x`: The point's x.
  - `y`: The point's y.
  - `z`: The point's z.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The nearest point.
- `intersectSegment`: Returns where the segment between two points crosses the plane.
  - `ax`: The segment's start x.
  - `ay`: The start's y.
  - `az`: The start's z.
  - `bx`: The segment's end x.
  - `by`: The end's y.
  - `bz`: The end's z.
  - `out`: Optional. The vector to populate when the segment crosses; a new one when omitted.
  - returns: The crossing, an end on the plane included; the start for a segment lying in the plane. null when both ends are on one side, the out unchanged.
- `intersectsSphere`: Returns whether a sphere touches or crosses the plane.
  - `sphere`: The sphere.
  - returns: true when part of the sphere is on the plane; false for an empty sphere.
- `intersectsBounds`: Returns whether a box touches or crosses the plane.
  - `bounds`: The box.
  - returns: true when part of the box is on the plane; false for an empty box.
- `transform`: Returns this plane moved by a matrix: the plane through the moved points of this plane, its front the moved front.
  - `matrix`: The matrix, which may scale each axis by its own amount, shear and mirror.
  - `out`: Optional. The plane to populate; a new one when omitted. It may be this plane.
  - returns: The moved plane. A matrix that flattens this plane to a line or a point retains this plane's normal.

## Ray3d

*class* in [`libs/geometry/src/helix/geometry/Ray3d.hx`](../src/helix/geometry/Ray3d.hx), `import helix.geometry.Ray3d;`

Represents a ray: a point it starts from and a direction it extends in, for picking and line of sight.

A ray meets a plane, a sphere, bounds, a triangle or a mesh at most once: the first point at or after its origin. Starting inside a sphere, bounds or a closed mesh, that is where it exits. Each test returns where, as a `RayHit3d`, or null when the ray misses, its out unchanged. A hit's distance is how far along the direction it is, in the direction's lengths: with a direction of length 1, in world units. With an out, the tests don't allocate.

Natively the generated C++ is compiled with `-ffp-contract=off` on GCC and clang, so that fused multiply-adds don't change the rounding.

```haxe
function new()
final origin:Vector3
final direction:Vector3
function set(x:Float, y:Float, z:Float, dx:Float, dy:Float, dz:Float):Ray3d
function copyFrom(other:Ray3d):Ray3d
function computePoint(distance:Float, ?out:Vector3):Vector3
function transform(matrix:Matrix4, ?out:Ray3d):Ray3d
function intersectPlane(plane:Plane, ?out:RayHit3d):Null<RayHit3d>
function intersectSphere(sphere:Sphere, ?out:RayHit3d):Null<RayHit3d>
function intersectBounds(bounds:Aabb3d, ?out:RayHit3d):Null<RayHit3d>
function intersectTriangle(ax:Float, ay:Float, az:Float, bx:Float, by:Float, bz:Float, cx:Float, cy:Float, cz:Float, ?out:RayHit3d):Null<RayHit3d>
function intersectMesh(mesh:Mesh3d, ?transform:Matrix4, ?out:RayHit3d):Null<RayHit3d>
```

- `new`: Creates a ray from the origin along -z.
- `origin`: Gets the point it starts from.
- `direction`: Gets the direction it extends in; any length but 0.
- `set`: Sets the origin and the direction.
  - `x`: The origin's x.
  - `y`: Its y.
  - `z`: Its z.
  - `dx`: The direction's x.
  - `dy`: Its y.
  - `dz`: Its z.
  - returns: This ray.
- `copyFrom`: Copies another ray into this one.
  - `other`: The ray.
  - returns: This ray.
- `computePoint`: Returns the point a distance along the ray.
  - `distance`: How far, in the direction's lengths.
  - `out`: Optional. Set to the point.
  - returns: The point.
- `transform`: Returns the ray moved by a transform: its origin as a point, its direction as a direction. A ray converted to a mesh's own space with its transform's inverse meets the mesh where the world's ray meets the mesh drawn with the transform.
  - `matrix`: The transform.
  - `out`: Optional. Set to the moved ray; may be this one.
  - returns: The moved ray.
- `intersectPlane`: Returns where the ray meets a plane, from either side. The hit's normal is the plane's.
  - `plane`: The plane.
  - `out`: Optional. Set to the hit.
  - returns: The hit; null when the ray extends along the plane or away from it.
- `intersectSphere`: Returns where the ray meets a sphere: where it enters, or from inside, where it exits. The hit's normal points out of the sphere.
  - `sphere`: The sphere; an empty one is never met.
  - `out`: Optional. Set to the hit.
  - returns: The hit; null when it misses or the sphere is behind it.
- `intersectBounds`: Returns where the ray meets bounds: where it enters, or from inside, where it exits. The hit's normal points out of the face it is on.
  - `bounds`: The bounds; empty ones are never met.
  - `out`: Optional. Set to the hit.
  - returns: The hit; null when it misses or the bounds are behind it.
- `intersectTriangle`: Returns where the ray meets a triangle, from either side. The hit's normal is the triangle's front's: the side its corners are counterclockwise from.
  - `ax`: The first corner's x.
  - `ay`: Its y.
  - `az`: Its z.
  - `bx`: The second corner's x.
  - `by`: Its y.
  - `bz`: Its z.
  - `cx`: The third corner's x.
  - `cy`: Its y.
  - `cz`: Its z.
  - `out`: Optional. Set to the hit.
  - returns: The hit; null when it misses, extends along it, or the triangle doesn't have an area.
- `intersectMesh`: Returns where the ray first meets a mesh's triangles, from either side, as `intersectTriangle` meets each. With a transform, the hit's point, normal and distance are in the ray's space, the world's, as the other tests' are.
  - `mesh`: The mesh.
  - `transform`: Optional. Where the mesh is: its positions are moved by it. Omitted, they are as they are.
  - `out`: Optional. Set to the hit; its `triangleIndex` indicates which, counted in the order the indices (or the vertices) list them.
  - returns: The nearest hit; null when it doesn't meet any.

  A ray at an edge or a corner that triangles share meets one of them, so it doesn't pass through a closed mesh.

## RayHit3d

*class* in [`libs/geometry/src/helix/geometry/RayHit3d.hx`](../src/helix/geometry/RayHit3d.hx), `import helix.geometry.RayHit3d;`

Represents where a ray meets something (`Ray3d`'s tests): how far along it, the point, and the surface's normal there.

```haxe
function new()
var distance:Float
final point:Vector3
final normal:Vector3
var triangleIndex:Int
function copyFrom(other:RayHit3d):RayHit3d
```

- `new`: Creates a hit at the origin, distance 0.
- `distance`: Gets or sets how far along the ray, in its direction's lengths.
- `point`: Gets the point.
- `normal`: Gets the surface's normal at the point, of length 1.
- `triangleIndex`: Gets or sets the index of the mesh's triangle that was met (`Ray3d.intersectMesh`), counted from 0; -1 for any other test.
- `copyFrom`: Copies another hit into this one.
  - `other`: The hit.
  - returns: This hit.

## Skeleton3d

*class* in [`libs/geometry/src/helix/geometry/Skeleton3d.hx`](../src/helix/geometry/Skeleton3d.hx), `import helix.geometry.Skeleton3d;`

Represents a skeleton: bones, each a parent's child or a root, that skinned meshes' vertices follow, through skins.

A pose is each bone's transform relative to its parent, by its index in `bones`: the rest pose (`computeRestPose`), or an animation's at a time (`Animation3d.computePose`). Each bone's place in the model originates from a pose (`computeWorld`), and a skin's matrices from that (`Skin3d.computeSkinning`). Each method's out array is reused, grown or shrunk to fit, its objects reused.

```haxe
function new(bones:Array<Bone3d>)
final bones:Array<Bone3d>
function findBone(name:String):Int
function computeRestPose(?out:Array<Transform3d>):Array<Transform3d>
function computeWorld(pose:Array<Transform3d>, ?out:Array<Matrix4>):Array<Matrix4>
```

- `new`: Creates a skeleton.
  - `bones`: Its bones, each after its parent.
- `bones`: Gets its bones, each after its parent.
- `findBone`: Returns the index of the first bone of a name.
  - `name`: The name.
  - returns: Its index, or -1 when there isn't one.
- `computeRestPose`: Returns the rest pose: each bone's `rest`, copied.
  - `out`: Optional. Set to the pose, its transforms reused.
  - returns: The pose.
- `computeWorld`: Returns each bone's place in the model for a pose: its transform after its parents'.
  - `pose`: Each bone's transform relative to its parent.
  - `out`: Optional. Set to the matrices, reused.
  - returns: The matrices, by bone.

## Skin3d

*class* in [`libs/geometry/src/helix/geometry/Skin3d.hx`](../src/helix/geometry/Skin3d.hx), `import helix.geometry.Skin3d;`

Represents a skin: the bones of a skeleton a mesh's vertices follow, and how each vertex was bound to them. A vertex's `jointIndices` index this skin's `boneIndices`, not the skeleton's.

```haxe
function new(name:String, boneIndices:Array<Int>, inverseBinds:Array<Matrix4>)
final name:String
final boneIndices:Array<Int>
final inverseBinds:Array<Matrix4>
function computeSkinning(world:Array<Matrix4>, ?out:Array<Matrix4>):Array<Matrix4>
```

- `new`: Creates a skin.
  - `name`: Its name.
  - `boneIndices`: The indices of its bones in the skeleton's.
  - `inverseBinds`: Each one's inverse bind matrix.
- `name`: Gets its name: empty when it doesn't have one.
- `boneIndices`: Gets the indices of its bones in the skeleton's `bones`.
- `inverseBinds`: Gets each of its bones' inverse bind matrix, moving a vertex from the mesh's space to the bone's as the mesh was bound.
- `computeSkinning`: Returns the matrices a mesh of this skin is moved by, from each bone's place in the model (`Skeleton3d.computeWorld`): each of its bones' inverse bind, then its place, so a skinned vertex arrives in the model's space. For a shader's joint matrices, or `Mesh3d.computeSkinned`.
  - `world`: Each of the skeleton's bones' place in the model.
  - `out`: Optional. Set to the matrices, reused, grown or shrunk to fit.
  - returns: The matrices, by this skin's bone.

## Sphere

*class* in [`libs/geometry/src/helix/geometry/Sphere.hx`](../src/helix/geometry/Sphere.hx), `import helix.geometry.Sphere;`

Represents a sphere: a center and a radius.

```haxe
var reach = new Sphere(tower.x, tower.y, tower.z, 12);
if (reach.contains(enemy.x, enemy.y, enemy.z))
	fire();
```

A sphere with a radius below 0 is empty: the sphere doesn't contain any point or touch any shape. `set`, `copyFrom`, `makeEmpty` and `expand` change this sphere and return it. The others write their result into an optional out, the last argument, and return it: a new value when omitted.

```haxe
function new(?x:Float = 0., ?y:Float = 0., ?z:Float = 0., ?radius:Float = 1.)
static function fromBounds(bounds:Aabb3d, ?out:Sphere):Sphere
static function fromPoints(points:Array<Float>, pointCount:Int, ?offset:Int = 0, ?stride:Int = 3, ?out:Sphere):Sphere
final center:Vector3
var radius:Float
function set(x:Float, y:Float, z:Float, radius:Float):Sphere
function copyFrom(other:Sphere):Sphere
function makeEmpty():Sphere
var isEmpty(get, never):Bool
function contains(x:Float, y:Float, z:Float):Bool
function intersects(other:Sphere):Bool
function intersectsBounds(bounds:Aabb3d):Bool
function getClosestPoint(x:Float, y:Float, z:Float, ?out:Vector3):Vector3
function expand(x:Float, y:Float, z:Float):Sphere
function union(other:Sphere, ?out:Sphere):Sphere
function transform(matrix:Matrix4, ?out:Sphere):Sphere
function getBounds(?out:Aabb3d):Aabb3d
```

- `new`: Creates a sphere, of radius 1 at the origin unless specified.
  - `x`: Optional. The center's x; defaults to 0.
  - `y`: Optional. The center's y; defaults to 0.
  - `z`: Optional. The center's z; defaults to 0.
  - `radius`: Optional. The radius; defaults to 1.
- `fromBounds`: Returns the smallest sphere around a box.
  - `bounds`: The box.
  - `out`: Optional. The sphere to populate; a new one when omitted.
  - returns: The sphere; an empty sphere for an empty box.
- `fromPoints`: Returns a sphere around points: its center the middle of the points' bounds, its radius the distance to the farthest point.
  - `points`: The points' numbers.
  - `pointCount`: How many points.
  - `offset`: Optional. Where the first point's x is in `points`; defaults to 0.
  - `stride`: Optional. How many numbers from one point's x to the next point's; defaults to 3.
  - `out`: Optional. The sphere to populate; a new one when omitted.
  - returns: The sphere; an empty sphere when there aren't any points.
- `center`: Gets the center.
- `radius`: Gets or sets the radius; below 0 while empty.
- `set`: Sets the sphere's center and radius.
  - `x`: The center's x.
  - `y`: The center's y.
  - `z`: The center's z.
  - `radius`: The radius.
  - returns: This sphere.
- `copyFrom`: Sets the sphere's center and radius to another sphere's.
  - `other`: The sphere to copy.
  - returns: This sphere.
- `makeEmpty`: Sets the sphere to empty: at the origin, with a radius of -1.
  - returns: This sphere.
- `isEmpty`: Gets a value indicating whether the sphere is empty: its radius is below 0.
- `contains`: Returns whether a point is inside the sphere or on its surface.
  - `x`: The point's x.
  - `y`: The point's y.
  - `z`: The point's z.
  - returns: true when the point is in the sphere; false for an empty sphere.
- `intersects`: Returns whether this sphere and another overlap, touching included.
  - `other`: The other sphere.
  - returns: true when the spheres overlap; false when either is empty.
- `intersectsBounds`: Returns whether this sphere and a box overlap, touching included.
  - `bounds`: The box.
  - returns: true when the sphere and the box overlap; false when either is empty.
- `getClosestPoint`: Returns the point in the sphere nearest a point.
  - `x`: The point's x.
  - `y`: The point's y.
  - `z`: The point's z.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The nearest point: the point itself when inside the sphere, and the center for an empty sphere.
- `expand`: Grows this sphere to contain a point: the smallest sphere containing the sphere as it was and the point.
  - `x`: The point's x.
  - `y`: The point's y.
  - `z`: The point's z.
  - returns: This sphere. An empty sphere becomes the point, with a radius of 0.
- `union`: Returns the smallest sphere containing this sphere and another.
  - `other`: The other sphere.
  - `out`: Optional. The sphere to populate; a new one when omitted. It may be this sphere or the other.
  - returns: The union.

  An empty sphere doesn't add anything: the union with one is the other sphere.
- `transform`: Returns this sphere moved by a matrix: its center moved, its radius scaled by the largest scale the matrix applies to an axis.
  - `matrix`: The matrix.
  - `out`: Optional. The sphere to populate; a new one when omitted. It may be this sphere.
  - returns: The moved sphere, which contains every moved point of this sphere unless the matrix shears. An empty sphere stays empty.
- `getBounds`: Returns the box around this sphere.
  - `out`: Optional. The box to populate; a new one when omitted.
  - returns: The box; an empty box for an empty sphere.
