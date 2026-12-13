# DrawList3d

[Back to the library](README.md)

*class* in [`libs/render/src/helix/render/DrawList3d.hx`](../src/helix/render/DrawList3d.hx), `import helix.render.DrawList3d;`
Types of other libraries it names: [`import helix.geometry.Aabb3d;`](../../geometry/api/Aabb3d.md), [`import helix.math.Matrix4;`](../../math/api/Matrix4.md).


Represents 3D drawing recorded once and replayed by a `Batch3d` as often as required (`Batch3d.drawList`), under a transform: a debug grid, a path, gizmos, a group of props placed together.

An application records into it with `Batch3d`'s calls for meshes, models and the batch draws (lines, debug shapes, billboards, points, triangles, shapes, sprites and text), named alike, in the list's own units; `makeEmpty` empties it to record again. A replay draws the calls in the order recorded, batched as `Batch3d` batches them, with the batch's draw state, views, lights, environment and fog at the replay; the list doesn't store any state of its own. It stores references to the meshes, models, materials, textures, regions, fonts and layouts recorded in it and doesn't own any of them: one disposed after it was recorded causes a replay to throw, and a material is drawn as it is at each replay. Arrays, boxes and matrices passed to it are copied. It may be recorded at any time, outside a frame too.

```haxe
var guides = new DrawList3d();
guides.drawGrid(40, 1, 0xff404858);
guides.drawAxes(new Matrix4(), 2);
// each frame, inside batch.begin and end:
batch.drawList(guides, identity);
```

```haxe
function new()
final bounds:Aabb3d
var callCount(default, null):Int
function makeEmpty():DrawList3d
function drawMesh(mesh:GpuMesh3d, material:Material3d, transform:Matrix4, ?skinning:Array<Matrix4>, ?morphWeights:Array<Float>, ?tint:Int, ?state:MeshState3d):Void
function drawMeshInstanced(mesh:GpuMesh3d, material:Material3d, transforms:Array<Matrix4>, ?colors:Array<Int>, ?transform:Matrix4, ?firstInstanceIndex:Int = 0, ?instanceCount:Int):Void
function drawModel(model:GpuModel, transform:Matrix4, ?boneMatrices:Array<Matrix4>, ?tint:Int, ?state:MeshState3d):Void
function drawLine(x0:Float, y0:Float, z0:Float, x1:Float, y1:Float, z1:Float, color:Int):Void
function drawLines(positions:Array<Float>, color:Int, ?colors:Array<Int>, ?width:Float = 1., ?strip:Bool = false, ?transform:Matrix4):Void
function strokeBox(bounds:Aabb3d, color:Int):Void
function strokeSphere(x:Float, y:Float, z:Float, radius:Float, color:Int):Void
function drawGrid(lineCount:Int, spacing:Float, color:Int):Void
function drawAxes(transform:Matrix4, length:Float):Void
function drawBillboard(region:TextureRegion2d, x:Float, y:Float, z:Float, width:Float, height:Float, ?tint:Int = 0xffffffff, ?rotation:Float = 0.):Void
function drawPoints(positions:Array<Float>, color:Int, ?colors:Array<Int>, ?texture:Texture2d, ?transform:Matrix4):Void
function drawTriangles(texture:Null<Texture2d>, positions:Array<Float>, ?texCoords:Array<Float>, ?colors:Array<Int>, ?indices:Array<Int>, ?normals:Array<Float>, ?transform:Matrix4):Void
function drawPolyline(points:Array<Float>, thickness:Float, color:Int, ?transform:Matrix4):Void
function fillTriangle(x0:Float, y0:Float, x1:Float, y1:Float, x2:Float, y2:Float, color:Int, ?transform:Matrix4):Void
function fillRectangle(x:Float, y:Float, width:Float, height:Float, color:Int, ?transform:Matrix4):Void
function strokeRectangle(x:Float, y:Float, width:Float, height:Float, thickness:Float, color:Int, ?transform:Matrix4):Void
function fillRoundedRectangle(x:Float, y:Float, width:Float, height:Float, radius:Float, color:Int, ?transform:Matrix4):Void
function strokeRoundedRectangle(x:Float, y:Float, width:Float, height:Float, radius:Float, thickness:Float, color:Int, ?transform:Matrix4):Void
function fillCircle(x:Float, y:Float, radius:Float, color:Int, ?transform:Matrix4):Void
function strokeCircle(x:Float, y:Float, radius:Float, thickness:Float, color:Int, ?transform:Matrix4):Void
function fillEllipse(x:Float, y:Float, radiusX:Float, radiusY:Float, color:Int, ?transform:Matrix4):Void
function strokeEllipse(x:Float, y:Float, radiusX:Float, radiusY:Float, thickness:Float, color:Int, ?transform:Matrix4):Void
function fillPolygon(points:Array<Float>, color:Int, ?transform:Matrix4):Bool
function strokePolygon(points:Array<Float>, thickness:Float, color:Int, ?transform:Matrix4):Void
function drawSprite(region:TextureRegion2d, x:Float, y:Float, ?rotation:Float = 0., ?scaleX:Float = 1., ?scaleY:Float = 1., ?tint:Int = 0xffffffff, ?flipX:Bool = false, ?flipY:Bool = false, ?originX:Float, ?originY:Float, ?transform:Matrix4):Void
function drawTextureRegion(texture:Texture2d, regionX:Float, regionY:Float, regionWidth:Float, regionHeight:Float, x:Float, y:Float, width:Float, height:Float, ?rotation:Float = 0., ?originX:Float = 0., ?originY:Float = 0., ?tint:Int = 0xffffffff, ?transform:Matrix4):Void
function drawText(font:GpuFont, text:String, x:Float, y:Float, ?color:Int = 0xffffffff, ?size:Float, ?letterSpacing:Float = 0., ?kerned:Bool = true, ?transform:Matrix4):Void
function drawTextLayout(layout:TextLayout, x:Float, y:Float, ?color:Int = 0xffffffff, ?transform:Matrix4):Void
```

