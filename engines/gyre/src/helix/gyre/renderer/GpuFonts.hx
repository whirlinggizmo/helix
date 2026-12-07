package helix.gyre.renderer;

import helix.platform.IGraphics;
import helix.services.fonts.FontData;

/** The GPU's copies of the fonts' atlases drawn, by their resources' handles, as `GpuImages` retains the images': each created at its first
	draw, disposed when its resource is replaced (created again at its next draw from the new data) or released, and created again at its
	next draw after a lost context. The built-in font's atlas is retained by the key `BUILT_IN`, which a handle never is. */
@:noCompletion
@:allow(helix.gyre)
class GpuFonts {
	// The key of the built-in font's atlas.
	static inline final BUILT_IN = -1;

	final graphics:IGraphics;
	// The GPU texture of each font's atlas, by its handle.
	final copies = new Map<Int, Int>();

	function new(graphics:IGraphics, resources:Resources) {
		this.graphics = graphics;
		resources.replaceListeners.push((handle, _) -> forget(handle.toInt()));
		resources.releaseListeners.push((handle, _) -> forget(handle.toInt()));
	}

	// The GPU texture of a font's atlas by its key, created at its first draw.
	function texture(key:Int, font:FontData):Int {
		var copy = copies.get(key);
		if (copy != null)
			return copy;
		var atlas = font.atlas;
		var created = graphics.createTexture(atlas.width, atlas.height, [atlas.pixels]);
		copies.set(key, created);
		return created;
	}

	// The copy of a key disposed, created again at its next draw.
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
	}
}
