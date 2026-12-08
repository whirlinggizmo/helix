package helix.gyre.renderer;

import helix.platform.IGraphics;
import helix.services.images.ImageData;

/** The GPU's copies of the images drawn, by their resources' handles: each created at its first draw, not at its load, so an image that
	isn't drawn doesn't occupy the GPU. A copy is disposed when its resource is replaced (a changed asset, its handle unchanged), and
	created again at its next draw from the new data. A copy is disposed when its resource is released. After a lost context, every copy
	is created again at its next draw. Cribbed from helix-raylib's `Textures`. */
@:noCompletion
@:allow(helix.gyre)
class GpuImages {
	// Changed each time a copy is disposed or every copy is forgotten, and by each new table, so a node that retains the texture it last
	// drew resolves its image again only after a change. Shared by every table, so a value is never another table's.
	static var version = 0;

	final graphics:IGraphics;
	// The GPU texture of each image's handle; 0 for one without a copy.
	final copies = new HandleValues();

	function new(graphics:IGraphics, resources:Resources) {
		this.graphics = graphics;
		version++;
		resources.replaceListeners.push((handle, _) -> forget(handle.toInt()));
		resources.releaseListeners.push((handle, _) -> forget(handle.toInt()));
	}

	// The GPU texture of an image's handle, created at its first draw; 0 for an image that isn't ready.
	function texture(handle:ResourceHandle<ImageData>):Int {
		var key = handle.toInt();
		var copy = copies.get(key);
		if (copy != 0)
			return copy;
		var image = handle.resource;
		if (image == null)
			return 0;
		var created = graphics.createTexture(image.width, image.height, [image.pixels]);
		copies.set(key, created);
		return created;
	}

	// The copy of a handle disposed, created again at its next draw.
	function forget(key:Int):Void {
		var copy = copies.remove(key);
		if (copy == 0)
			return;
		graphics.disposeTexture(copy);
		version++;
	}

	// After a lost context: the platform has disposed every texture, and each copy is created again at its next draw.
	function restored():Void {
		copies.clear();
		version++;
	}
}