- `new`: Creates an empty list.
- `bounds`: Gets the box around what it contains, in its own units: empty when it doesn't contain anything. A model counts by its box at rest, posed by the bones passed; a billboard by the sphere it can turn in; text as it is measured when recorded.
- `callCount`: Gets the number of calls recorded.
- `makeEmpty`: Removes every call, to record again.
  - returns: This list.
- `drawMesh`: Records a mesh with a material, placed by a transform.
  - `mesh`: The mesh, retained.
  - `material`: The material, retained, drawn as it is at each replay.
  - `transform`: The mesh's place in the list's units, copied.
  - `skinning`: Optional. Its skin's matrices (`Skin3d.computeSkinning`), copied, for a mesh with joints; the mesh is drawn unskinned when omitted.
  - `morphWeights`: Optional. How much of each of its morph targets is added, copied, by target; the mesh isn't morphed when omitted.
  - `tint`: Optional. A color, 0xAARRGGBB, multiplying the material's `baseColor` for this draw alone; white when omitted.
  - `state`: Optional. State this draw uses in place of the material's (`MeshState3d`), copied; the material's when omitted.
- `drawMeshInstanced`: Records a mesh many times with one material, each copy placed by its own transform and tinted by its own color, in one GPU draw.
  - `mesh`: The mesh, retained.
  - `material`: The material, retained, drawn as it is at each replay.
  - `transforms`: Each copy's place in the list's units, copied.
  - `colors`: Optional. Each copy's color, 0xAARRGGBB, multiplying its base color, copied, indexed as `transforms`; white when omitted.
  - `transform`: Optional. The parent all the copies are placed in, in the list's units, copied; identity when omitted.
  - `firstInstanceIndex`: Optional. The index in `transforms` of the first copy recorded; defaults to 0.
  - `instanceCount`: Optional. How many copies are recorded from it; every one to the end of `transforms` when omitted. 0 doesn't draw anything.
  - throws `String`: Copies past the end of `transforms`.

  A shader for it reads each copy's transform as `instanceModel` and its color as `instanceColor`; the default shader reads both. A mesh's joints are ignored here.
