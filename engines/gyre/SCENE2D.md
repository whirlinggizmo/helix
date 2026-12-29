# Gyre's 2D slice: the proposed API

A proposal, built through its ninth step: a scene's layers, the 2D nodes, camera and sprites, the sprite batch, the sprite sheets
and animated sprites, the texts and shapes, picking, particles, Tiled's maps, and collision (§5). It states what a 2D
application writes, the questions to decide first, and the order it is built in. Each type is written as its members and doc
comments before its code, as the renderer was (RENDERER.md).

## 1. What a scene contains

**A scene contains layers (built).** A layer is one tree and the camera it's drawn through. The layers are drawn in their order, and
the UI is drawn over them all. `SceneLayer`, `SceneLayer3d`, `Scene`'s members and `SceneLayer2d` below are built.

```haxe
class Level extends Scene {
	var world = new SceneLayer2d();

	override function enter() {
		addSceneLayer(world);
		var ship = world.root.add(new Sprite2d(shipImage));
		world.camera.follow(ship, 0, 0);
	}
}
```

```haxe
class Scene {
	/** The scene's layers, drawn first to last. The UI is drawn over them. **/
	public var sceneLayers(default, null):Array<SceneLayer>;

	/** Adds a layer above the scene's others, and returns it. **/
	public function addSceneLayer<T:SceneLayer>(layer:T):T;

	/** Removes a layer from the scene. The layer and its nodes aren't disposed. **/
	public function removeSceneLayer(layer:SceneLayer):Void;
}

/** One tree of a scene and the camera it's drawn through. **/
class SceneLayer {
	public var name:String = "";
	public var visible:Bool = true;
	/** Whether the layer's nodes stop while the scene is paused, as a node's. **/
	public var processMode:ProcessMode = Inherit;
}

class SceneLayer3d extends SceneLayer {
	public var root(default, null):Node3d;
	public var camera(default, null):Camera3d;
}

class SceneLayer2d extends SceneLayer {
	public var root(default, null):Node2d;
	public var camera(default, null):Camera2d;

	/** Converts a place in the window's design pixels into the layer's units, through its camera. **/
	public function computeWorldPoint(x:Float, y:Float, ?out:Vector2):Vector2;

	/** Converts a place in the layer's units into the window's design pixels, as the camera draws it this frame. **/
	public function computeWindowPoint(x:Float, y:Float, ?out:Vector2):Vector2;

	/** The topmost node drawn at a place in the window's design pixels, or null. Each node is tested where it is drawn this frame, in
		the layer's order, through the camera as drawn. A node isn't hit while the node or a node above it is hidden, drawn at an opacity
		of 0, or has `pickable` false. The UI and the other layers aren't tested. **/
	public function pick(x:Float, y:Float):Node2d;
}
```

Every 3D example and test adds a `SceneLayer3d`, and the `sprites2d` example adds a `SceneLayer2d` behind one and another in front of it. A 3D
layer's lights and shadows are its own tree's. A 3D layer drawn after another layer clears the depth before it draws, and a 2D layer
doesn't test or write the depth. A scene without a layer draws its background and its UI.

**What it gains:**
- A 2D application doesn't link the 3D tree's walk, its culling or the camera's matrices. An application that doesn't construct a
  `SceneLayer3d` doesn't link `Node3d` or `Camera3d` either, which the 1-window, 2-ui and 3-text rungs measure, and the 9-2d-sprites rung
  doesn't link them. An application with a `SceneLayer3d` alone doesn't link the 2D nodes, which the 3D rungs measure.
- A 2D backdrop behind a 3D scene, a 3D model over a 2D map, parallax by layers with cameras of their own, and a minimap are each
  one more layer.
- It is the shape the user's earlier C framework arrived at.

**What it costs:**
- One more line in every scene, and a 3D application names a layer where it named the scene.
- Every example, test and size rung changes once.

**The alternative:** `Scene.root2d` and `Scene.camera2d` beside today's parts, in a fixed order (3D, then 2D, then the UI). It changes
no existing code, and a first 2D scene is one line shorter. It can't put 2D behind 3D, and every application links both trees.

## 2. Units and axes

- A 2D layer's unit is one design pixel at a zoom of 1. `x` grows to the right and `y` grows downward, as in the UI, Tiled, Godot
  and raylib.
- The camera's position is the middle of the view. A new layer's camera is placed so the layer's origin is the window's top left
  corner, and a scene that never moves its camera places sprites as the UI places images.
