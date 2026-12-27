package helix.gyre.renderer;

import helix.platform.IDecodedImage;
import helix.platform.IGraphics;
import helix.services.images.ImageData;
import helix.services.images.EncodedImageData;

/** The GPU's copies of the textures surfaces in 3D are drawn with, each created at its first draw by its resource's handle: an
	image's with its mipmaps, computed on the CPU (`ImageData.getMipmaps`), apart from the UI's copy without them (`GpuImages`); and an
	image read from a model's file, from the image decoded for the GPU, which is then disposed, its mipmaps computed by the GPU. A copy is disposed when its resource is
	replaced or released: a file's image is a resource its data and its materials retain, so a material used after its data's
	release still draws it. After a lost context, every copy is created again at its next draw, and a file's image is decoded again
	first, the surfaces using it not drawn until it is. */
@:noCompletion
@:allow(helix.gyre)
class SurfaceTextures {
	final graphics:IGraphics;
	final application:Application;
	// The GPU texture of each image's handle: each with its mipmaps; 0 for one without a copy.
	final copies = new HandleValues();
	// The model's images decoded again after a lost context, by their handles: the decodes in flight, by their aborts, and the images
	// decoded.
	final decoding = new Map<Int, Void->Void>();
	final decoded = new Map<Int, IDecodedImage>();

	function new(graphics:IGraphics, application:Application) {
		this.graphics = graphics;
		this.application = application;
		var resources = application.resources;
		resources.replaceListeners.push((handle, _) -> forget(handle.toInt()));
		resources.releaseListeners.push((handle, _) -> forget(handle.toInt()));
	}

	// The GPU texture of an image's handle with its mipmaps, created at its first draw; 0 for an image that isn't ready.
	function texture(handle:ResourceHandle<ImageData>):Int {
		var key = handle.toInt();
		var copy = copies.get(key);
		if (copy != 0)
			return copy;
		var image = handle.resource;
		if (image == null)
			return 0;
		var levels = [image.pixels];
		for (level in image.getMipmaps())
			levels.push(level.pixels);
		var created = graphics.createTexture(image.width, image.height, levels);
		copies.set(key, created);
		return created;
	}

	// The GPU texture of a model's image's handle, created at its first draw; 0 while it is decoded again.
	function fileTexture(handle:ResourceHandle<EncodedImageData>):Int {
		var key = handle.toInt();
		var copy = copies.get(key);
		if (copy != 0)
			return copy;
		var image = handle.resource;
		if (image == null)
			return 0;
		var picture = image.takeDecoded();
		if (picture == null) {
			picture = decoded.get(key);
			decoded.remove(key);
		}
		if (picture == null) {
			if (!decoding.exists(key))
				decoding.set(key, application.useImages().decodeForGpu(image.encoded, d -> {
					decoding.remove(key);
					decoded.set(key, d);
				}, why -> {
					decoding.remove(key);
					helix.log.Log.warn('a model\'s image couldn\'t be decoded again: $why', "gyre");
				}));
			return 0;
		}
		var created = graphics.createTextureFromImage(picture, true);
		picture.dispose();
		copies.set(key, created);
		return created;
	}

	// The copy of an image's handle disposed, created again at its next draw, and a decode of a model's image stopped.
	function forget(key:Int):Void {
		var copy = copies.remove(key);
		if (copy != 0)
			graphics.disposeTexture(copy);
		var abort = decoding.get(key);
		if (abort != null) {
			abort();
			decoding.remove(key);
		}
		var picture = decoded.get(key);
		if (picture != null) {
			picture.dispose();
			decoded.remove(key);
		}
	}

	// After a lost context: the platform has disposed every texture, and each copy is created again at its next draw.
	function restored():Void {
		copies.clear();
	}
}
