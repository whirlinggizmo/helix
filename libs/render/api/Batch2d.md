# Batch2d

[Back to the library](README.md)

*class* in [`libs/render/src/helix/render/Batch2d.hx`](../src/helix/render/Batch2d.hx), `import helix.render.Batch2d;`
Types of other libraries it names: [`import helix.geometry.Camera2d;`](../../geometry/api/Camera2d.md), [`import helix.math.Matrix3;`](../../math/api/Matrix3.md), [`import helix.platform.Blend;`](../../platform/api/Blend.md), [`import helix.services.shaders.Shader;`](../../services/api/Shader.md), [`import helix.services.shaders.ShaderOptions;`](../../services/api/ShaderOptions.md), [`import helix.services.shaders.ShaderValues;`](../../services/api/ShaderValues.md).


Provides 2D drawing: sprites, shapes and text, in a camera's world units or the viewport's pixels, through as few GPU draws as their order allows.

An application constructs one over its `Renderer`, and between `Renderer.beginFrame` and `endFrame` draws between `begin` or `beginCamera` and `end`. Units are the viewport's pixels from its top left, y down, after `begin`, or a camera's world units after `beginCamera`. Angles are radians, a positive one turning clockwise on screen. Colors are 0xAARRGGBB, blended by their alpha.

Colors and texels are sRGB values. Into an RGBA8 target or the screen they are drawn as they are stored: a tint multiplies them, and blending mixes them, as sRGB values, which is what 2D art is drawn expecting. Into an RGBA16F target, which stores linear light, they are decoded to linear as they are drawn, so they blend with the 3D drawn there and appear as they would on the screen once the target is encoded. Colors aren't tone mapped. An application's own shader (`shaderValues`) receives them as stored either way.

**Draw state.** `transform`, `blend`, `shaderValues` and `customData` are read as each draw is issued, and retained across `begin`s and frames, as raylib's rlgl state is: a value set remains until the application sets another, and `resetState` restores all four.

**Order and batching.** Draws are drawn in the order they are called; they aren't sorted, so what is drawn later is on top. Consecutive draws become one GPU draw while they share a texture, the shader values without a write to them between, a blend mode, the renderer's clip, and a kind. A quad of one color is one kind: a texture, a sprite, a glyph or a filled rectangle, stored as one record and drawn as an instance of one quad. Every other draw is the other kind, composed of triangles: lines, outlines, the other shapes and `drawTriangles`. While `shaderValues` is set, every draw is composed of triangles. A draw that differs in one of them starts the next GPU draw, and so do assigning `blend` or `shaderValues`, `Renderer.applyScissor`, and `end`. `transform` and `customData` don't split a GPU draw: they are written into the records and vertices as each draw is issued. Sprites, shapes and text of every kind of font are drawn by one fragment stage, so only their textures and kinds part them: shapes are drawn from `shapeRegion`, the batch's own white texture until set, so a white texel on a sheet (`Texture2d.writeWhiteTexel`) or a font's atlas allows its sprites or its text and the filled rectangles between them to be one GPU draw.

**Culling.** With `culling` on, read at each draw, a draw wholly outside the view is skipped: the box of a quad's corners (a turned sprite's turned) moved by `transform`, or a shape's or a text's lines' box so moved, against the camera's visible rectangle (`Camera2d.computeBounds`) or the viewport. `drawTriangles`, and every draw while `shaderValues` is set, aren't culled, as their vertices may be moved where the batch can't determine.

