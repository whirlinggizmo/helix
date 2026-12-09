package helix.gyre;

import helix.formats.tiled.TiledLayer;
import helix.geometry.Aabb2d;
import helix.gyre.renderer.Renderer;
import helix.gyre.renderer.Tiles2d;
import helix.math.Matrix3;
import helix.services.images.ImageData;

/** Represents an image layer of a `TileMap2d`: one image, its top left corner at the node's origin, at its size in pixels, repeated
	across the view when the layer repeats it (`repeatX`, `repeatY`).

	The image is the map's data's, decoded with it, and isn't drawn while it is missing. An image that failed to load is drawn magenta. */
class ImageLayer2d extends Node2d {
	/** Gets the layer as the map's data has it. */
	public final tiledLayer:TiledLayer;

	/** Gets the layer's image, decoded with the map's data: `ResourceHandle.none` for a layer without an image, or an image that failed to
		load. The map's data retains it. */
	public final imageHandle:ResourceHandle<ImageData>;

	/** Gets or sets the color the image is multiplied by, 0xAARRGGBB: the layer's tint multiplied by its groups'. */
	public var tint:Int;

	/** Gets how far the layer moves on x for a move of the camera: the layer's parallax multiplied by its groups'. */
	public final parallaxX:Float;

	/** Gets how far the layer moves on y for a move of the camera. */
	public final parallaxY:Float;

	// The map the layer is in, and whether its image failed to load.
	final map:TileMap2d;
	final failed:Bool;

	// Created by its map, as the map's layers are.

	@:allow(helix.gyre)
	function new(map:TileMap2d, layer:TiledLayer, tint:Int, parallaxX:Float, parallaxY:Float) {
		super();
		drawsQuad = true;
		this.map = map;
		tiledLayer = layer;
		this.tint = tint;
		this.parallaxX = parallaxX;
		this.parallaxY = parallaxY;
		var index = layer.imagePath == "" ? -1 : map.builtData.findImage(layer.imagePath, layer.transparentColor);
		imageHandle = index >= 0 ? map.parts.imageHandles[index] : ResourceHandle.none;
		failed = index >= 0 && imageHandle.toInt() == 0;
	}

	// The image's size, in pixels: a failed image's as the layer names it, or 32.
	function imageWidth():Float {
		var image = imageHandle.toInt() == 0 ? null : imageHandle.resource;
		return image != null ? image.width : failed ? (tiledLayer.imageWidth > 0 ? tiledLayer.imageWidth : 32) : 0;
	}

	function imageHeight():Float {
		var image = imageHandle.toInt() == 0 ? null : imageHandle.resource;
		return image != null ? image.height : failed ? (tiledLayer.imageHeight > 0 ? tiledLayer.imageHeight : 32) : 0;
	}

	// The image's quads written into the quad batch: once, or a copy at each place it repeats to within the view.
	override function drawQuads(renderer:Renderer):Void {
		var w = imageWidth(), h = imageHeight();
		if (w <= 0 || h <= 0 || drawnWorld == null || map.sync() == null)
			return;
		TileLayer2d.computeShift(map, parallaxX, parallaxY);
		Tiles2d.begin(drawnWorld, TileLayer2d.shiftX, TileLayer2d.shiftY);
		if (!Tiles2d.computeVisible())
			return;
		var quads = renderer.useQuads();
		var texture:Int, color = tint;
		if (failed) {
			texture = quads.white();
			color = 0xffff00ff;
		} else
			texture = renderer.useImages().texture(imageHandle);
		var c0 = 0, c1 = 0, r0 = 0, r1 = 0;
		if (tiledLayer.repeatX) {
			c0 = Math.floor(Tiles2d.visibleLeft / w);
			c1 = Math.floor(Tiles2d.visibleRight / w);
		}
		if (tiledLayer.repeatY) {
			r0 = Math.floor(Tiles2d.visibleTop / h);
			r1 = Math.floor(Tiles2d.visibleBottom / h);
		}
		for (r in r0...r1 + 1)
			for (c in c0...c1 + 1)
				Tiles2d.quad(quads, texture, 0, c * w, r * h, (c + 1) * w, (r + 1) * h, 0, 0, 0, 1, 1, color, drawnOpacity);
	}

	// Whether a place in local units is within the image, or on an axis it repeats along.
	override function hits(x:Float, y:Float):Bool {
		var w = imageWidth(), h = imageHeight();
		if (w <= 0 || h <= 0)
			return false;
		TileLayer2d.unshift(this, map, parallaxX, parallaxY, x, y);
		x = TileLayer2d.localX;
		y = TileLayer2d.localY;
		return (tiledLayer.repeatX || (x >= 0 && x < w)) && (tiledLayer.repeatY || (y >= 0 && y < h));
	}

	// The image's rectangle through the node's world matrix, added to the subtree's box: once, whether or not it repeats.
	override function addBounds(world:Matrix3, box:Aabb2d, depth:Int):Bool {
		var drawn = super.addBounds(world, box, depth);
		var w = imageWidth(), h = imageHeight();
		if (w <= 0 || h <= 0)
			return drawn;
		box.expand(world.tx, world.ty);
		box.expand(world.a * w + world.tx, world.b * w + world.ty);
		box.expand(world.a * w + world.c * h + world.tx, world.b * w + world.d * h + world.ty);
		box.expand(world.c * h + world.tx, world.d * h + world.ty);
		return true;
	}
}