- A turn is in radians, clockwise on the screen.
- A node's transform is helix-math's `Transform2d`, as a `Node3d`'s is `Transform3d`.

## 3. The nodes

`Node2d`, `Camera2d`, `Sprite2d`, `SpriteBatch2d`, `AnimatedSprite2d`, `Text2d`, `Rectangle2d`, `Circle2d`, `Line2d`, `Polygon2d`,
`ParticleEmitter2d` and `TileMap2d` with its layers' nodes are built.

```haxe
class Node2d extends Node {
	public var transform(default, null):Transform2d;
	public var processMode:ProcessMode = Inherit;
	/** Multiplies the node's alpha and its children's, 0 to 1. **/
	public var opacity:Float = 1;
	/** Draws the node's children from the smallest `y` to the largest instead of in their order, for a view from above. **/
	public var sortChildrenByY:Bool = false;
	/** Draws the node over every node of the layer with a smaller sum, whatever their places in the tree. It is added to the
		parent's. Nodes with equal sums are drawn in the tree's order. **/
	public var zIndex:Int = 0;
	/** Whether `SceneLayer2d.pick` can return the node and the nodes under it. They are drawn either way. **/
	public var pickable:Bool = true;
	public var parent(default, null):Node2d;
	public var children(default, null):Array<Node2d>;
	public function add<T:Node2d>(child:T):T;
	public function remove(child:Node2d):Void;
	public function findChild(name:String):Node2d;
	public function findChildren(name:String, ?out:Array<Node2d>):Array<Node2d>;
	public function resetInterpolation():Void;
	public function computeWorld(?out:Matrix3):Matrix3;
	public function computeWorldPosition(?out:Vector2):Vector2;
	public function computeDrawnPosition(?out:Vector2):Vector2;
	public function computeBounds(?out:Aabb2d):Aabb2d;
}
```

A node is drawn before its children, and children in their order: a later node is drawn over an earlier one. A node moved in
`fixedUpdate` is drawn between its last two steps, as a `Node3d` is, with the same world and drawn pair (DECISIONS 101).

**Picking (built).** `SceneLayer2d.pick` walks the layer as the screen's pass does, each node's world as drawn this frame and the camera as
drawn (its follow, zoom, turn and shake), and returns the last node hit of the largest `zIndex` sum, which is the node drawn on top, as
the draw's sort by the sums is stable. It doesn't depend on a frame drawn: it is valid in `enter`, in `fixedUpdate` (a node the step
moved is hit at its new place) and in `update` (where the node is drawn this frame), and doesn't allocate. Each kind is hit where it is
drawn, in its local units:

| Kind | Hit within |
|---|---|
| `Sprite2d` | its quad: its size, or its region's, at its anchor; flips don't change it; a failed image's 32-unit magenta square |
| `AnimatedSprite2d` | the frame's quad as drawn: a trimmed frame's own, at its place in its source, not the source's box |
| `SpriteBatch2d` | any of its quads, each sized, turned and mirrored as drawn; the place is tested against every quad until one contains it |
| `Rectangle2d` | the rectangle; outlined, the outline's strips alone, its middle not |
| `Circle2d` | the circle (not its segments, within a quarter of a design pixel of them); outlined, the ring alone |
| `Line2d` | its segments' quads and its bevels' triangles, as drawn: `width` about its points, the miters, the square ends, and the segment back to the first point when `closed` |
| `Polygon2d` | its triangles, so a concave polygon's notch isn't hit; outlined, the outline's quads alone |
| `Text2d` | its box, `width` by `height` at its anchor, the gaps between the glyphs included |

