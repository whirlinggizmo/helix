package helix.gyre;

import helix.services.images.EncodedImageData;
import helix.services.images.Images;

/** The images in files of their own that the models' files name, shared by path: every model whose file names one has the same resource,
	read, decoded and uploaded once. The path is normalized, so `items/../metal.jpg` and `metal.jpg` are one.

	A model's load begins a use of the image as it requests it, which its data then has (`ModelParts`), so the image stays from the first
	request to the last data's or material's release. A changed file replaces the image under its handle. Created by the first
	`Resources.loadModelData`. */
@:noCompletion
@:allow(helix.gyre)
class ModelImages {
	final resources:Resources;
	final images:Images;
	final watch:(path:String, changed:Void->Void) -> (Void->Void);
	final shared = new Map<String, SharedImage>();

	function new(resources:Resources, images:Images, watch:(path:String, changed:Void->Void) -> (Void->Void)) {
		this.resources = resources;
		this.images = images;
		this.watch = watch;
	}

	// A model's load requests an image (ModelImageLoader): the one loaded, at once, or the one that loads, or its load started.
	function load(path:String, loaded:(image:Null<EncodedImageData>) -> Void, failed:(why:String) -> Void):Void->Void {
		var key = haxe.io.Path.normalize(path);
		var image = shared.get(key);
		if (image == null) {
			image = new SharedImage();
			shared.set(key, image);
			start(key, path, image);
		}
		var request = {loaded: loaded, failed: failed};
		if (image.handle != ResourceHandle.none) {
			resources.beginUse(image.handle);
			loaded(image.handle.resource);
		} else
			image.waiting.push(request);
		var ended = false;
		return () -> {
			if (ended)
				return;
			ended = true;
			if (image.waiting.remove(request)) {
				if (image.waiting.length == 0 && image.abort != null) {
					image.abort();
					shared.remove(key);
				}
			} else if (image.handle != ResourceHandle.none)
				resources.endUse(image.handle);
		};
	}

	// The first load of an image, its uses those that wait for it once it is there. One that fails is requested again by the next model.
	function start(key:String, path:String, image:SharedImage):Void
		image.abort = images.loadAsEncoded(path, found -> {
			image.abort = null;
			var waiting = image.waiting.splice(0, image.waiting.length);
			image.handle = new ResourceHandle(resources.createOwned(found, i -> (i : EncodedImageData).dispose()));
			for (_ in 1...waiting.length)
				resources.beginUse(image.handle);
			image.unwatch = watch(path, () -> reload(path, image));
			for (request in waiting)
				request.loaded(found);
		}, why -> {
			image.abort = null;
			shared.remove(key);
			for (request in image.waiting.splice(0, image.waiting.length))
				request.failed(why);
		});

	// A changed file's image loaded, and replaced under its handle.
	function reload(path:String, image:SharedImage):Void {
		if (image.abort != null)
			image.abort();
		image.abort = images.loadAsEncoded(path, found -> {
			image.abort = null;
			resources.replaceCreated(image.handle.toInt(), found);
		}, why -> {
			image.abort = null;
			helix.log.Log.warn('$why; the image as it was is still drawn', "resources");
		});
	}

	// The handle of a model's image that is shared, or ResourceHandle.none for one of the model's own.
	function handleOf(image:Null<EncodedImageData>):ResourceHandle<EncodedImageData> {
		if (image == null || image.path == "")
			return ResourceHandle.none;
		var found = shared.get(haxe.io.Path.normalize(image.path));
		return found != null && found.handle != ResourceHandle.none && found.handle.resource == image ? found.handle : ResourceHandle.none;
	}

	// A released resource, by the resources' listener: an image without a model left is forgotten.
	function forget(handle:Int):Void
		for (key => image in shared)
			if (image.handle.toInt() == handle) {
				shared.remove(key);
				if (image.unwatch != null)
					image.unwatch();
				if (image.abort != null)
					image.abort();
				return;
			}
}

/** An image shared by path: its resource's handle, `ResourceHandle.none` while it first loads, the loads of models that wait for it, and what
	aborts its load and ends its watch. */
private class SharedImage {
	/** Gets or sets its resource's handle. */
	public var handle:ResourceHandle<EncodedImageData> = ResourceHandle.none;

	/** Gets the loads that wait for it. */
	public final waiting:Array<{loaded:(image:Null<EncodedImageData>) -> Void, failed:(why:String) -> Void}> = [];

	/** Gets or sets what aborts its load, or null without one. */
	public var abort:Null<Void->Void> = null;

	/** Gets or sets what ends the watch of its file. */
	public var unwatch:Null<Void->Void> = null;

	/** Creates an image that isn't loaded. */
	public function new() {}
}
