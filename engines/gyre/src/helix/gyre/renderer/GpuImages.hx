package helix.gyre.renderer;

import haxe.io.Bytes;
import helix.platform.IGraphics;
import helix.services.images.ImageData;

/** The GPU's copies of the images drawn, by their resources' handles: each created at its first draw, not at its load, so an image that
	isn't drawn doesn't occupy the GPU. A copy is disposed when its resource is replaced (a changed asset, its handle unchanged), and
	created again at its next draw from the new data. A copy is disposed when its resource is released. After a lost context, every copy
	is created again at its next draw. Cribbed from helix-raylib's `Textures`. */
@:noCompletion
@:allow(helix.gyre)
class GpuImages {
	final graphics:IGraphics;
	// The GPU texture of each image's handle.
	final copies = new Map<Int, Int>();
	// The checkered texture an image is drawn with while it isn't ready; 0 until first used, and after a lost context.
	var placeholderTexture = 0;

	function new(graphics:IGraphics, resources:Resources) {
		this.graphics = graphics;
		resources.replaceListeners.push((handle, _) -> forget(handle.toInt()));
		resources.releaseListeners.push((handle, _) -> forget(handle.toInt()));
	}

	// The GPU texture of an image's handle, created at its first draw; 0 for an image that isn't ready.
	function texture(handle:ResourceHandle<ImageData>):Int {
		var key = handle.toInt();
		var copy = copies.get(key);
		if (copy != null)
			return copy;
		var image = handle.resource;
		if (image == null)
			return 0;
		var created = graphics.createTexture(image.width, image.height, [image.pixels]);
		copies.set(key, created);
		return created;
	}

	// A 2 by 2 texture of light and dark grey squares, drawn with the nearest texel, for an image that isn't ready.
	function placeholder():Int {
		if (placeholderTexture == 0) {
			var texels = Bytes.alloc(16);
			for (i in 0...4) {
				var shade = i == 0 || i == 3 ? 0xc0 : 0x60;
				texels.fill(i * 4, 3, shade);
				texels.set(i * 4 + 3, 255);
			}
			placeholderTexture = graphics.createTexture(2, 2, [texels]);
		}
		return placeholderTexture;
	}

	// The copy of a handle disposed, created again at its next draw.
	function forget(key:Int):Void {
		var copy = copies.get(key);
		if (copy == null)
			return;
		copies.remove(key);
		graphics.disposeTexture(copy);
	}

	// After a lost context: the platform has disposed every texture, and each copy is created again at its next draw.
	function restored():Void {
		copies.clear();
		placeholderTexture = 0;
	}
}
