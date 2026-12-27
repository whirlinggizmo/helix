package helix.services.images;

import haxe.io.Bytes;
import helix.platform.IDecodedImage;
import helix.platform.IImageDecoder;
import helix.platform.IPollable;
import helix.services.assets.Assets;

/** Provides images by path: each file located through the assets, decoded off the main thread where the platform can, into pixels.

	Images doesn't draw anything or store anything on the GPU: what an application draws with is its own (`IGraphics.createTexture`
	accepts an image's pixels as they are). The application polls it once a frame, as it does the decoder.

	```haxe
	var images = new Images(decoder, assets);
	images.load("player.png", image -> texture = graphics.createTexture(image.width, image.height, [image.pixels]));
	``` */
class Images implements IPollable {
	/** Creates the images over the platform's decoder, locating files through the assets.

		@param decoder  The platform's image decoder.
		@param assets  Where files are located. */
	public function new(decoder:IImageDecoder, assets:Assets) {
		this.decoder = decoder;
		this.assets = assets;
	}

	/** Loads an image file and decodes it: PNG, JPEG, BMP, TGA, or a GIF's first frame.

		One of `loaded` or `failed` is called once, at a later `poll`, never during this call.
		@param path  The file, as the assets name it.
		@param loaded  Receives the image.
		@param failed  Optional. Receives why it couldn't be loaded or decoded. When omitted, the failure is logged.
		@return  A function that aborts the load; the callbacks aren't called after it, and once one was, it doesn't do anything. */
	public function load(path:String, loaded:ImageData->Void, ?failed:String->Void):Void->Void {
		var request = new Request(path, failed);
		request.loaded = loaded;
		requests.push(request);
		var abortLoad = assets.read(path, bytes -> if (!request.aborted) decodeInto(request, bytes), message -> if (!request.aborted) {
			request.message = message;
			ready.push(request);
		});
		return () -> {
			request.abort();
			abortLoad();
		};
	}

	/** Loads an image file as it is encoded, decoded for the GPU beside it, for an image that is drawn and whose pixels aren't read or changed:
		`load` returns an image's pixels, which stay in memory.

		One of `loaded` or `failed` is called once, at a later `poll`, never during this call.
		@param path  The file, as the assets name it.
		@param loaded  Receives the image, which the receiver disposes.
		@param failed  Optional. Receives why it couldn't be loaded or decoded, the file named. When omitted, the failure is logged.
		@return  A function that aborts the load; the callbacks aren't called after it, and once one was, it doesn't do anything. */
	public function loadAsEncoded(path:String, loaded:EncodedImageData->Void, ?failed:String->Void):Void->Void {
		var aborted = false, abortDecode:Null<Void->Void> = null;
		var fail = (message:String) -> if (failed != null) failed(message) else helix.log.Log.warn(message, "images");
		var abortLoad = assets.read(path,
			bytes -> if (!aborted) abortDecode = decodeForGpu(bytes, image -> loaded(new EncodedImageData(path, bytes, image)),
				message -> fail('$path: $message')),
			fail);
		return () -> {
			aborted = true;
			abortLoad();
			if (abortDecode != null)
				abortDecode();
		};
	}

	/** Decodes an image contained in other bytes, such as a model's.

		One of `decoded` or `failed` is called once, at a later `poll`, never during this call.
		@param encoded  The image file's bytes.
		@param decoded  Receives the image, its `path` "".
		@param failed  Optional. Receives why it couldn't be decoded. When omitted, the failure is logged.
		@return  A function that aborts the decode; the callbacks aren't called after it, and once one was, it doesn't do anything. */
	public function decode(encoded:Bytes, decoded:ImageData->Void, ?failed:String->Void):Void->Void {
		var request = new Request("", failed);
		request.loaded = decoded;
		requests.push(request);
		decodeInto(request, encoded);
		return request.abort;
	}

	/** Decodes an image file for the GPU (`IImageDecoder.decodeForGpu`): in a page the browser's decoded image, uploaded as it is by
		`IGraphics.createTextureFromImage`, so the application never stores its pixels; natively the pixels.

		One of `decoded` or `failed` is called once, at a later `poll`, never during this call.
		@param encoded  The image file's bytes.
		@param decoded  Receives the image, which the receiver disposes once uploaded.
		@param failed  Optional. Receives why it couldn't be decoded. When omitted, the failure is logged.
		@return  A function that aborts the decode; the callbacks aren't called after it, and once one was, it doesn't do anything. An
			image decoded after the abort is disposed. */
	public function decodeForGpu(encoded:Bytes, decoded:IDecodedImage->Void, ?failed:String->Void):Void->Void {
		var request = new Request("", failed);
		request.loadedForGpu = decoded;
		requests.push(request);
		decoder.decodeForGpu(encoded, image -> {
			if (request.aborted || disposed) {
				image.dispose();
				return;
			}
			request.forGpu = image;
			ready.push(request);
		}, message -> {
			if (request.aborted || disposed)
				return;
			request.message = message;
			ready.push(request);
		});
		return request.abort;
	}

	/** Delivers what was loaded and decoded since the last poll. */
	public function poll():Void {
		var now = ready;
		ready = [];
		for (request in now) {
			requests.remove(request);
			if (request.aborted) {
				if (request.forGpu != null)
					request.forGpu.dispose();
				continue;
			}
			request.aborted = true;
			if (request.forGpu != null)
				request.loadedForGpu(request.forGpu);
			else if (request.image != null)
				request.loaded(request.image);
			else if (request.failed != null)
				request.failed(request.message);
			else
				helix.log.Log.warn(request.message, "images");
		}
	}

	/** Aborts every load and decode in flight. The images aren't used after it. */
	public function dispose():Void {
		for (request in requests)
			request.abort();
		for (request in ready)
			if (request.forGpu != null)
				request.forGpu.dispose();
		requests = [];
		ready = [];
		disposed = true;
	}

	final decoder:IImageDecoder;
	final assets:Assets;
	var requests:Array<Request> = [];
	// Completed since the last poll, delivered at the next.
	var ready:Array<Request> = [];
	var disposed = false;

	function decodeInto(request:Request, bytes:Bytes):Void {
		decoder.decode(bytes, (pixels, width, height) -> {
			if (request.aborted || disposed)
				return;
			request.image = new ImageData(request.path, width, height, pixels);
			ready.push(request);
		}, message -> {
			if (request.aborted || disposed)
				return;
			request.message = request.path == "" ? message : '${request.path}: $message';
			ready.push(request);
		});
	}
}

/** One load or decode in flight: what to call, and its result once it arrived. */
private class Request {
	/** Gets the path, or "" for a decode. */
	public final path:String;

	/** Gets what receives a failure, or null to log it. */
	public final failed:Null<String->Void>;

	/** Gets or sets what receives the image. */
	public var loaded:ImageData->Void = null;

	/** Gets or sets the image, once decoded. */
	public var image:Null<ImageData> = null;

	/** Gets or sets what receives the image decoded for the GPU (`decodeForGpu`). */
	public var loadedForGpu:IDecodedImage->Void = null;

	/** Gets or sets the image decoded for the GPU, once it is. */
	public var forGpu:Null<IDecodedImage> = null;

	/** Gets or sets why it failed. */
	public var message = "";

	/** Gets or sets whether it was aborted or completed, so its callbacks aren't called again. */
	public var aborted = false;

	/** Creates a request. */
	public function new(path:String, failed:Null<String->Void>) {
		this.path = path;
		this.failed = failed;
	}

	/** Aborts it. */
	public function abort():Void
		aborted = true;
}
