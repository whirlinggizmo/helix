package helix.gyre.renderer;

import helix.platform.IDecodedImage;
import helix.platform.IGraphics;
import helix.services.images.ImageData;
import helix.services.models.ModelImage;

/** The GPU's copies of the textures surfaces in 3D are drawn with, each created at its first draw: an image's with its mipmaps, by its
	resource's handle, computed on the CPU (`ImageData.getMipmaps`), apart from the UI's copy without them (`GpuImages`); and an image
	read from a model's file, from the image decoded for the GPU, which is then disposed. An image's copy is disposed when its resource is
	replaced or released, and a file's images' copies when its model's data is. After a lost context, every copy is created again at its
	next draw, and a file's image is decoded again first, the surfaces using it not drawn until it is. */
@:noCompletion
@:allow(helix.gyre)
class SurfaceTextures {
	final graphics:IGraphics;
	final application:Application;
	// The GPU texture of each image's handle, with its mipmaps.
	final copies = new Map<Int, Int>();
	// The GPU texture of each model's image.
	final fileCopies = new haxe.ds.ObjectMap<ModelImage, Int>();
	// The images whose copies were created, by their model's data, so a release disposes them.
	final byData = new haxe.ds.ObjectMap<{}, Array<ModelImage>>();
	// The images decoded again after a lost context: the decodes in flight, by their aborts, and the images decoded.
	final decoding = new haxe.ds.ObjectMap<ModelImage, Void->Void>();
	final decoded = new haxe.ds.ObjectMap<ModelImage, IDecodedImage>();

	function new(graphics:IGraphics, application:Application) {
		this.graphics = graphics;
		this.application = application;
		var resources = application.resources;
		resources.replaceListeners.push((handle, old) -> {
			forget(handle.toInt());
			forgetData(old);
		});
		resources.releaseListeners.push((handle, resource) -> {
			forget(handle.toInt());
			forgetData(resource);
		});
	}

	// The GPU texture of an image's handle with its mipmaps, created at its first draw; 0 for an image that isn't ready.
	function texture(handle:ResourceHandle<ImageData>):Int {
		var key = handle.toInt();
		var copy = copies.get(key);
		if (copy != null)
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

	// The GPU texture of a model's image, created at its first draw; 0 while it is decoded again.
	function fileTexture(image:ModelImage, data:Null<{}>):Int {
		var copy = fileCopies.get(image);
		if (copy != null)
			return copy;
		var picture = image.takeDecoded();
		if (picture == null) {
			picture = decoded.get(image);
			decoded.remove(image);
		}
		if (picture == null) {
			if (!decoding.exists(image))
				decoding.set(image, application.useImages().decodeForGpu(image.encoded, d -> {
					decoding.remove(image);
					decoded.set(image, d);
				}, why -> {
					decoding.remove(image);
					helix.log.Log.warn('a model\'s image couldn\'t be decoded again: $why', "gyre");
				}));
			return 0;
		}
		var created = graphics.createTextureFromImage(picture);
		picture.dispose();
		fileCopies.set(image, created);
		if (data != null) {
			var list = byData.get(data);
			if (list == null)
				byData.set(data, list = []);
			list.push(image);
		}
		return created;
	}

	// The copy of an image's handle disposed, created again at its next draw.
	function forget(key:Int):Void {
		var copy = copies.get(key);
		if (copy != null) {
			copies.remove(key);
			graphics.disposeTexture(copy);
		}
	}

	// The copies of a model's data's images disposed, as the data is released or replaced.
	function forgetData(data:Null<Any>):Void {
		if (data == null)
			return;
		var list = byData.get(data);
		if (list == null)
			return;
		byData.remove(data);
		for (image in list) {
			var copy = fileCopies.get(image);
			if (copy != null) {
				fileCopies.remove(image);
				graphics.disposeTexture(copy);
			}
			var abort = decoding.get(image);
			if (abort != null) {
				abort();
				decoding.remove(image);
			}
			var picture = decoded.get(image);
			if (picture != null) {
				picture.dispose();
				decoded.remove(image);
			}
		}
	}

	// After a lost context: the platform has disposed every texture, and each copy is created again at its next draw.
	function restored():Void {
		copies.clear();
		fileCopies.clear();
	}
}