A node isn't hit while it or a node above it isn't visible, is drawn at an opacity of 0, or has `pickable` false, or while its image,
sheet or font loads. A place outside the window's visible area, and a layer outside an entered scene or hidden, return null. The image's
pixels and a color's alpha aren't read: a transparent pixel of a sprite is hit. The UI and the scene's other layers aren't tested: an
application tests the UI first (a node's `hovered`), then the layers from the last drawn to the first.

```haxe
class Camera2d extends Node2d {
	/** How many pixels one unit is drawn as. 2 draws everything twice as large. **/
	public var zoom:Float = 1;
	public var target(default, null):Node2d;
	public var followOffset(default, null):Vector2;
	public var followSmoothing:Float = 0.15;
	public function follow(target:Node2d, offsetX:Float, offsetY:Float):Void;
	/** The camera doesn't move while its target stays within this box around the view's middle. **/
	public function setDeadZone(width:Float, height:Float):Void;
	/** The view stays inside this box, for a map's edges. **/
	public function setBounds(left:Float, top:Float, right:Float, bottom:Float):Void;
	public function clearBounds():Void;
	/** Shows this box of the layer whole and in the view's middle, whatever the window's shape. The window's longer side shows
		more of the layer. It sets the camera's position and `zoom`. **/
	public function fit(left:Float, top:Float, width:Float, height:Float):Void;
	/** Shakes the view, 0 to 1, fading by itself. **/
	public function shake(amount:Float):Void;
	public function isInView(x:Float, y:Float, margin:Float = 0):Bool;
}

class Sprite2d extends Node2d {
	public function new(?imageHandle:ResourceHandle<ImageData>);
	public var imageHandle:ResourceHandle<ImageData>;
	/** The drawn size in units. 0, the default, is the region's size in pixels. **/
	public var width:Float = 0;
	public var height:Float = 0;
	/** The color the image is multiplied by. White draws the image unchanged. **/
	public var tint:Int = 0xffffffff;
	public var anchorX:Float = .5;
	public var anchorY:Float = .5;
	public var flipX:Bool = false;
	public var flipY:Bool = false;
	public var blend:BlendMode = Alpha;
	public var regionX:Int; public var regionY:Int; public var regionWidth:Int; public var regionHeight:Int;
	public function setRegion(x:Int, y:Int, width:Int, height:Int):Void;
	public function setCell(cellIndex:Int, cellWidth:Int, cellHeight:Int):Void;
}

/** Many quads of one image as one node, written by the application in place, in local units: placed by its world transform
	through the layer's camera, and drawn at its place in the layer's order. The same members as `UiImageBatch`. It isn't culled: the
	GPU discards the quads outside the view. **/
class SpriteBatch2d extends Node2d {
	public function new(imageHandle:ResourceHandle<ImageData>);
	public var imageHandle:ResourceHandle<ImageData>;
	public var quadCount:Int;
	public var positions(default, null):BatchFloats;
	public var sizes(get, never):BatchFloats;
	public var rotations(get, never):BatchFloats;
	public var regions(get, never):BatchInts;
	public var tints(get, never):BatchInts;
	public var anchorX:Float = .5;
	public var anchorY:Float = .5;
	public var blend:BlendMode = Alpha;
	public function swapQuads(firstIndex:Int, secondIndex:Int):Bool;
	public function copyQuad(fromIndex:Int, toIndex:Int):Bool;
	public function removeQuad(quadIndex:Int):Bool;
	public function trim():Void;
}

/** A sprite that plays the clips of a sprite sheet. Its image and region are the sheet's image and the frame's cell, set by the sprite.
	A clip advances after the fixed steps and before `update`, by the frame's seconds (the real ones under `Always`), each frame for
	its own time. **/
class AnimatedSprite2d extends Sprite2d {
	public function new(?sheetHandle:ResourceHandle<SpriteSheet>);
	/** Another sheet assigned, or the sheet loaded again, continues the clip playing at its frame. **/
	public var sheetHandle:ResourceHandle<SpriteSheet>;
	/** 0 or more, clamped. **/
	public var speed:Float = 1;
	/** The clip playing or finished, or an empty string. **/
	public var clip(default, null):String;
	public var frame(default, null):Int;
	/** A clip played once has shown its last frame for its time. The last frame remains drawn. **/
	public var finished(default, null):Bool;
	/** A play of the clip playing continues it, and a finished one starts again. A clip the sheet doesn't contain is refused and logged.
		While the sheet loads, the clip waits. **/
	public function play(clip:String, loop:Bool = true):Void;
	/** The cell drawn remains drawn. **/
	public function stop():Void;
}

/** Text laid out in a box as a `UiLabel`'s is, the box placed at its anchor. Glyphs are drawn from the font's atlas through the node's
	world and the camera: the built-in font sampled nearest, a distance-field font through its program. Laid out again only when its text,
	font, size or wrap width changes, into arrays that grow only. **/
class Text2d extends Node2d {
	public function new(text:String, ?fontHandle:ResourceHandle<FontData>);
	public var text:String;
	/** `ResourceHandle.none` for the application's `defaultFontHandle`, or else the built-in font, 20 units high. **/
	public var fontHandle:ResourceHandle<FontData>;
	/** The height of a line from the font's ascent to its descent, in units. 0, the default, is the font's own size. **/
	public var size:Float = 0;
	public var color:Int = 0xffffffff;
	public var wrapWidth:Float = 0;
	/** Each line's place across the box, 0 to 1. **/
	public var alignment:Float = 0;
	public var anchorX:Float = .5;
	public var anchorY:Float = .5;
	/** The box's size, 0 while the font loads. **/
	public var width(get, never):Float;
	public var height(get, never):Float;
}

/** The shapes are each a node of a color, drawn as quads of the quad batch's white texture, so shapes next to each other in the draw
	order, and sprites without an image among them, are one draw. An outline is drawn inside the shape's edges, so it doesn't change the
	shape's bounds. **/
class Rectangle2d extends Node2d {
	public function new(width:Float = 0, height:Float = 0, color:Int = 0xffffffff);
	public var width:Float;
	public var height:Float;
	public var color:Int;
	/** 0, the default, fills the rectangle; above 0 draws the outline alone, inside the edges. **/
	public var outlineWidth:Float = 0;
	public var anchorX:Float = .5;
	public var anchorY:Float = .5;
}

/** Placed at its middle. Its edge is straight segments, as many as retain the edge within a quarter of a design pixel of the circle as
	drawn, 16 to 256. A scale that differs across and down draws an ellipse. **/
class Circle2d extends Node2d {
	public function new(radius:Float = 0, color:Int = 0xffffffff);
	public var radius:Float;
	public var color:Int;
	public var outlineWidth:Float = 0;
}

/** Each segment `width` wide about its points, two segments joined by a miter, or a bevel past four times half the width, the ends
	square. **/
class Line2d extends Node2d {
	public function new(?points:Array<Vector2>);
	/** Read each frame: a point moved, added or removed in place is drawn at the next frame. **/
	public var points:Array<Vector2>;
	public var width:Float = 1;
	public var color:Int = 0xffffffff;
	public var closed:Bool = false;
}

/** Convex or concave, its points in either order, filled by triangles divided again only after its points change. **/
class Polygon2d extends Node2d {
	public function new(?points:Array<Vector2>);
	public var points:Array<Vector2>;
	public var color:Int = 0xffffffff;
	/** Inside the edges, its corners joined as a closed line's. **/
	public var outlineWidth:Float = 0;
}

/** Particles in a 2D layer, with `ParticleEmitter3d`'s members in the layer's units and an optional image. A particle stays in the
	layer once emitted, unturned, and is drawn at the emitter's place in the layer's order. **/
class ParticleEmitter2d extends Node2d {
	/** Each 2D emitter's random numbers are seeded by the count of 2D emitters created before it. **/
	public function new(capacity:Int, ?imageHandle:ResourceHandle<ImageData>);
	public var capacity(default, null):Int;
	public var particleCount(default, null):Int;
	public var state(default, null):PlayState;
	public var particlesPerSecond:Float = 20;
	public var minLifetime:Float = 1;
	public var maxLifetime:Float = 1;
	/** In the layer's units a second; the node's scale doesn't change them. **/
	public var minSpeed:Float = 50;
	public var maxSpeed:Float = 100;
	/** Radians on either side of the emitter's up direction, its local -y axis through its world: upward on the screen unturned. **/
	public var spread:Float = Math.PI / 4;
	/** On the layer's y, downward when positive. **/
	public var gravity:Float = 0;
	/** A particle's width in the layer's units: a square without an image, the image's proportions with one. **/
	public var size:Float = 6;
	/** Its size at the end of its life, as a share of `size`. **/
	public var endScale:Float = 1;
	public var color:Int = 0xffffffff;
	public var endColor:Int = 0x00ffffff;
	public var blend:BlendMode = Add;
	/** `ResourceHandle.none` for a soft round dot, as `ParticleEmitter3d`'s particles; an image is drawn whole. **/
	public var imageHandle:ResourceHandle<ImageData>;
	/** At a point in the layer's units, in every state. **/
	public function burst(count:Int, x:Float, y:Float, ?color:Int):Void;
	public function play():Void;
	public function pause():Void;
	public function resume():Void;
	public function stop():Void;
}

/** A map created in Tiled: a child node for each of its layers, in their order, each named as the map names it: a `TileLayer2d`, an
	`ObjectLayer2d`, an `ImageLayer2d`, or a `Node2d` for a group with its layers under it. The map's pixels are its local units. The
	layers are created once the data is ready, and again when it is loaded again, the cells set discarded. Only an orthogonal map's
	tiles are drawn. **/
class TileMap2d extends Node2d {
	public function new(?dataHandle:ResourceHandle<TileMapData>);
	public var dataHandle:ResourceHandle<TileMapData>;
	public var tileWidth(get, never):Int;
	public var tileHeight(get, never):Int;
	/** The layers' nodes at the top: a group's layers are its node's children. **/
	public var layers(get, never):ReadOnlyArray<Node2d>;
	public function findTileLayer(name:String):TileLayer2d;
	public function findObjectLayer(name:String):ObjectLayer2d;
	public function findImageLayer(name:String):ImageLayer2d;
}

/** A grid of cells, each a global tile id with its flip bits, the node's own copy of the map's. A layer's offset is its node's position,
	its opacity and visibility the node's. **/
class TileLayer2d extends Node2d {
	public final tiledLayer:TiledLayer;
	/** The layer's tint multiplied by its groups'. **/
	public var tint:Int;
	/** The layer's parallax multiplied by its groups': it is moved by the view's middle's distance from the map's parallax origin
		times 1 less this. **/
	public final parallaxX:Float;
	public final parallaxY:Float;
	public final firstColumn:Int;
	public final firstRow:Int;
	public final columnCount:Int;
	public final rowCount:Int;
	public function getCell(column:Int, row:Int):Int;
	/** False outside the layer or for an id outside the map's tilesets. Drawn at the next frame. **/
	public function setCell(column:Int, row:Int, globalId:Int):Bool;
	public function getTile(column:Int, row:Int):TiledTile;
	public function getColumnAt(x:Float):Int;
	public function getRowAt(y:Float):Int;
	public function computeCellCenter(column:Int, row:Int, ?out:Vector2):Vector2;
}

/** The layer's objects read as data, its visible tile objects drawn. **/
class ObjectLayer2d extends Node2d {
	public final tiledLayer:TiledLayer;
	public var objects(get, never):ReadOnlyArray<TiledObject>;
	public var tint:Int;
	public final parallaxX:Float;
	public final parallaxY:Float;
	public function findObject(name:String):TiledObject;
}

/** One image, its top left corner at the node's origin, repeated across the view when the layer repeats it. **/
class ImageLayer2d extends Node2d {
	public final tiledLayer:TiledLayer;
	public final imageHandle:ResourceHandle<ImageData>;
	public var tint:Int;
	public final parallaxX:Float;
	public final parallaxY:Float;
}
```

The resources. `createSpriteSheet`, `loadSpriteSheet`, `SpriteSheet` and `loadTileMapData` are built.

```haxe
class Resources {
	/** A sheet of equal cells cut from an image, its clips added in code (`SpriteSheet.addClip`). Ready at once; it retains its image,
		which may still load. **/
	public function createSpriteSheet(imageHandle:ResourceHandle<ImageData>, cellWidth:Int, cellHeight:Int):ResourceHandle<SpriteSheet>;
	/** A sheet and its clips from Aseprite's JSON (the hash or the array form) beside its image, which is decoded with it: each frame a
		cell for its own duration, each tag a clip in its direction (forward, reverse, ping-pong, ping-pong reversed), a trimmed frame at
		its place in its source, and one clip, `default`, of every frame without tags. Only the JSON is watched. **/
	public function loadSpriteSheet(path:String):ResourceHandle<SpriteSheet>;
	/** A Tiled map (`.tmj`) with its tilesets and their images. The map's file, its tilesets' files and its images are watched. **/
	public function loadTileMapData(path:String):ResourceHandle<TileMapData>;
}

/** An image, the cells cut from it, counted from the top left along each row or listed by a file, and the clips that show the cells in
	turn, each a list of frames, a frame a cell and its seconds. **/
class SpriteSheet {
	public var imageHandle(default, null):ResourceHandle<ImageData>;
	/** A sheet of equal cells counts its image's whole cells, 0 while the image loads. **/
	public var cellCount(get, never):Int;
	public var clipNames(default, null):Array<String>;
	public function hasClip(name:String):Bool;
	public function getFrameCount(name:String):Int;
	/** Refused on a sheet read from a file, for a name it contains, an empty list, a cell outside the image, or a rate of 0. **/
	public function addClip(name:String, cellIndices:Array<Int>, framesPerSecond:Float = 10):Void;
}
```

Each node installs its own part of the renderer when first constructed, so an application of sprites alone doesn't link text, shapes,
clips or tile maps. The first `AnimatedSprite2d` installs the clips' advance after the steps: the `9-2d-sprites` and
`10-2d-sprite-batch` rungs don't link it or `SpriteSheet`. `createSpriteSheet` alone doesn't link Aseprite's reader, which the
`11-2d-animated-sprites` rung measures, and `12-2d-aseprite-sheet` adds `loadSpriteSheet`. A shape or a text draws in its own node's
code: the sprites' rungs (9 to 12) don't link a shape or a text, `13-2d-rectangle` doesn't link the circle's, the line's or the polygon's
code, `14-2d-circle`, `15-2d-line` (with the strokes a polygon's outline shares) and `16-2d-polygon` add one each, and `17-2d-text` adds the
text, its layout and the built-in font. `18-2d-pick` adds `SceneLayer2d.pick`: the rungs before it don't link the picking or a kind's hit
test, and `Node2d.pickable` doesn't add a byte to them. `19-2d-particles` adds a `ParticleEmitter2d`: the rungs before it don't link the 2D
particles, and a 2D application with particles doesn't link the 3D emitters' records, program or blended pass. `20-2d-tile-map` adds a
`TileMap2d` of `loadTileMapData`: the rungs before it don't link Tiled's reader, the tile maps' loader or the map's nodes.

**Particles (built).** A 2D emitter's members and behaviour are `ParticleEmitter3d`'s: births on the CPU from the emitter's own random
numbers through `Trig`, the rate's births spread over the frame and along the way the emitter moved, the oldest replaced past the
capacity, a burst in every state, the pause, `ProcessMode` and an emitter that isn't visible advancing, after the scene's `update`. Its
particles are drawn through the quad batch, each particle's quad written each frame from its age, at the emitter's place in the layer's
order: the tree's order, `sortChildrenByY` by the emitter's own `y`, and `zIndex`. Particles of an image are in a run with sprites of that
image and blend next to them. The 3D emitters' records in a data texture would be one draw of their own an emitter, which ends the
sprites' run around it and requires a program and its pipelines of its own, for a saving the 2D layer doesn't need: every particle alive
is already visited at each advance for the bounds, and a quad is 52 bytes of the frame's stream buffer. A particle is an unturned square
in the layer, drawn turned with the layer under a turned camera. Its size is in the layer's units, multiplied by the camera's zoom and not
by the node's scale. A particle outside the view isn't written, and an emitter whose particles' box is outside the view isn't either.
`computeBounds` contains the particles' squares where they are now. `SceneLayer2d.pick` doesn't return an emitter. An image is drawn whole: a
region or a sheet's cell isn't provided.

**Tile maps (built).** helix-formats' `TiledMap` reads the `.tmj` and its `.tsj` tilesets into plain data, and helix-services'
`TileMaps.loadTiled` returns `TileMapData`: the map, its tilesets read, and its images decoded, an image once for each transparent color
it is drawn with. `Resources.loadTileMapData` registers each image as a resource the data retains, and builds a table of each global id's
image, region, drawn size, offset and animation, shared by the data's maps. A tile layer draws in its node's `drawQuads`: the camera's
visible area is brought into the layer's units, and only the cells in it, widened by how far the map's tiles reach out of their cells, are
written into the quad batch each frame, each a quad of its tile's region sampled nearest, flipped as its bits state (the diagonal first,
then across, then down, as Tiled has it), so a 500 by 500 map costs the cells its view shows and a set cell costs a write into an array.
The layer's tiles of one image are written together, one draw for each image in the view; when the map's tiles reach out of their cells,
they are written in the map's render order, a draw for each change of image. An animated tile displays the frame its tile's animation is
at on the scene's clock (`scene.time.elapsed`, the real clock under `Always`), every cell of it in step, without a hook of its own. A
tile is drawn from its cell's bottom left corner at its size (the cell's for a tileset of `grid` render size), moved by its tileset's
offset. A tile whose image failed is drawn magenta. A tile object is drawn at its tileset's object alignment, its size and rotation, and
the other objects aren't drawn. `SceneLayer2d.pick` returns a tile layer where one of its tiles is drawn, an object layer where a tile object
is, and an image layer within its image; `computeBounds` contains each tile, tile object and image once. A layer's parallax moves it by
the view's middle's distance from the map's parallax origin times 1 less its factor, in drawing and in picking, and not in
`computeBounds`. A layer's tiles stop bodies once its `solid` is set (below).

