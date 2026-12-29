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
	final copies = new HandleValues();
	// The GPU texture of the built-in font's atlas, 0 until its first draw.
	var builtIn = 0;

	function new(graphics:IGraphics, resources:Resources) {
		this.graphics = graphics;
		resources.replaceListeners.push((handle, _) -> forget(handle.toInt()));
		resources.releaseListeners.push((handle, _) -> forget(handle.toInt()));
	}

	// The GPU texture of a font's atlas by its key, created at its first draw.
	function texture(key:Int, font:FontData):Int {
		var copy = key == BUILT_IN ? builtIn : copies.get(key);
		if (copy != 0)
			return copy;
		var atlas = font.atlas;
		var created = graphics.createTexture(atlas.width, atlas.height, [atlas.pixels]);
		if (key == BUILT_IN)
			builtIn = created;
		else
			copies.set(key, created);
		return created;
	}

	// The copy of a handle's font disposed, created again at its next draw.
	function forget(handle:Int):Void {
		var copy = copies.remove(handle);
		if (copy != 0)
			graphics.disposeTexture(copy);
	}

	// After a lost context: the platform has disposed every texture, and each copy is created again at its next draw.
	function restored():Void {
		copies.clear();
		builtIn = 0;
	}
}
