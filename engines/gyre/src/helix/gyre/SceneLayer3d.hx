package helix.gyre;

import helix.geometry.Ray3d;
import helix.geometry.RayHit3d;
import helix.gyre.collision.Colliders3d;
import helix.gyre.renderer.LayerEffects;
import helix.gyre.renderer.Renderer;
import helix.gyre.renderer.SceneEffects;
import helix.gyre.renderer.SceneWalk;

/** Represents a layer of 3D nodes: a tree and the camera it is drawn from.

	The layer's lights light its own nodes alone, and its shadows are cast by its own nodes. The depth is cleared before the layer is
	drawn, so its nodes are drawn over the layers before it.

	```haxe
	class PlayScene extends Scene {
		final world = new SceneLayer3d();

		override function enter() {
			addSceneLayer(world);
			var barrel = world.root.add(new Model3d(application.resources.loadModelData("assets/models/barrel.glb")));
			world.camera.follow(barrel, 0, 4, 8);
		}
	}
	``` */
@:allow(helix.gyre)
class SceneLayer3d extends SceneLayer {
	/** Creates a layer with an empty tree and its camera. */
	public function new() {
		super();
		root = new Node3d();
		root.rootOf = this;
		camera = root.add(new Camera3d());
		camera.layer = this;
		camera.transform.position.set(0, 10, 0);
	}

	/** Gets the root of the layer's 3D nodes. A node is drawn while it is under the root and visible. */
	public var root(default, null):Node3d;

	/** Gets the camera the layer's nodes are drawn from. It is a child of `root`. By default it is placed 10 world units above the
		origin, facing down the -z axis. */
	public var camera(default, null):Camera3d;

	/** Gets or sets how bright the layer's light is drawn, from -16 to 16, clamped. 0 by default. Each step of 1 doubles it, and each of -1 halves
		it. A surface that isn't lit is drawn at its own color. */
	public var exposure(get, set):Float;

	/** Gets or sets how light brighter than white is drawn on the layer's lit surfaces. `ToneMapping.Neutral` by default. A surface that isn't lit
		is drawn at its own color. */
	public var toneMapping(get, set):ToneMapping;

	/** Gets or sets how strong the glow around the layer's bright colors is. 0 by default: they don't glow.

		A color glows by how much its brightest channel is past `bloomThreshold`. A surface's light may be many times brighter than white, close to
		a lamp or where it emits light (`Material3d.emissiveIntensity`). What is blended by alpha, and particles and trails in any blend, count as white at most.
		`GraphicsSettings.bloomEnabled` turns the glow off for a player.

		The bloom, the contrast, the saturation and the color filter change the picture of this layer with the layers under it and the
		scene's background. The layers over it and the UI aren't changed. */
	public var bloomStrength(get, set):Float;

	/** Gets or sets how bright a color's brightest channel must be to glow, in linear light after the exposure. 1 by default, which is white. */
	public var bloomThreshold(get, set):Float;

	/** Gets or sets how far the glow spreads, from 0, a thin rim, to 1, a wide haze, clamped. 0.5 by default. It is a share of the view, so
		a glow is as wide on every screen. */
	public var bloomRadius(get, set):Float;

	/** Gets or sets how far the picture's bright and dark parts are from a middle gray. 1 by default. Above 1, they are further apart, and at 0 the
		whole picture is as bright as that gray. */
	public var contrast(get, set):Float;

	/** Gets or sets how strong the picture's colors are. 1 by default. 0 is black and white, and above 1 they are stronger. */
	public var saturation(get, set):Float;

	/** Gets or sets the color the picture is multiplied by, as 0xAARRGGBB, its alpha ignored. White by default, which leaves it as it is. */
	public var colorFilter(get, set):Int;

	/** Returns the nearest model or sprite drawn at a place in the window's design pixels, where a click or a tap lands on the layer.

		Each node is tested where it is drawn this frame, through the camera as drawn, between its `near` and `far` distances. A model is
		hit on its triangles, but not on the sides that face away from the camera, as they aren't drawn. An animated model is hit in the
		pose last drawn, as the animations are advanced after `Scene.update`. A sprite is hit within its rectangle. Particles and lights
		aren't hit. Of two nodes at the same distance, the later in the tree's order is returned.

		A node isn't hit while the node or a node above it isn't visible, or has `Node3d.pickable` false. A model or a sprite whose
		resources load isn't hit, and one whose image failed is hit where its magenta is drawn. The pixels of an image and the alpha of a
		color aren't read, so a transparent surface is hit. A vertex a surface shader moves is hit where it is before its `vertex`
		function.

		_Note that the UI and the scene's other layers aren't tested: an application tests the UI first, then the layers from the last to
		the first._

		@param x  The place's x, in design pixels, as `Window.toDesignX` returns it.
		@param y  The place's y, in design pixels.
		@param out  Optional. The hit written to, unchanged when there isn't one: its point and its distance from the camera, in world
			units, and the normal of the triangle or the sprite, toward the camera.
		@return  The node, or null when there isn't one at the place, when the place is outside the window's visible area, or when the
			layer isn't drawn: outside an entered scene, or not visible. */
	public function pick(x:Float, y:Float, ?out:RayHit3d):Null<Node3d>
		return helix.gyre.renderer.Pick3d.pick(this, x, y, out);

	/** Returns the nearest model or sprite a ray hits, for a line of sight or a shot. See `pick` for the node at a place in the window.

		The nodes are tested as `pick` tests them, from the ray's origin on, in the camera's view or outside it. A sprite is placed
		facing the layer's camera, and is hit from both sides.

		With a direction from one place to another, not normalized, a hit at a distance below 1 is between the two.

		@param ray  The ray, in world units. Its direction may be of any length but 0.
		@param out  Optional. The hit written to, unchanged when there isn't one: its point in world units, its distance in the
			direction's lengths (world units for a direction of length 1), and the normal of the triangle or the sprite, toward the
			ray's origin.
		@return  The node, or null when the ray doesn't hit one, or when the layer isn't drawn: outside an entered scene, or not
			visible. */
	public function pickRay(ray:Ray3d, ?out:RayHit3d):Null<Node3d>
		return helix.gyre.renderer.Pick3d.pickRay(this, ray, out);

