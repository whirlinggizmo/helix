package helix.services.images;

import haxe.io.Bytes;
import helix.platform.IDecodedImage;

/** Represents an image as its file has it, encoded, and ready to be uploaded to the GPU: for an image that is drawn, whose pixels an application
	doesn't read or change. `ImageData` is an image's pixels.

	`Images.loadAsEncoded` loads one, and a model's images are these (`ModelData.images`). It has the image decoded for the GPU too, which what uploads
	it receives once (`takeDecoded`) and disposes once sent, so an application never stores its pixels. `encoded` stays, for `Images.decodeForGpu` to
	decode it again, as a texture lost with the GPU's context is, for `Images.decode` to return its pixels, or to write to a file. */
class EncodedImageData {
	/** Gets the path of the image's own file, as the assets name it, or "" for an image contained in another file, such as a model's. */
	public final path:String;

	/** Gets the image file's bytes: the file at `path`, or the bytes that contain the image (a model's glTF buffer view, or a `data:` URI
		decoded). `Images.decodeForGpu` decodes them again. */
	public final encoded:Bytes;

	/** Gets its width, in pixels. */
	public final width:Int;

	/** Gets its height, in pixels. */
	public final height:Int;

	var decoded:Null<IDecodedImage>;

	@:allow(helix.services.images)
	@:allow(helix.services.models)
	function new(path:String, encoded:Bytes, decoded:IDecodedImage) {
		this.path = path;
		this.encoded = encoded;
		this.decoded = decoded;
		width = decoded.width;
		height = decoded.height;
	}

	/** Returns the image decoded for the GPU, once: the caller owns it, uploads it (`IGraphics.createTextureFromImage`) or reads its
		pixels, and disposes it after.

		@return  The decoded image, or null once it was returned or disposed. */
	public function takeDecoded():Null<IDecodedImage> {
		var image = decoded;
		decoded = null;
		return image;
	}

	/** Frees the decoded image while it is retained. `encoded` stays. */
	public function dispose():Void {
		if (decoded != null)
			decoded.dispose();
		decoded = null;
	}
}
