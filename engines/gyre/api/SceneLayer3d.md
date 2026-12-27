# SceneLayer3d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/SceneLayer3d.hx`](../src/helix/gyre/SceneLayer3d.hx), `import helix.gyre.SceneLayer3d;`, extends `SceneLayer`
Types of other libraries it names: [`import helix.geometry.Ray3d;`](../../../libs/geometry/api/Ray3d.md), [`import helix.geometry.RayHit3d;`](../../../libs/geometry/api/RayHit3d.md).


Represents a layer of 3D nodes: a tree and the camera it is drawn from.

The layer's lights light its own nodes alone, and its shadows are cast by its own nodes. The depth is cleared before the layer is drawn, so its nodes are drawn over the layers before it.

```haxe
class PlayScene extends Scene {
	final world = new SceneLayer3d();

	override function enter() {
		addSceneLayer(world);
		var barrel = world.root.add(new Model3d(application.resources.loadModelData("assets/models/barrel.glb")));
		world.camera.follow(barrel, 0, 4, 8);
	}
}
```

```haxe
function new()
var root(default, null):Node3d
var camera(default, null):Camera3d
var exposure(get, set):Float
var toneMapping(get, set):ToneMapping
var bloomStrength(get, set):Float
var bloomThreshold(get, set):Float
var bloomRadius(get, set):Float
var contrast(get, set):Float
var saturation(get, set):Float
var colorFilter(get, set):Int
function pick(x:Float, y:Float, ?out:RayHit3d):Null<Node3d>
function pickRay(ray:Ray3d, ?out:RayHit3d):Null<Node3d>
function findColliders(x:Float, y:Float, z:Float, radius:Float, ?mask:Int = -1, ?out:Array<Collider3d>):Array<Collider3d>
function castRay(ray:Ray3d, maxDistance:Float, ?mask:Int = -1, ?out:ColliderHit3d):Null<ColliderHit3d>
```

- `new`: Creates a layer with an empty tree and its camera.
- `root`: Gets the root of the layer's 3D nodes. A node is drawn while it is under the root and visible.
- `camera`: Gets the camera the layer's nodes are drawn from. It is a child of `root`. By default it is placed 10 world units above the origin, facing down the -z axis.
- `exposure`: Gets or sets how bright the layer's light is drawn, from -16 to 16, clamped. 0 by default. Each step of 1 doubles it, and each of -1 halves it. A surface that isn't lit is drawn at its own color.
- `toneMapping`: Gets or sets how light brighter than white is drawn on the layer's lit surfaces. `ToneMapping.Neutral` by default. A surface that isn't lit is drawn at its own color.
- `bloomStrength`: Gets or sets how strong the glow around the layer's bright colors is. 0 by default: they don't glow.
  A color glows by how much its brightest channel is past `bloomThreshold`. A surface's light may be many times brighter than white, close to a lamp or where it emits light (`Material3d.emissiveIntensity`). What is blended by alpha, and particles and trails in any blend, count as white at most. `GraphicsSettings.bloomEnabled` turns the glow off for a player.

  The bloom, the contrast, the saturation and the color filter change the picture of this layer with the layers under it and the scene's background. The layers over it and the UI aren't changed.