**Collision (built).** Arcade collision: bodies that the application moves by their velocity, and shapes that stop them or report a
touch. It isn't a rigid-body simulation: bodies don't turn, bounce or stop each other.

```haxe
/** A shape in the layer, its middle at the node, moved, turned and scaled with it: solid to bodies, or a trigger. It isn't drawn. **/
class Collider2d extends Node2d {
	public function new(shape:ColliderShape2d);
	/** The geometry alone, which other colliders may share. **/
	public var shape:ColliderShape2d;
	/** Bodies pass through a trigger, and touch it. **/
	public var isTrigger:Bool = false;
	/** Stops only a body that lands on it from above, on a surface facing up within 45 degrees, whatever the body's maxSlope. **/
	public var oneWay:Bool = false;
	public var enabled:Bool = true;
	/** Two colliders meet when each one's mask includes the other's group. **/
	public var group:Int = 1;
	public var mask:Int = -1;
	/** Between a body and another collider, in the fixed step, after every body has moved. **/
	public var onEnter:Null<Collider2d->Void>;
	public var onExit:Null<Collider2d->Void>;
}

abstract class ColliderShape2d {}

class CircleShape extends ColliderShape2d {
	public function new(radius:Float);
	public var radius(default, set):Float;
}

class RectangleShape extends ColliderShape2d {
	public function new(width:Float, height:Float);
	public var width(default, set):Float;
	public var height(default, set):Float;
}

/** A collider that moves by its velocity after each `fixedUpdate`, sliding along what is solid. Its shape stays upright. **/
class Body2d extends Collider2d {
	public var velocity(default, null):Vector2;
	public var gravity:Float = 0;
	public var maxFallSpeed:Float = Math.POSITIVE_INFINITY;
	/** Pushed aside by the bodies it overlaps. **/
	public var pushable:Bool = false;
	/** The steepest ground it walks on, in radians: π/4 by default, clamped to 0 to π/2. **/
	public var maxSlope(default, set):Float;
	public var grounded(default, null):Bool;
	public var blockedX(default, null):Int;
	public var blockedY(default, null):Int;
	/** The seconds since it walked off the ground; infinite from a jump (velocity.y set up) until it lands, so `airTime < 0.1` allows
		a late jump alone. **/
	public var airTime(get, never):Float;
}

class TileLayer2d {
	/** A tile's rectangles drawn in Tiled, or else its whole cell. Moved, the layer moves the bodies on it and pushes others, as a collider does. **/
	public var solid(default, set):Bool = false;
}

class SceneLayer2d {
	public function findColliders(x:Float, y:Float, radius:Float, mask:Int = -1, ?out:Array<Collider2d>):Array<Collider2d>;
	/** The first solid or tile between two places, or null: its collider or its tile layer, column and row, the place, the normal and
		the distance. **/
	public function castRay(fromX:Float, fromY:Float, toX:Float, toY:Float, mask:Int = -1, ?out:ColliderHit2d):ColliderHit2d;
}
```