- `drawModel`: Records a model: each of its meshes with its material, placed by a transform, each skinned mesh posed by its skin.
  - `model`: The model, retained.
  - `transform`: The model's place in the list's units, copied.
  - `boneMatrices`: Optional. Each of its skeleton's bones' place in the model (`Skeleton3d.computeWorld`), copied; the rest pose when omitted. Ignored for a model without a skeleton.
  - `tint`: Optional. A color, 0xAARRGGBB, multiplying each material's `baseColor` for this draw alone; white when omitted.
  - `state`: Optional. State every mesh of this draw uses in place of its material's (`MeshState3d`), copied; each material's when omitted.
- `drawLine`: Records a line between two points, one pixel wide.
  - `x0`: The start's x.
  - `y0`: The start's y.
  - `z0`: The start's z.
  - `x1`: The end's x.
  - `y1`: The end's y.
  - `z1`: The end's z.
  - `color`: The color.
- `drawLines`: Records lines through positions, as segments two by two or as one strip, of a width in pixels.
  - `positions`: The positions, x, y and z each, copied.
  - `color`: The color of lines without colors of their own.
  - `colors`: Optional. Each position's color, 0xAARRGGBB, blended along each line; `color` everywhere when omitted.
  - `width`: Optional. The width, in framebuffer pixels, whatever the transform; defaults to 1.
  - `strip`: Optional. Whether the positions are one line through them all, rather than a segment each two; defaults to false.
  - `transform`: Optional. What the positions are moved by, in the list's units, copied; identity when omitted.

  A line wider than a pixel is a quad generated in the vertex stage, facing the screen, the same on every graphics adapter.
- `strokeBox`: Records a box's twelve edges.
  - `bounds`: The box, in the list's units; copied.
  - `color`: The color.
- `strokeSphere`: Records a sphere as three circles about its center, one square to each axis.
  - `x`: The center's x.
  - `y`: The center's y.
  - `z`: The center's z.
  - `radius`: The radius.
  - `color`: The color.
- `drawGrid`: Records a grid of lines on the ground (y 0), centered on the origin.
  - `lineCount`: The number of lines each way.
  - `spacing`: The distance between two lines.
  - `color`: The color.
- `drawAxes`: Records a transform's axes from its origin: x red, y green, z blue.
  - `transform`: The transform, as a mesh would be placed by it, in the list's units; copied.
  - `length`: Each axis' length, before the transform's scale.
- `drawBillboard`: Records a texture's region facing the camera, upright with the camera's up and turned about its center, its center at a point.
  - `region`: The region of the texture, retained.
  - `x`: The center's x.
  - `y`: The center's y.
  - `z`: The center's z.
  - `width`: The width, in the list's units.
  - `height`: The height, in the list's units.
  - `tint`: Optional. The color its texels are multiplied by; defaults to white.
  - `rotation`: Optional. Its turn in the screen's plane, in radians, clockwise; defaults to 0.
- `drawPoints`: Records positions as points, drawn at the replaying batch's `pointSize`, unlit.
  - `positions`: The points' positions, x, y and z each, in the list's units; copied.
  - `color`: The color of points without one of their own.
  - `colors`: Optional. Each point's own color, 0xAARRGGBB; `color` for every point when omitted.
  - `texture`: Optional. The texture across each square, retained; white when omitted.
  - `transform`: Optional. What the positions are moved by, in the list's units, copied; identity when omitted.
- `drawTriangles`: Records triangles as provided, in the list's units: textured, colored by vertex, or both, unlit, for what doesn't have a mesh.
  - `texture`: The texture, or null for white.
  - `positions`: The vertices' positions, x, y and z each.
  - `texCoords`: Optional. The texture coordinates, u and v each; 0, 0 for every vertex when omitted.
  - `colors`: Optional. Each vertex's color, 0xAARRGGBB; white when omitted.
  - `indices`: Optional. Three a triangle, indexing the vertices; when omitted, the vertices are the triangles in order.
  - `normals`: Optional. Each vertex's normal, x, y and z, for an application's own shader; 0, 0, 1 for every vertex when omitted.
  - `transform`: Optional. What the positions and normals are moved by, in the list's units, copied; identity when omitted.

  The arrays are copied, so they may be reused.
