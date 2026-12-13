# DrawList2d

[Back to the library](README.md)

*class* in [`libs/render/src/helix/render/DrawList2d.hx`](../src/helix/render/DrawList2d.hx), `import helix.render.DrawList2d;`
Types of other libraries it names: [`import helix.geometry.Aabb2d;`](../../geometry/api/Aabb2d.md).


Represents 2D drawing recorded once and replayed by a `Batch2d` as often as required (`Batch2d.drawList`), under a transform: a HUD panel, a level's static decoration, a shape built of many calls.

An application records into it with the calls `Batch2d` draws with, named alike, in the list's own units; `makeEmpty` empties it to record again. A replay draws the calls in the order recorded, batched as `Batch2d` batches them, with the batch's `blend`, `shaderValues` and `customData` at the replay; the list doesn't store any state of its own. It stores references to the textures, regions, fonts and layouts recorded in it and doesn't own any of them: a texture disposed after it was recorded causes a replay to throw, and a layout is drawn as it is at each replay. Point and vertex arrays are copied. It may be recorded at any time, outside a frame too, as it doesn't draw anything itself.

```haxe
var panel = new DrawList2d();
panel.fillRoundedRectangle(0, 0, 220, 64, 8, 0xc0101828);
panel.strokeRoundedRectangle(0, 0, 220, 64, 8, 2, 0xff4080c0);
panel.drawText(font, "Cargo", 12, 10);
// each frame:
batch.drawList(panel, Matrix3.fromTranslation(16, 16, place));
```

```haxe
function new()
final bounds:Aabb2d
var callCount(default, null):Int
function makeEmpty():DrawList2d
function drawTexture(texture:Texture2d, x:Float, y:Float, ?tint:Int = 0xffffffff):Void
function drawTextureRegion(texture:Texture2d, regionX:Float, regionY:Float, regionWidth:Float, regionHeight:Float, x:Float, y:Float, width:Float, height:Float, ?rotation:Float = 0., ?originX:Float = 0., ?originY:Float = 0., ?tint:Int = 0xffffffff):Void
function drawSprite(region:TextureRegion2d, x:Float, y:Float, ?rotation:Float = 0., ?scaleX:Float = 1., ?scaleY:Float = 1., ?tint:Int = 0xffffffff, ?flipX:Bool = false, ?flipY:Bool = false, ?originX:Float, ?originY:Float):Void
function drawLine(x0:Float, y0:Float, x1:Float, y1:Float, thickness:Float, color:Int):Void
function drawPolyline(points:Array<Float>, thickness:Float, color:Int):Void
function fillTriangle(x0:Float, y0:Float, x1:Float, y1:Float, x2:Float, y2:Float, color:Int):Void
function fillRectangle(x:Float, y:Float, width:Float, height:Float, color:Int):Void
function strokeRectangle(x:Float, y:Float, width:Float, height:Float, thickness:Float, color:Int):Void
function fillRoundedRectangle(x:Float, y:Float, width:Float, height:Float, radius:Float, color:Int):Void
function strokeRoundedRectangle(x:Float, y:Float, width:Float, height:Float, radius:Float, thickness:Float, color:Int):Void
function fillCircle(x:Float, y:Float, radius:Float, color:Int):Void
function strokeCircle(x:Float, y:Float, radius:Float, thickness:Float, color:Int):Void
function fillEllipse(x:Float, y:Float, radiusX:Float, radiusY:Float, color:Int):Void
function strokeEllipse(x:Float, y:Float, radiusX:Float, radiusY:Float, thickness:Float, color:Int):Void
function fillPolygon(points:Array<Float>, color:Int):Bool
function strokePolygon(points:Array<Float>, thickness:Float, color:Int):Void
function drawTriangles(texture:Null<Texture2d>, positions:Array<Float>, ?texCoords:Array<Float>, ?colors:Array<Int>, ?indices:Array<Int>):Void
function drawText(font:GpuFont, text:String, x:Float, y:Float, ?color:Int = 0xffffffff, ?size:Float, ?letterSpacing:Float = 0., ?kerned:Bool = true):Void
function drawTextLayout(layout:TextLayout, x:Float, y:Float, ?color:Int = 0xffffffff):Void
```