In each fixed step, after `fixedUpdate`: the solids and the solid tile layers that the application moved move the bodies standing on
them and push those in their way. Each body is moved out of what it was placed inside, then moves by its velocity, tested along its whole way, so it doesn't pass
through a thin wall at any speed. The velocity against a surface is removed. The pushable bodies that overlap are parted, four times, so
a crowd settles. Then the touches that began and ended are reported. The result is the same to the bit on every target.

A body is tested a 32nd of a unit smaller than it is (less for a small one), and stops that much before a surface. So it rests exactly
against it, runs along a floor of many tiles or rectangles without catching on their seams, and passes through a gap exactly its size.

With gravity, a body walks. It stands still on a slope up to its `maxSlope`, 45 degrees by default, its speed along one is its speed
across, and it follows the ground down one. A steeper slope is a wall it slides down, and isn't climbed. A jump, `velocity.y` set up,
makes `airTime` infinite until the body lands, and walking off a ledge counts it from 0, so `airTime < 0.1` alone allows a late jump. Without gravity every surface is slid along alike.

The colliders of a layer are in a uniform grid that only those that moved are listed in again, and a tile is read from its cell, so a
step costs the bodies and what is around them. Colliders live in their layer: each layer's meet their own.


## 4. Questions

1. **Layers, or a second tree in the scene?** Decided: layers (§1). A second tree isn't faster: either way the frame is one walk
   and one pass for each tree. A layer adds a depth clear and ends the batch before it, so two layers sharing an image are two
   draws, and each 3D layer casting shadows has depth passes of its own. Not measured.
