# B2DebugDraw

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2DebugDraw.hx`](../src/helix/box2d/B2DebugDraw.hx), `import helix.box2d.B2DebugDraw;`

The functions and options `b2World_Draw` uses to draw a world. The application sets the functions it requires and Box2D calls them with world coordinates, so an application shifts into its own camera frame inside them. Create one with `b2DefaultDebugDraw`, whose functions don't perform anything, so an application may set only some of them.

```haxe
function new()
var DrawPolygonFcn:(transform:B2WorldTransform, vertices:Array<B2Vec2>, vertexCount:Int, color:B2HexColor, context:Dynamic) -> Void
var DrawSolidPolygonFcn:(transform:B2WorldTransform, vertices:Array<B2Vec2>, vertexCount:Int, radius:Float, color:B2HexColor, context:Dynamic) -> Void
var DrawCircleFcn:(center:B2Pos, radius:Float, color:B2HexColor, context:Dynamic) -> Void
var DrawSolidCircleFcn:(transform:B2WorldTransform, center:B2Vec2, radius:Float, color:B2HexColor, context:Dynamic) -> Void
var DrawSolidCapsuleFcn:(p1:B2Pos, p2:B2Pos, radius:Float, color:B2HexColor, context:Dynamic) -> Void
var DrawLineFcn:(p1:B2Pos, p2:B2Pos, color:B2HexColor, context:Dynamic) -> Void
var DrawTransformFcn:(transform:B2WorldTransform, context:Dynamic) -> Void
var DrawPointFcn:(p:B2Pos, size:Float, color:B2HexColor, context:Dynamic) -> Void
var DrawStringFcn:(p:B2Pos, s:String, color:B2HexColor, context:Dynamic) -> Void
var DrawBoundsFcn:(aabb:B2AABB, color:B2HexColor, context:Dynamic) -> Void
var drawingBounds:B2AABB
var forceScale:Float
var jointScale:Float
var drawContacts:Bool
var drawAnchorA:Bool
var drawShapes:Bool
var drawChainNormals:Bool
var drawJoints:Bool
var drawJointExtras:Bool
var drawBounds:Bool
var drawMass:Bool
var drawBodyNames:Bool
var drawGraphColors:Bool
var drawContactFeatures:Bool
var drawContactNormals:Bool
var drawContactForces:Bool
var drawFrictionForces:Bool
var drawIslands:Bool
var context:Dynamic
```

- `new`: Creates one containing Box2D's defaults, as `b2DefaultDebugDraw()` returns. The structs it contains are created with it.
- `DrawPolygonFcn`: Draws the outline of a closed polygon. Box2D calls it when drawing weld joints, once for the box of each joint frame. `transform` is the joint frame in the world, `vertices` are in that frame in counter-clockwise order from index 0 up to `vertexCount`, and `color` is the color to draw with. `context` is the debug draw object's `context`.
- `DrawSolidPolygonFcn`: Draws a filled polygon. Box2D calls it for each polygon shape when `drawShapes` is true. `transform` is the body's transform in the world, `vertices` are in the body's frame in counter-clockwise order from index 0 up to `vertexCount`, `radius` rounds its corners (0 for sharp corners), and `color` is the color to draw with. `context` is the debug draw object's `context`.
- `DrawCircleFcn`: Draws the outline of a circle. Box2D calls it when drawing revolute joints. `center` is the circle's center in the world, `radius` its radius, and `color` the color to draw with. `context` is the debug draw object's `context`.
- `DrawSolidCircleFcn`: Draws a filled circle. Box2D calls it for each circle shape when `drawShapes` is true. `transform` is the body's transform in the world, `center` is the circle's center in the body's frame, `radius` its radius, and `color` the color to draw with. `context` is the debug draw object's `context`.
- `DrawSolidCapsuleFcn`: Draws a filled capsule. Box2D calls it for each capsule shape when `drawShapes` is true. `p1` and `p2` are the centers of the two semicircles in the world, `radius` is their radius, and `color` is the color to draw with. `context` is the debug draw object's `context`.
- `DrawLineFcn`: Draws a line segment. Box2D calls it for segment and chain segment shapes when `drawShapes` is true, and for joints, chain normals, the movement of the center of mass and force arrows when their options are on. `p1` and `p2` are the end points in the world, and `color` is the color to draw with. `context` is the debug draw object's `context`.
- `DrawTransformFcn`: Draws the axes of a transform, with a length of the application's choosing. Box2D calls it for the center of mass of each dynamic body when `drawMass` is true. `transform` is the center of mass and rotation in the world. `context` is the debug draw object's `context`.
- `DrawPointFcn`: Draws a point. Box2D calls it for the ends of chain segments, joint anchors and contact points when their options are on. `p` is the point in the world, `size` is its size, and `color` is the color to draw with. `context` is the debug draw object's `context`.
- `DrawStringFcn`: Draws text. Box2D calls it for body names, masses, contact features and forces, and joint forces when their options are on. `p` is the text's position in the world, `s` is the text, and `color` is the color to draw with. `context` is the debug draw object's `context`.
- `DrawBoundsFcn`: Draws a bounding box. Box2D calls it for each shape's box when `drawBounds` is true, and for each island's box when `drawIslands` is true. `aabb` is the box in the world, and `color` is the color to draw with. `context` is the debug draw object's `context`.
- `drawingBounds`: The part of the world to draw. Shapes outside it are skipped, and an empty box doesn't draw anything. Defaults to the whole world.
- `forceScale`: The scale of the arrows drawn for forces. Defaults to 1.
- `jointScale`: The scale of everything drawn for joints. Defaults to 1.
- `drawContacts`: Whether contact points are drawn. Defaults to false.
- `drawAnchorA`: Whether contact points are drawn at anchor A rather than anchor B. Defaults to false.
- `drawShapes`: Whether shapes are drawn. Defaults to true.
- `drawChainNormals`: Whether the normals of chain shape segments are drawn. Defaults to false.
- `drawJoints`: Whether joints are drawn. Defaults to false.
- `drawJointExtras`: Whether extra information is drawn for joints, such as limits and forces. Defaults to false.
- `drawBounds`: Whether the bounding boxes of shapes are drawn. Defaults to false.
- `drawMass`: Whether the mass and center of mass of dynamic bodies are drawn. Defaults to false.
- `drawBodyNames`: Whether body names are drawn. Defaults to false.
- `drawGraphColors`: Whether contacts and joints are colored by the solver's constraint graph color. Defaults to false.
- `drawContactFeatures`: Whether the feature ids of contact points are drawn. Defaults to false.
- `drawContactNormals`: Whether contact normals are drawn. Defaults to false.
- `drawContactForces`: Whether the normal forces of contacts are drawn. Defaults to false.
- `drawFrictionForces`: Whether the friction forces of contacts are drawn. Defaults to false.
- `drawIslands`: Whether simulation islands are drawn as bounding boxes. Defaults to false.
- `context`: Any Haxe value the application stores with the debug draw object, passed to each drawing function as `context` and returned as set. Defaults to null.
