package helix.gyre;

import helix.services.images.ImageData;

/** The textures a material sets on its surface shader's samplers, by name, each retained. Created by the first texture set. */
@:noCompletion
@:allow(helix.gyre)
class SurfaceTextureValues {
	final names:Array<String> = [];
	final handles:Array<ResourceHandle<ImageData>> = [];

	function new() {}

	// A texture set, its use begun and the last one's ended.
	function set(name:String, handle:ResourceHandle<ImageData>):Void {
		var i = names.indexOf(name);
		if (i < 0) {
			i = names.length;
			names.push(name);
			handles.push(ResourceHandle.none);
		}
		var old = handles[i];
		if (old.toInt() == handle.toInt())
			return;
		Resources.beginObjectUse(handle);
		handles[i] = handle;
		Resources.endObjectUse(old);
	}

	// A texture as it was last set, or ResourceHandle.none.
	function get(name:String):ResourceHandle<ImageData> {
		var i = names.indexOf(name);
		return i < 0 ? ResourceHandle.none : handles[i];
	}

	// Whether every texture has loaded or failed.
	function settled():Bool {
		for (handle in handles)
			if (handle != ResourceHandle.none && !handle.ready && !handle.failed)
				return false;
		return true;
	}

	// A copy, its uses begun.
	function copy():SurfaceTextureValues {
		var other = new SurfaceTextureValues();
		for (i in 0...names.length)
			other.set(names[i], handles[i]);
		return other;
	}

	// The uses ended, as the material is released.
	function release():Void
		for (handle in handles)
			Resources.endObjectUse(handle);
}