2. **Units:** decided as written (§2): design pixels, `y` downward, the camera at the view's middle, and `Camera2d.fit`.
3. **Draw order:** the tree's order, `sortChildrenByY` for a view from above, and `zIndex` to draw a node out of the tree's order,
   as Godot has all three. A layer whose nodes all leave `zIndex` at 0 isn't sorted, and the sort is linked by the first `zIndex`
   set. With it, a layer's draws are sorted each frame by their sum, stably.
4. **One name for one thing:** decided. A node that draws an image has a `tint`, the color its image is multiplied by (`Sprite2d`,
   `Sprite3d`, `UiImage`, the batches' `tints`), as `Model3d` has. `color` is a thing's own color: a shape's, a panel's, a text's, a
   light's, a particle's. The point a sprite is placed at and turns about is its `anchor`, the batches' too.
5. **Clips:** decided. `AnimatedSprite2d` is its own node (Godot's name), so a plain sprite has fewer members and doesn't link the
   clip code.
6. **Tiled's reader:** decided. helix-formats reads a `.tmj` map and `.tsj` tilesets into plain data (layers, cells with their flip
   bits, tilesets, objects, properties), beside glTF's reader. helix-services loads `TileMapData` with its tilesets' images, as
   `ModelData`. Gyre has `Resources.loadTileMapData` and `TileMap2d`. Another engine can then load a map, and the reader is tested
   without a window. The loader is linked by use, checked by a size rung when it's built.
7. **Decided: 2D particles and picking are in this slice.** 2D lights and collision are slices of their own, as each is large. Collision is built since (step 9).

## 5. The order it is built in

1. **Layers (built).** `SceneLayer3d` with a tree and its camera, and every example, test and rung adds one.
2. **`Node2d`, `Camera2d`, `Sprite2d` (built),** the `9-2d-sprites` size rung and the `sprites2d` example with a followed camera, its
   field behind a 3D layer and a 2D layer in front of it (DECISIONS 105).
3. **`SpriteBatch2d` (built),** the `10-2d-sprite-batch` size rung, the `sprites2d` example's ground as one batch, and two bunnymark
   contenders, `gyre-2d` on `Sprite2d` and `gyre-2d-batch` on the batch. The contenders are built, and are timed once the machine is
   quiet. The batch and `UiImageBatch` share one implementation of the quads, their write marks and their copies on the GPU. The
   node's world transform and the camera reach the batches' program as uniforms, and a moved node or camera doesn't write the quads
   again.
4. **`SpriteSheet` and `AnimatedSprite2d` (built),** with `Resources.createSpriteSheet` and `Resources.loadSpriteSheet` (Aseprite's
   JSON, read by Gyre with `haxe.Json`, its hash form's frames in the file's order), the `11-2d-animated-sprites` and
   `12-2d-aseprite-sheet` size rungs, and the `sprites2d` example's runner and coins.
5. **`Text2d` and the shapes (built),** `Rectangle2d`, `Circle2d`, `Line2d` and `Polygon2d`, the `13-2d-rectangle`, `14-2d-circle`,
   `15-2d-line`, `16-2d-polygon` and `17-2d-text` size rungs, and the `shapes2d` example, drawn from shapes and texts alone. A text's and
   a shape's quads are the quad batch's, each turned and scaled through the node's drawn world and the camera, and a node whose box doesn't
   reach into the view isn't written. `computeBounds` contains each one's drawn quads, and a polygon's triangles are retained for
   picking.
6. **`SceneLayer2d.pick` and `Node2d.pickable` (built),** the `18-2d-pick` size rung, and the `shapes2d` example's probe, the node under it
   drawn at half its opacity.
7. **`ParticleEmitter2d` (built),** the `19-2d-particles` size rung, and the `shapes2d` example's fountain of sparks and its stars.
8. **Tiled's reader in helix-formats, `TileMapData` in helix-services, then `TileMap2d` (built),** with `TileLayer2d`,
   `ObjectLayer2d` and `ImageLayer2d`, `Resources.loadTileMapData`, the `20-2d-tile-map` size rung and the `tilemap2d` example: a map
   of a `.tsj` tileset and a generated image, a runner placed at an object read from the map, and a camera following it.
9. **Collision (built):** `Collider2d`, `Body2d`, `TileLayer2d.solid`, `SceneLayer2d.findColliders` and `castRay`, the `22-2d-collision` size
   rung (which adds to `20-2d-tile-map`) and `23-2d-solid-tiles`, and the `collision2d` example, a small platformer. An application
   without a collider doesn't link any of it, and one without a solid tile layer doesn't link the solid tiles.