- `bloomThreshold`: Gets or sets how bright a color's brightest channel must be to glow, in linear light after the exposure. 1 by default, which is white.
- `bloomRadius`: Gets or sets how far the glow spreads, from 0, a thin rim, to 1, a wide haze, clamped. 0.5 by default. It is a share of the view, so a glow is as wide on every screen.
- `contrast`: Gets or sets how far the picture's bright and dark parts are from a middle gray. 1 by default. Above 1, they are further apart, and at 0 the whole picture is as bright as that gray.
- `saturation`: Gets or sets how strong the picture's colors are. 1 by default. 0 is black and white, and above 1 they are stronger.
- `colorFilter`: Gets or sets the color the picture is multiplied by, as 0xAARRGGBB, its alpha ignored. White by default, which leaves it as it is.
- `pick`: Returns the nearest model or sprite drawn at a place in the window's design pixels, where a click or a tap lands on the layer.
  - `x`: The place's x, in design pixels, as `Window.toDesignX` returns it.
  - `y`: The place's y, in design pixels.
  - `out`: Optional. The hit written to, unchanged when there isn't one: its point and its distance from the camera, in world units, and the normal of the triangle or the sprite, toward the camera.
  - returns: The node, or null when there isn't one at the place, when the place is outside the window's visible area, or when the layer isn't drawn: outside an entered scene, or not visible.

  Each node is tested where it is drawn this frame, through the camera as drawn, between its `near` and `far` distances. A model is hit on its triangles, but not on the sides that face away from the camera, as they aren't drawn. An animated model is hit in the pose last drawn, as the animations are advanced after `Scene.update`. A sprite is hit within its rectangle. Particles and lights aren't hit. Of two nodes at the same distance, the later in the tree's order is returned.

  A node isn't hit while the node or a node above it isn't visible, or has `Node3d.pickable` false. A model or a sprite whose resources load isn't hit, and one whose image failed is hit where its magenta is drawn. The pixels of an image and the alpha of a color aren't read, so a transparent surface is hit. A vertex a surface shader moves is hit where it is before its `vertex` function.

  _Note that the UI and the scene's other layers aren't tested: an application tests the UI first, then the layers from the last to the first._
- `pickRay`: Returns the nearest model or sprite a ray hits, for a line of sight or a shot. See `pick` for the node at a place in the window.
  - `ray`: The ray, in world units. Its direction may be of any length but 0.
  - `out`: Optional. The hit written to, unchanged when there isn't one: its point in world units, its distance in the direction's lengths (world units for a direction of length 1), and the normal of the triangle or the sprite, toward the ray's origin.
  - returns: The node, or null when the ray doesn't hit one, or when the layer isn't drawn: outside an entered scene, or not visible.

  The nodes are tested as `pick` tests them, from the ray's origin on, in the camera's view or outside it. A sprite is placed facing the layer's camera, and is hit from both sides.

  With a direction from one place to another, not normalized, a hit at a distance below 1 is between the two.
- `findColliders`: Returns the colliders that a sphere reaches: solid ones, triggers and bodies. A model isn't met, only the colliders following its bones (`Model3d.createBoneColliders`).
  - `x`: The sphere's middle's x, in world units.
  - `y`: The sphere's middle's y.
  - `z`: The sphere's middle's z.
  - `radius`: The sphere's radius. 0 is a point.
  - `mask`: Optional. The bits of the groups to return (`Collider3d.group`). Every group by default.
  - `out`: Optional. The array written to. It is emptied first. Created when omitted.
  - returns: The array, empty when there aren't any.

  The colliders are read where they are now, as the scene's code placed them since the last step, and those it created. `castRay` reads them alike.
- `castRay`: Returns the first solid collider that a ray meets: a solid collider or a body. It passes through a trigger.
  - `ray`: The ray, in world units. Its direction may be of any length but 0.
  - `maxDistance`: How far along the ray it is tested, in world units.
  - `mask`: Optional. The bits of the groups to meet (`Collider3d.group`). Every group by default.
  - `out`: Optional. The hit written to. Created when omitted.
  - returns: The hit, or null when the ray doesn't meet anything within the distance. In that case the out is unchanged.

  It meets the colliders' shapes, as bodies do, not what is drawn: `pickRay` meets the models' triangles and the sprites instead, whether or not they have colliders. A model is met by `castRay` only through its colliders, such as those following its bones.

  What the ray starts inside isn't met, so a body doesn't meet itself from its middle. A collider that is `Collider3d.oneWay` is met from above alone. Where two are met at once, the one returned is either.