	/** Returns the colliders that a sphere reaches: solid ones, triggers and bodies. A model isn't met, only the colliders following
		its bones (`Model3d.createBoneColliders`).

		The colliders are read where they are now, as the scene's code placed them since the last step, and those it created. `castRay`
		reads them alike.

		@param x  The sphere's middle's x, in world units.
		@param y  The sphere's middle's y.
		@param z  The sphere's middle's z.
		@param radius  The sphere's radius. 0 is a point.
		@param mask  Optional. The bits of the groups to return (`Collider3d.group`). Every group by default.
		@param out  Optional. The array written to. It is emptied first. Created when omitted.
		@return  The array, empty when there aren't any. */
	public function findColliders(x:Float, y:Float, z:Float, radius:Float, mask:Int = -1, ?out:Array<Collider3d>):Array<Collider3d>
		return Colliders3d.of(this).findAll(x, y, z, radius, mask, out);

	/** Returns the first solid collider that a ray meets: a solid collider or a body. It passes through a trigger.

		It meets the colliders' shapes, as bodies do, not what is drawn: `pickRay` meets the models' triangles and the sprites instead,
		whether or not they have colliders. A model is met by `castRay` only through its colliders, such as those following its bones.

		What the ray starts inside isn't met, so a body doesn't meet itself from its middle. A collider that is `Collider3d.oneWay` is
		met from above alone. Where two are met at once, the one returned is either.

		@param ray  The ray, in world units. Its direction may be of any length but 0.
		@param maxDistance  How far along the ray it is tested, in world units.
		@param mask  Optional. The bits of the groups to meet (`Collider3d.group`). Every group by default.
		@param out  Optional. The hit written to. Created when omitted.
		@return  The hit, or null when the ray doesn't meet anything within the distance. In that case the out is unchanged. */
	public function castRay(ray:Ray3d, maxDistance:Float, mask:Int = -1, ?out:ColliderHit3d):Null<ColliderHit3d>
		return Colliders3d.of(this).meetRay(ray, maxDistance, mask, out);

	// The layer's colliders, created by the first.
	var colliders:Null<Colliders3d>;

	// The layer's shadows of the frame, retained by the shadows' passes (ShadowPasses) for the layer's draws: each casting light's
	// layer of the shadow map, kind and first view, how many lights cast, and the shadow map. They don't have
	// initial values, so an application without shadows doesn't set them.
	var shadowCasters:Null<Array<Int>>;
	var shadowCastCount:Int;
	var shadowMap:Int;

	override function prepare(renderer:Renderer):Void
		if (Renderer.walk3d != null)
			Renderer.walk3d(renderer, this);

	override function draw(renderer:Renderer, first:Bool):Void {
		renderer.exposure = effects == null ? 1 : effects.exposureScale;
		renderer.glowing = effects != null && effects.glows;
		renderer.toneMapped = effects == null || effects.toneMapped;
		if (Renderer.draw3d != null)
			Renderer.draw3d(renderer, this, first);
	}

	function useEffects():LayerEffects
		return effects == null ? effects = new LayerEffects() : effects;

	function get_exposure():Float
		return effects == null ? 0 : effects.exposure;

	function set_exposure(value:Float):Float {
		value = value > -16 ? value < 16 ? value : 16 : -16;
		useEffects().exposureScale = Math.pow(2, value);
		return effects.exposure = value;
	}

	function get_toneMapping():ToneMapping
		return effects == null || effects.toneMapped ? Neutral : None;

	function set_toneMapping(value:ToneMapping):ToneMapping {
		useEffects().toneMapped = value != None;
		return value;
	}

	function get_bloomStrength():Float
		return effects == null ? 0 : effects.bloomStrength;

	function set_bloomStrength(value:Float):Float {
		SceneEffects.install();
		return useEffects().bloomStrength = value > 0 ? value : 0;
	}

	function get_bloomThreshold():Float
		return effects == null ? 1 : effects.bloomThreshold;

	function set_bloomThreshold(value:Float):Float
		return useEffects().bloomThreshold = value > 0 ? value : 0;

	function get_bloomRadius():Float
		return effects == null ? .5 : effects.bloomRadius;

	function set_bloomRadius(value:Float):Float
		return useEffects().bloomRadius = value > 0 ? value < 1 ? value : 1 : 0;

	function get_contrast():Float
		return effects == null ? 1 : effects.contrast;

	function set_contrast(value:Float):Float {
		SceneEffects.install();
		return useEffects().contrast = value > 0 ? value : 0;
	}

	function get_saturation():Float
		return effects == null ? 1 : effects.saturation;

	function set_saturation(value:Float):Float {
		SceneEffects.install();
		return useEffects().saturation = value > 0 ? value : 0;
	}

	function get_colorFilter():Int
		return effects == null ? 0xffffffff : effects.colorFilter;

	function set_colorFilter(value:Int):Int {
		SceneEffects.install();
		return useEffects().colorFilter = value;
	}

	override function drawnScaled():Bool
		return true;

	override function recordSteps(after:Bool):Void
		SceneWalk.record(root, after);

	override function endSteps(fraction:Float):Void {
		SceneWalk.fraction = fraction;
		if (SceneWalk.followSteps != null)
			SceneWalk.followSteps(this);
	}

	override function disposeNodes():Void
		root.dispose();
}