**An application's shader** (`shaderValues`) is compiled by `compileShader` (a fragment stage over the batch's vertex stage) or `compileShaderStages`. The batch populates, by name, what it declares. Both batches populate the same names, so one shader serves `Batch2d` and `Batch3d` alike (raylib's `LoadShader`, through `Batch3d.makeShaderExpr` and `Shader.withNames`); for a 2D draw they are:

| Name | Type | What | |---|---|---| | `vertexPosition` | vec3 | The vertex, in the batch's units, moved by `transform`; z 0. | | `vertexTexCoord` | vec2 | The texture coordinates, 0 to 1 across the texture, v down. | | `vertexColor` | vec4 | The vertex's color times the tint, 0 to 1, as stored. | | `vertexCustomData` | vec4 | `customData` as the draw was issued: its red, green, blue and alpha bytes, each 0 to 1. | | `vertexNormal` | vec3 | 0, 0, 1. | | `vertexCorner`, `vertexLineEnd` | vec2, vec3 | 0: the batch generates its lines and shapes as triangles itself. | | `baseColorTexture` | sampler2D | The sprite's texture, the font's atlas, the draw's texture, or `shapeRegion`'s for shapes. | | `fontKind` | int | The kind (helix-services' `FontKind`) of the font whose atlas the draw reads: 0 Coverage, 1 Bitmap, 2 Distance; 0 for any other texture. | | `model`, `normalMatrix` | mat4 | Identity: the batch moves the vertices itself. | | `modelViewProjection` | mat4 | The view's `viewProjection`. | | `baseColor` | vec4 | White: a 2D draw doesn't have a material. | | `clipPlanes`, `clipPlaneCount` | vec4[4], int | None: 0. | | `pointSize`, `pointSizeAttenuated` | float, int | 1 and 0. |

With them the view's names (`View3d`: `viewProjection`, `linearTarget` and the rest), shared through `#include <helix/render/shaders/view.glsl>` or written per draw when declared alone. A name the application writes on its values is overwritten by the batch's. A name `Shader.withNames` maps is populated exactly as the same name declared in the GLSL, and the batch shares the `View` block with each draw itself, so the application doesn't set `ShaderValues.scene` (`Batch3d` explains how). Colors are passed as stored and what the shader writes isn't encoded after it, so it works in the space it chooses; `#include <helix/render/shaders/color.glsl>` provides the conversions (`View3d` lists them). The batch's vertex stage passes `texCoord` (vec2), `color` (vec4), `customData` (vec4), `normal` (vec3) and `worldPosition` (vec3), read by name in a fragment stage, as `Batch3d`'s does.

```glsl
// flash.frag: the sprite's texel and tint, and a flash the application sets
#version 300 es
precision highp float;
in vec2 texCoord;
in vec4 color;
uniform sampler2D baseColorTexture;
uniform vec4 flashColor;
uniform float flash;
out vec4 fragColor;
void main() {
	vec4 texel = texture(baseColorTexture, texCoord) * color;
	fragColor = vec4(mix(texel.rgb, flashColor.rgb, flash), texel.a);
}
```

```haxe
var flashShader = Batch2d.compileShader("flash.frag");
var flash = new ShaderValues(flashShader);
flash.writeColor(flashShader.getUniform("flashColor"), 0xffffffff);
// each frame:
flash.writeFloat(flashShader.getUniform("flash"), hit ? 1 : 0);
batch.shaderValues = flash;
batch.drawSprite(enemy, x, y);
batch.shaderValues = null;
```

Lines, outlines and shapes are composed of triangles, as many as maintain a curve's edge within a quarter of a pixel where it is drawn. A thickness is in the batch's units, centered on the edge or the line.

```haxe
var batch = new Batch2d(renderer);
// each frame, between Renderer.beginFrame and endFrame:
batch.beginCamera(camera);
batch.drawSprite(player, x, y, angle); // turned about the region's origin
batch.fillCircle(coinX, coinY, 6, 0xffffd700);
batch.end();
batch.begin(); // the HUD, in pixels
batch.drawText(font, 'Score $score', 8, 8);
batch.end();
```

```haxe
function new(renderer:Renderer)
static macro function compileShader(fragment:String, ?options:haxe.macro.Expr.ExprOf<ShaderOptions>):haxe.macro.Expr.ExprOf<Shader>
static macro function compileShaderStages(vertex:String, fragment:String, ?options:haxe.macro.Expr.ExprOf<ShaderOptions>):haxe.macro.Expr.ExprOf<Shader>
final transform:Matrix3
var blend(default, set):Blend
var shaderValues(default, set):Null<ShaderValues>
var shapeRegion(default, set):Null<TextureRegion2d>
var culling:Bool
var customData:Int
var open(default, null):Bool
function resetState():Void
function begin():Void
function beginCamera(camera:Camera2d):Void
function end():Void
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
function drawList(list:DrawList2d, ?placement:Matrix3):Void
```

- `new`: Creates a batch over a renderer, with its default shader: textured and colored triangles, the texel times the color, which draw sprites, shapes and text.
  - `renderer`: The renderer it records into.
- `compileShader`: Compiles a fragment stage over the batch's vertex stage, for a `Batch2d`'s draws (`shaderValues`).
  - `fragment`: The fragment stage's file, relative to the file containing the call.
  - `options`: Optional. Defines, includes and a file to watch, as `Shader.compile` accepts them.
  - returns: The shader, for a `ShaderValues` over it.

  It compiles while the application builds, as helix-services' `Shader.compile` compiles one, and returns it as a value in the application: its vertex stage drawn the right way up into a render target whatever it writes (`ShaderOptions.clipScale`) and able to draw one-pixel points (`ShaderOptions.points`), helix-render's includes found (`#include <helix/render/shaders/color.glsl>`). A name the class lists declared with another type stops the build at the call. The fragment stage is GLSL as helix-services' `Shader.compile` accepts it: `#version 300 es` or 330 to 440 (GL's form), or `#version 450` (Vulkan's), the batch's vertex stage provided in the same form; GLSL ES 100 (raylib's) is not accepted, and a layer adapts it first. The vertex stage passes `texCoord` (vec2), `color` (vec4) and `customData` (vec4), read by name.
- `compileShaderStages`: Compiles a vertex and a fragment stage, both the application's, for a `Batch2d`'s draws (`shaderValues`).
  - `vertex`: The vertex stage's file, relative to the file containing the call.
  - `fragment`: The fragment stage's file, relative to the file containing the call.
  - `options`: Optional. Defines, includes and a file to watch.
  - returns: The shader, for a `ShaderValues` over it.

  It compiles while the application builds, as helix-services' `Shader.compile` compiles one, and returns it as a value in the application: its vertex stage drawn the right way up into a render target whatever it writes (`ShaderOptions.clipScale`) and able to draw one-pixel points (`ShaderOptions.points`), helix-render's includes found (`#include <helix/render/shaders/color.glsl>`). A name the class lists declared with another type stops the build at the call. Both stages are GLSL in one form, as helix-services' `Shader.compile` accepts it: `#version 300 es` or 330 to 440, or `#version 450`. The batch generates its lines and shapes as triangles itself, so the vertex stage is only required to place each vertex and write what its fragment stage reads; `#include <helix/render/shaders/batch.glsl>` declares the names and outputs `Batch3d` lists, and its `placeBatchVertex(vertexPosition, vertexLineEnd)` performs both, as for `Batch3d`.
- `transform`: Gets the matrix the following draws are moved by, before the camera: identity until changed.
  It is changed in place (`batch.transform.makeIdentity().appendRotation(turn, batch.transform)`), and read as each draw is issued.
- `blend`: Gets or sets how the following draws are combined with what is under them: `Blend.ALPHA` until set; any factors and operations the platform's `Blend` accepts (multiply, screen, premultiplied alpha).
- `shaderValues`: Gets or sets the application's own shader the following draws are drawn with, as values over it containing its own uniforms and textures, or null for the batch's default: null until set.
  Its shader is compiled by `compileShader` or `compileShaderStages`, and reads the names the class lists. Its values are read as each draw is issued.
- `shapeRegion`: Gets or sets the region shapes, lines and outlines are drawn with: null until set, for the batch's own white texture.
  Shapes read the texel at the region's center alone, so it must be white there: `Texture2d.writeWhiteTexel` creates one on a sheet or an atlas, and its sprites and filled rectangles then share GPU draws, as raylib's `SetShapesTexture` allows them. Assigning it ends the open GPU draw. It is not draw state: `resetState` doesn't change it.
- `culling`: Gets or sets a value indicating whether draws out of view are skipped: true until set; read at each draw.
- `customData`: Gets or sets four bytes each following vertex stores, for an application's shader to read as `customData`: a hit flash's amount, a palette row, a dissolve's threshold, a sprite's own value without a GPU draw of its own. 0xAARRGGBB, read as red, green, blue and alpha each 0 to 1; 0 until set. It is read as each draw is issued and doesn't split a GPU draw; the batch's own shader ignores it.
- `open`: Gets a value indicating whether it is open: from `begin` or `beginCamera` until `end`.
- `resetState`: Restores the draw state to its defaults: `transform` identity, `blend` Alpha, `shaderValues` null, `customData` 0.
  It may be called at any time, open or not. `shapeRegion` and `culling` remain unchanged.
- `begin`: Opens the batch for drawing in the renderer's current pass, in the viewport's pixels from its top left, y down.
  - throws `String`: A frame isn't being recorded, or a batch (this or another) is already open.

  The draw state is retained as the application last set it. `beginCamera` draws in a camera's world units.
- `beginCamera`: Opens the batch for drawing in the renderer's current pass, in a camera's world units.
  - `camera`: The camera, whose view units are the viewport's pixels.
  - throws `String`: A frame isn't being recorded, or a batch (this or another) is already open.

  The camera is read now: changing it after applies at the next `begin` or `beginCamera`. The draw state is retained as the application last set it.
- `end`: Closes the batch, so another can open or the pass can end.
  - throws `String`: The batch isn't open.
- `drawTexture`: Draws a whole texture at its size, its top left at a point.
  - `texture`: The texture.
  - `x`: The left edge.
  - `y`: The top edge.
  - `tint`: Optional. The color its texels are multiplied by; defaults to white.
- `drawTextureRegion`: Draws a rectangle of a texture into a rectangle, turned about an origin, as raylib's `DrawTexturePro` draws it: a region isn't created for it.
  - `texture`: The texture.
  - `regionX`: The part's left edge, in texels from the texture's left.
  - `regionY`: The part's top edge, in texels from the texture's top.
  - `regionWidth`: The part's width, in texels; negative mirrors it left to right.
  - `regionHeight`: The part's height, in texels; negative mirrors it top to bottom.
  - `x`: Where the origin is placed, across.
  - `y`: Where the origin is placed, down.
  - `width`: The width it is drawn at, in the batch's units.
  - `height`: The height it is drawn at, in the batch's units.
  - `rotation`: Optional. The turn about the origin, in radians; defaults to 0.
  - `originX`: Optional. The point it turns about and is placed by, in the batch's units from the drawn rectangle's left; defaults to 0.
  - `originY`: Optional. That point, in the batch's units from the drawn rectangle's top; defaults to 0.
  - `tint`: Optional. The color its texels are multiplied by; defaults to white.

  A negative width or height of the part drawn mirrors it that way.
- `drawSprite`: Draws a texture's region, turned and scaled about its origin, the origin at a point.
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
- `drawLine`: Draws a line between two points.
  - `x0`: The start, across.
  - `y0`: The start, down.
  - `x1`: The end, across.
  - `y1`: The end, down.
  - `thickness`: The width, in the batch's units; its ends are square, cut at the points.
  - `color`: The color.
- `drawPolyline`: Draws lines through points, one after another, joined at each point with a miter, or a bevel where the miter would reach past twice the thickness.
  - `points`: The points, x and y each; fewer than two don't draw anything.
  - `thickness`: The width, in the batch's units.
  - `color`: The color.
- `fillTriangle`: Fills a triangle.
  - `x0`: The first corner, across.
  - `y0`: The first corner, down.
  - `x1`: The second corner, across.
  - `y1`: The second corner, down.
  - `x2`: The third corner, across.
  - `y2`: The third corner, down.
  - `color`: The color.
- `fillRectangle`: Fills a rectangle.
  - `x`: The left edge.
  - `y`: The top edge.
  - `width`: The width.
  - `height`: The height.
  - `color`: The color.
- `strokeRectangle`: Draws a rectangle's outline.
  - `x`: The left edge.
  - `y`: The top edge.
  - `width`: The width.
  - `height`: The height.
  - `thickness`: The outline's width, centered on the edges.
  - `color`: The color.
- `fillRoundedRectangle`: Fills a rectangle with rounded corners.
  - `x`: The left edge.
  - `y`: The top edge.
  - `width`: The width.
  - `height`: The height.
  - `radius`: The corners' radius, clamped to half the shorter side.
  - `color`: The color.
- `strokeRoundedRectangle`: Draws the outline of a rectangle with rounded corners.
  - `x`: The left edge.
  - `y`: The top edge.
  - `width`: The width.
  - `height`: The height.
  - `radius`: The corners' radius, clamped to half the shorter side.
  - `thickness`: The outline's width, centered on the edges.
  - `color`: The color.
- `fillCircle`: Fills a circle.
  - `x`: The center, across.
  - `y`: The center, down.
  - `radius`: The radius.
  - `color`: The color.
- `strokeCircle`: Draws a circle's outline.
  - `x`: The center, across.
  - `y`: The center, down.
  - `radius`: The radius.
  - `thickness`: The outline's width, centered on the circle.
  - `color`: The color.
- `fillEllipse`: Fills an ellipse whose axes run across and down.
  - `x`: The center, across.
  - `y`: The center, down.
  - `radiusX`: The radius across.
  - `radiusY`: The radius down.
  - `color`: The color.
- `strokeEllipse`: Draws an ellipse's outline.
  - `x`: The center, across.
  - `y`: The center, down.
  - `radiusX`: The radius across.
  - `radiusY`: The radius down.
  - `thickness`: The outline's width, centered on the ellipse.
  - `color`: The color.
- `fillPolygon`: Fills a polygon, convex or not, whose edges don't cross.
  - `points`: The corners in order, x and y each, either way round; fewer than three don't draw anything.
  - `color`: The color.
  - returns: False when its edges cross, and the polygon isn't drawn.
- `strokePolygon`: Draws a polygon's outline: lines through its corners and back to the first, joined as `drawPolyline` joins them.
  - `points`: The corners in order, x and y each; fewer than two don't draw anything.
  - `thickness`: The outline's width, centered on the edges.
  - `color`: The color.
- `drawTriangles`: Draws triangles as provided: textured, colored by vertex, or both, for what the shapes here don't produce.
  - `texture`: The texture, or null for white.
  - `positions`: The vertices' positions, x and y each.
  - `texCoords`: Optional. The texture coordinates, u and v each, 0 to 1 across the texture; 0, 0 for every vertex when omitted.
  - `colors`: Optional. Each vertex's color, 0xAARRGGBB; white when omitted.
  - `indices`: Optional. Three a triangle, indexing the vertices; when omitted, the vertices are the triangles in order.

  The arrays are read during the call, so they may be reused for the next.
- `drawText`: Draws text in a font, line by line at each line break, left-aligned, its first line's top at a point.
  - `font`: The font.
  - `text`: The text; a character the font lacks is drawn as the font's stand-in, as `GpuFont` describes.
  - `x`: The left edge.
  - `y`: The top of the first line: its ascent above the baseline.
  - `color`: Optional. The color; defaults to white.
  - `size`: Optional. The size, in the batch's units, as the font's size is measured; the font's own when omitted.
  - `letterSpacing`: Optional. Space added after each character, in the batch's units, as raylib's `spacing`; defaults to 0.
  - `kerned`: Optional. Whether pairs of characters are kerned as the font specifies them; defaults to true. raylib's `DrawTextEx` doesn't kern.

  A distance-field font stays sharp at any size; another is scaled from its atlas. Pairs of characters are kerned as the font specifies them, unless `kerned` is false.
- `drawTextLayout`: Draws laid-out text, wrapped and aligned as its layout specifies, the layout's top left at a point.
  - `layout`: The layout.
  - `x`: The left edge of the layout's box, in which its lines are aligned: the box is `maxWidth` wide, or as wide as its widest line when `maxWidth` is 0.
  - `y`: The top of the first line.
  - `color`: Optional. The color; defaults to white.
- `drawList`: Replays a draw list: its calls in the order recorded, in its own units placed by a transform, then by `transform` and the camera.
  - `list`: The list.
  - `placement`: Optional. Its place in the batch's units; identity when omitted.
  - throws `String`: A texture it contains disposed.

  With `culling` on, a list whose box (`DrawList2d.bounds`), so placed, is wholly out of view is skipped whole; a list drawn while `shaderValues` is set isn't culled. Its calls are drawn with the batch's `blend`, `shaderValues` and `customData` as they are now.