- `new`: Creates an empty list.
- `bounds`: Gets the box around what it contains, in its own units: empty when it doesn't contain anything. Text is measured as it is recorded.
- `callCount`: Gets the number of calls recorded.
- `makeEmpty`: Removes every call, to record again.
  - returns: This list.
- `drawTexture`: Records a whole texture at its size, its top left at a point.
  - `texture`: The texture.
  - `x`: The left edge.
  - `y`: The top edge.
  - `tint`: Optional. The color its texels are multiplied by; defaults to white.
- `drawTextureRegion`: Records a rectangle of a texture drawn into a rectangle, turned about an origin, as `Batch2d.drawTextureRegion` draws it.
  - `texture`: The texture.
  - `regionX`: The part's left edge, in texels from the texture's left.
  - `regionY`: The part's top edge, in texels from the texture's top.
  - `regionWidth`: The part's width, in texels; negative mirrors it left to right.
  - `regionHeight`: The part's height, in texels; negative mirrors it top to bottom.
  - `x`: Where the origin is placed, across.
  - `y`: Where the origin is placed, down.
  - `width`: The width it is drawn at, in the list's units.
  - `height`: The height it is drawn at, in the list's units.
  - `rotation`: Optional. The turn about the origin, in radians; defaults to 0.
  - `originX`: Optional. The point it turns about and is placed by, in the list's units from the drawn rectangle's left; defaults to 0.
  - `originY`: Optional. That point, in the list's units from the drawn rectangle's top; defaults to 0.
  - `tint`: Optional. The color its texels are multiplied by; defaults to white.
- `drawSprite`: Records a texture's region, turned and scaled about its origin, the origin at a point.
  - `region`: The region of the texture.
  - `x`: Where the origin is placed, across.
  - `y`: Where the origin is placed, down.
  - `rotation`: Optional. The turn about the origin, in radians; defaults to 0.
  - `scaleX`: Optional. The scale across; defaults to 1, the region's size in texels.
  - `scaleY`: Optional. The scale down; defaults to 1.
  - `tint`: Optional. The color its texels are multiplied by; defaults to white.
  - `flipX`: Optional. Whether it is mirrored left to right about its origin, after its scale; defaults to false.
  - `flipY`: Optional. Whether it is mirrored top to bottom about its origin, after its scale; defaults to false.
  - `originX`: Optional. The point it turns about and is placed by, in texels from the region's left; the region's `originX` when omitted.
  - `originY`: Optional. That point, in texels from the region's top; the region's `originY` when omitted.

  A negative scale flips the sprite about its origin: -1 across mirrors it left to right. `flipX` and `flipY` flip it the same way again, so they mirror a sprite whatever its scale: true with a scale of -1 draws it unflipped.
- `drawLine`: Records a line between two points.
  - `x0`: The start, across.
  - `y0`: The start, down.
  - `x1`: The end, across.
  - `y1`: The end, down.
  - `thickness`: The width, in the list's units; its ends are square, cut at the points.
  - `color`: The color.
- `drawPolyline`: Records lines through points, one after another, joined at each point with a miter, or a bevel where the miter would reach past twice the thickness.
  - `points`: The points, x and y each; fewer than two doesn't draw anything.
  - `thickness`: The width, in the list's units.
  - `color`: The color.
- `fillTriangle`: Records a filled triangle.
  - `x0`: The first corner, across.
  - `y0`: The first corner, down.
  - `x1`: The second corner, across.
  - `y1`: The second corner, down.
  - `x2`: The third corner, across.
  - `y2`: The third corner, down.
  - `color`: The color.
- `fillRectangle`: Records a filled rectangle.
  - `x`: The left edge.
  - `y`: The top edge.
  - `width`: The width.
  - `height`: The height.
  - `color`: The color.
- `strokeRectangle`: Records a rectangle's outline.
  - `x`: The left edge.
  - `y`: The top edge.
  - `width`: The width.
  - `height`: The height.
  - `thickness`: The outline's width, centered on the edges.
  - `color`: The color.