- `drawPolyline`: Records lines through points in a plane, one after another, joined at each point with a miter, or a bevel where the miter would reach past twice the thickness, as `Batch3d.drawPolyline` draws them; two points are one line, its ends square, cut at the points.
  - `points`: The points, x and y each, in the plane's units, copied; fewer than two doesn't draw anything.
  - `thickness`: The width, in the plane's units.
  - `color`: The color.
  - `transform`: Optional. The plane it is drawn in, in the list's units, copied; identity when omitted.
- `fillTriangle`: Records a filled triangle in a plane.
  - `x0`: The first corner, across.
  - `y0`: The first corner, down.
  - `x1`: The second corner, across.
  - `y1`: The second corner, down.
  - `x2`: The third corner, across.
  - `y2`: The third corner, down.
  - `color`: The color.
  - `transform`: Optional. The plane it is drawn in, in the list's units, copied; identity when omitted.
- `fillRectangle`: Records a filled rectangle in a plane.
  - `x`: The left edge.
  - `y`: The top edge.
  - `width`: The width.
  - `height`: The height.
  - `color`: The color.
  - `transform`: Optional. The plane it is drawn in, in the list's units, copied; identity when omitted.
- `strokeRectangle`: Records a rectangle's outline in a plane.
  - `x`: The left edge.
  - `y`: The top edge.
  - `width`: The width.
  - `height`: The height.
  - `thickness`: The outline's width, centered on the edges.
  - `color`: The color.
  - `transform`: Optional. The plane it is drawn in, in the list's units, copied; identity when omitted.
- `fillRoundedRectangle`: Records a filled rectangle with rounded corners in a plane.
  - `x`: The left edge.
  - `y`: The top edge.
  - `width`: The width.
  - `height`: The height.
  - `radius`: The corners' radius, clamped to half the shorter side.
  - `color`: The color.
  - `transform`: Optional. The plane it is drawn in, in the list's units, copied; identity when omitted.
- `strokeRoundedRectangle`: Records the outline of a rectangle with rounded corners in a plane.
  - `x`: The left edge.
  - `y`: The top edge.
  - `width`: The width.
  - `height`: The height.
  - `radius`: The corners' radius, clamped to half the shorter side.
  - `thickness`: The outline's width, centered on the edges.
  - `color`: The color.
  - `transform`: Optional. The plane it is drawn in, in the list's units, copied; identity when omitted.
- `fillCircle`: Records a filled circle in a plane.
  - `x`: The center, across.
  - `y`: The center, down.
  - `radius`: The radius.
  - `color`: The color.
  - `transform`: Optional. The plane it is drawn in, in the list's units, copied; identity when omitted.
- `strokeCircle`: Records a circle's outline in a plane.
  - `x`: The center, across.
  - `y`: The center, down.
  - `radius`: The radius.
  - `thickness`: The outline's width, centered on the circle.
  - `color`: The color.
  - `transform`: Optional. The plane it is drawn in, in the list's units, copied; identity when omitted.
- `fillEllipse`: Records a filled ellipse in a plane, its axes across and down.
  - `x`: The center, across.
  - `y`: The center, down.
  - `radiusX`: The radius across.
  - `radiusY`: The radius down.
  - `color`: The color.
  - `transform`: Optional. The plane it is drawn in, in the list's units, copied; identity when omitted.
- `strokeEllipse`: Records an ellipse's outline in a plane.
  - `x`: The center, across.
  - `y`: The center, down.
  - `radiusX`: The radius across.
  - `radiusY`: The radius down.
  - `thickness`: The outline's width, centered on the ellipse.
  - `color`: The color.
  - `transform`: Optional. The plane it is drawn in, in the list's units, copied; identity when omitted.
