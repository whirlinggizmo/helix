package helix.gyre;

import helix.geometry.Aabb3d;
import helix.gyre.renderer.Decals;
import helix.math.Matrix4;
import helix.services.images.ImageData;

/** Represents a picture laid on the surfaces inside a box: blood on a floor, a crack in a wall, the marker of a spell.

	The box is centered on the node. The picture is laid down the node's y axis, its top toward -z and its right toward +x, so a decal
	placed on a floor lies on it. For a wall, the node is rotated until its y axis points out of the wall. The decal fades out on surfaces
	steep to it, so blood on a floor doesn't climb the wall beside it.

	Decals are laid on the opaque, lit surfaces of the layer's models that `decalMask` includes. Where decals overlap, the later in the
	layer's tree is on top. How they are drawn is `GraphicsSettings.decalQuality`. */
class Decal3d extends Node3d {
	/** Creates a decal.

		@param imageHandle  The picture's handle. Its alpha is how much of the surface it covers.
		@param width  Optional. The box's size along x, in world units. 1 by default.
		@param height  Optional. The box's size along z, in world units. 1 by default.
		@param depth  Optional. The box's size along y, in world units. 1 by default. */
	public function new(imageHandle:ResourceHandle<ImageData>, width:Float = 1, height:Float = 1, depth:Float = 1) {
		super();
		Decals.install();
		drawsDecal = true;
		this.width = width;
		this.height = height;
		this.depth = depth;
		this.imageHandle = imageHandle;
	}

	/** Gets or sets the picture. The decal retains it, and isn't drawn while it loads or after its load failed. */
	public var imageHandle(default, set):ResourceHandle<ImageData> = ResourceHandle.none;

	/** Gets or sets the picture's width, the box's size along x, in world units. */
	public var width:Float;

	/** Gets or sets the picture's height, the box's size along z, in world units. */
	public var height:Float;

	/** Gets or sets how deep the box is along y, half above the node and half below, in world units. */
	public var depth:Float;

	/** Gets or sets the tint, the color the picture is multiplied by, `0xAARRGGBB`. White by default. Its alpha fades the decal. */
	public var tint:Int = 0xffffffff;

	/** Gets or sets the normal map, or `ResourceHandle.none`, which is the default. Its bumps are added to the surface's own. Drawn at
		`Full` alone. The decal retains it, and is drawn without it while it loads or after its load failed. */
	public var normalImageHandle(default, set):ResourceHandle<ImageData> = ResourceHandle.none;

	/** Gets or sets how rough the surface is where the decal covers it, from 0 (wet) to 1 (dry), clamped. Null, the default, retains the
		surface's own. Drawn at `Full` alone. */
	public var roughness(default, set):Null<Float> = null;

	/** Gets or sets the color the picture emits regardless of the lights, `0xAARRGGBB`, multiplied by the picture. Black by default. Its
		alpha is ignored. */
	public var emissive:Int = 0xff000000;

	/** Gets or sets the decal layers the decal is laid on, a bit for each of 32. Every one by default. It is laid on a model when one of
		the model's `Model3d.decalLayers` is among them. A decal leaves out the models of the second layer, 2, with a mask of `~2`. */
	public var decalMask:Int = -1;

	// The decal's triangles cut from the surfaces under it at DecalQuality.Simple (DecalCuts), null until its first draw there.
	@:allow(helix.gyre)
	var cut:Null<helix.gyre.renderer.DecalCuts.DecalCut> = null;

	function set_roughness(value:Null<Float>):Null<Float>
		return roughness = value == null ? null : value > 0 ? value < 1 ? value : 1 : 0;

	function set_imageHandle(value:ResourceHandle<ImageData>):ResourceHandle<ImageData> {
		if (refused("imageHandle") || value.toInt() == imageHandle.toInt())
			return imageHandle;
		Resources.beginObjectUse(value);
		var old = imageHandle;
		imageHandle = value;
		Resources.endObjectUse(old);
		return value;
	}

	function set_normalImageHandle(value:ResourceHandle<ImageData>):ResourceHandle<ImageData> {
		if (refused("normalImageHandle") || value.toInt() == normalImageHandle.toInt())
			return normalImageHandle;
		Resources.beginObjectUse(value);
		var old = normalImageHandle;
		normalImageHandle = value;
		Resources.endObjectUse(old);
		return value;
	}

	// The decal's uses of its pictures ended with the decal, and its cut's buffer disposed at the next frame's start.
	override function disposeTree():Void {
		super.disposeTree();
		imageHandle = ResourceHandle.none;
		normalImageHandle = ResourceHandle.none;
		if (cut != null) {
			cut.retire();
			cut = null;
		}
	}

	// The decal's box, added to the subtree's.
	override function addBounds(world:Matrix4, box:Aabb3d, depth:Int):Bool {
		super.addBounds(world, box, depth);
		var x = width / 2, y = this.depth / 2, z = height / 2;
		Model3d.addCorners(-x, -y, -z, x, y, z, world, box);
		return true;
	}

	override function countNeeds(need:helix.gyre.renderer.LayerNeeds, shown:Bool):Void {
		need.decalMasks |= decalMask;
		need.addDecals = helix.gyre.renderer.Decals.needDecals;
	}
}