- `fillRoundedRectangle`: Records a filled rectangle with rounded corners.
  - `x`: The left edge.
  - `y`: The top edge.
  - `width`: The width.
  - `height`: The height.
  - `radius`: The corners' radius, clamped to half the shorter side.
  - `color`: The color.
- `strokeRoundedRectangle`: Records the outline of a rectangle with rounded corners.
  - `x`: The left edge.
  - `y`: The top edge.
  - `width`: The width.
  - `height`: The height.
  - `radius`: The corners' radius, clamped to half the shorter side.
  - `thickness`: The outline's width, centered on the edges.
  - `color`: The color.
- `fillCircle`: Records a filled circle.
  - `x`: The center, across.
  - `y`: The center, down.
  - `radius`: The radius.
  - `color`: The color.
- `strokeCircle`: Records a circle's outline.
  - `x`: The center, across.
  - `y`: The center, down.
  - `radius`: The radius.
  - `thickness`: The outline's width, centered on the circle.
  - `color`: The color.
- `fillEllipse`: Records a filled ellipse whose axes lie across and down.
  - `x`: The center, across.
  - `y`: The center, down.
  - `radiusX`: The radius across.
  - `radiusY`: The radius down.
  - `color`: The color.
- `strokeEllipse`: Records an ellipse's outline.
  - `x`: The center, across.
  - `y`: The center, down.
  - `radiusX`: The radius across.
  - `radiusY`: The radius down.
  - `thickness`: The outline's width, centered on the ellipse.
  - `color`: The color.
- `fillPolygon`: Records a filled polygon, convex or not, whose edges don't cross.
  - `points`: The corners in order, x and y each, either way round; fewer than three doesn't draw anything.
  - `color`: The color.
  - returns: False when its edges cross, and the polygon isn't recorded.
- `strokePolygon`: Records a polygon's outline: lines through its corners and back to the first, joined as `drawPolyline` joins them.
  - `points`: The corners in order, x and y each; fewer than two doesn't draw anything.
  - `thickness`: The outline's width, centered on the edges.
  - `color`: The color.
- `drawTriangles`: Records triangles as provided: textured, colored by vertex, or both, for what the shapes here don't produce.
  - `texture`: The texture, or null for white.
  - `positions`: The vertices' positions, x and y each.
  - `texCoords`: Optional. The texture coordinates, u and v each, 0 to 1 across the texture; 0, 0 for every vertex when omitted.
  - `colors`: Optional. Each vertex's color, 0xAARRGGBB; white when omitted.
  - `indices`: Optional. Three a triangle, indexing the vertices; when omitted, the vertices are the triangles in order.

  The arrays are copied, so they may be reused.
- `drawText`: Records text in a font, line by line at each line break, left-aligned, its first line's top at a point.
  - `font`: The font.
  - `text`: The text; a character the font lacks is drawn as the font's stand-in, as `GpuFont` specifies.
  - `x`: The left edge.
  - `y`: The top of the first line: its ascent above the baseline.
  - `color`: Optional. The color; defaults to white.
  - `size`: Optional. The size, in the list's units, as the font's size is measured; the font's own when omitted.
  - `letterSpacing`: Optional. Space added after each character, in the list's units; defaults to 0.
  - `kerned`: Optional. Whether pairs of characters are kerned as the font specifies them; defaults to true. raylib's `DrawTextEx` doesn't kern.

  A distance-field font stays sharp at any size; another is scaled from its atlas. Pairs of characters are kerned as the font specifies them, unless `kerned` is false.
- `drawTextLayout`: Records laid-out text, wrapped and aligned as its layout specifies, the layout's top left at a point.
  - `layout`: The layout.
  - `x`: The left edge of the layout's box, in which its lines are aligned: the box is `maxWidth` wide, or as wide as its widest line when `maxWidth` is 0.
  - `y`: The top of the first line.
  - `color`: Optional. The color; defaults to white.

  The layout is retained, not copied: it is drawn as it is at each replay.