- `fillPolygon`: Records a filled polygon in a plane, convex or not, whose edges don't cross.
  - `points`: The corners in order, x and y each, either way round, copied; fewer than three doesn't draw anything.
  - `color`: The color.
  - `transform`: Optional. The plane it is drawn in, in the list's units, copied; identity when omitted.
  - returns: False when its edges cross, and the polygon isn't recorded.
- `strokePolygon`: Records a polygon's outline in a plane: lines through its corners and back to the first, joined as `drawPolyline` joins them.
  - `points`: The corners in order, x and y each, copied; fewer than two doesn't draw anything.
  - `thickness`: The outline's width, centered on the edges.
  - `color`: The color.
  - `transform`: Optional. The plane it is drawn in, in the list's units, copied; identity when omitted.
- `drawSprite`: Records a texture's region in a plane, turned and scaled about its origin, as `Batch3d.drawSprite` draws it.
  - `region`: The region of the texture, retained.
  - `x`: Where the origin is placed, across.
  - `y`: Where the origin is placed, down the texture.
  - `rotation`: Optional. The turn about the origin, in radians, from x toward y; defaults to 0.
  - `scaleX`: Optional. The scale across; defaults to 1, a unit a texel.
  - `scaleY`: Optional. The scale down; defaults to 1.
  - `tint`: Optional. The color its texels are multiplied by; defaults to white.
  - `flipX`: Optional. Whether it is mirrored across about its origin, after its scale; defaults to false.
  - `flipY`: Optional. Whether it is mirrored down about its origin, after its scale; defaults to false.
  - `originX`: Optional. The point it turns about and is placed by, in texels from the region's left; the region's `originX` when omitted.
  - `originY`: Optional. That point, in texels from the region's top; the region's `originY` when omitted.
  - `transform`: Optional. The plane it is drawn in, in the list's units, copied; identity when omitted.
- `drawTextureRegion`: Records a rectangle of a texture drawn into a rectangle in a plane, as `Batch3d.drawTextureRegion` draws it.
  - `texture`: The texture, retained.
  - `regionX`: The part's left edge, in texels from the texture's left.
  - `regionY`: The part's top edge, in texels from the texture's top.
  - `regionWidth`: The part's width, in texels; negative mirrors it across.
  - `regionHeight`: The part's height, in texels; negative mirrors it down.
  - `x`: Where the origin is placed, across.
  - `y`: Where the origin is placed, down the texture.
  - `width`: The width it is drawn at.
  - `height`: The height it is drawn at.
  - `rotation`: Optional. The turn about the origin, in radians, from x toward y; defaults to 0.
  - `originX`: Optional. The point it turns about and is placed by, from the drawn rectangle's left; defaults to 0.
  - `originY`: Optional. That point, from the drawn rectangle's top; defaults to 0.
  - `tint`: Optional. The color its texels are multiplied by; defaults to white.
  - `transform`: Optional. The plane it is drawn in, in the list's units, copied; identity when omitted.
- `drawText`: Records text in a font in a plane, as `Batch3d.drawText` draws it.
  - `font`: The font, retained.
  - `text`: The text; a character the font lacks is drawn as the font's stand-in, as `GpuFont` specifies.
  - `x`: The left edge.
  - `y`: The top of the first line, lines following down the texture.
  - `color`: Optional. The color; defaults to white.
  - `size`: Optional. The size, as the font's size is measured; the font's own when omitted.
  - `letterSpacing`: Optional. Space added after each character; defaults to 0.
  - `kerned`: Optional. Whether pairs of characters are kerned as the font specifies them; defaults to true.
  - `transform`: Optional. The plane it is drawn in, in the list's units, copied; identity when omitted.
- `drawTextLayout`: Records laid-out text in a plane, as `Batch3d.drawTextLayout` draws it; the layout is retained, and drawn as it is at each replay.
  - `layout`: The layout, retained.
  - `x`: The left edge of the layout's box, in which its lines are aligned: the box is `maxWidth` wide, or as wide as its widest line when `maxWidth` is 0.
  - `y`: The top of the first line.
  - `color`: Optional. The color; defaults to white.
  - `transform`: Optional. The plane it is drawn in, in the list's units, copied; identity when omitted.
