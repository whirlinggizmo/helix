package helix.raylib.internal;

import haxe.io.Bytes;
import helix.platform.IDecodedImage;
import helix.services.images.ImageData;

/** Stores every texture an application has, by the id its `Texture2D` contains: one GPU texture for each file however often it is
	loaded, counted by its holders (docs/DECISIONS.md 25) and freed when the last releases it, and sent to the GPU when first drawn
	rather than when loaded; a cubemap (`fromCube`) is one too. A holder is the application, from each load of it (`fromImage`,
	`fromDecoded`, `fromEncoded`, `fromHandle`, `fromCube`) until `releaseHeld`, or a material map using it (`retain`, `release`); the
	application's references are counted apart too, so `UnloadTexture` on a map's copy releases one of them first. */
@:noCompletion
class Textures {
	/** The id of raylib's default texture, rlgl's 1x1 white pixel (`rlGetTextureIdDefault`): the frame's white texture, which
		`LoadMaterialDefault`'s diffuse map and the shapes draw with. It is never freed: `release` and `retain` leave it. */
	public static inline final DEFAULT = 1;

	static var next = DEFAULT + 1;
	// Whether a lost GPU context is restored (IGraphics: in a page; natively it isn't recovered), so a texture without a file retains
	// its pixels for the restore.
	static inline var RESTORES = #if js true #else false #end;
	static final entries = new Map<Int, Entry>();
	static final byPath = new Map<String, Int>();

	/** Returns the id of a file's texture, shared with its earlier loads while any retains it, retained by the application: the image is
		sent to the GPU when first drawn.

		@param path  The file (or a key of its own, as a model's image's), or "" for an image without a file, which is never shared.
		@param image  Its pixels, used unless a load of the file is retained.
		@param levels  Optional. Its mipmaps, 8-bit RGBA, each half the size of the last; the texture doesn't have any when omitted.
		@return  The id. */
	public static function fromImage(path:String, image:ImageData, ?levels:Array<haxe.io.Bytes>):Int {
		restores();
		if (path != "" && byPath.exists(path)) {
			var id = byPath.get(path), e = entries.get(id);
			e.refs++;
			e.held++;
			return id;
		}
		var id = next++;
		entries.set(id, {
			path: path,
			image: image,
			gpu: 0,
			refs: 1,
			held: 1,
			levels: levels,
			width: image.width,
			height: image.height,
			keep: path == "" && RESTORES});
		if (path != "")
			byPath.set(path, id);
		return id;
	}

	/** Returns the id of a file's texture from its image decoded for the GPU (`Runtime.picture`), shared with its earlier loads while any
		retains it, retained by the application: the image is sent to the GPU as it is when first drawn, and is released then
		(`Runtime.forgetPicture`).

		@param path  The file.
		@param picture  Its image decoded for the GPU, used unless a load of the file is retained, and null when one is.
		@return  The id. */
	public static function fromDecoded(path:String, picture:Null<helix.platform.IDecodedImage>):Int {
		restores();
		if (refetch == null)
			// A file the fetch doesn't decode (a QOI's) doesn't produce a picture: lost for good then, like a failure.
			refetch = (path, failed) -> Runtime.fetchImage(path, error -> if (error != null || Runtime.picture(path) == null) failed());
		if (byPath.exists(path)) {
			var id = byPath.get(path), e = entries.get(id);
			e.refs++;
			e.held++;
			return id;
		}
		var id = next++;
		entries.set(id, {
			path: path,
			image: null,
			decoded: picture,
			gpu: 0,
			refs: 1,
			held: 1,
			width: picture.width,
			height: picture.height
		});
		byPath.set(path, id);
		return id;
	}

	/** Returns the id of a texture stored by a key of its own, a model's image's (`Models.give`), shared with its earlier creations
		while any retains it, retained by the application. It is created from the image decoded for the GPU, which is sent to the GPU as
		it is when first drawn and is disposed then, or from pixels produced from it (`derive`). Without a picture, and after the GPU's
		context is lost and restored (`graphicsRestored`), the image file is decoded again (`Runtime.decoding`), the texture not drawn
		until it is.

		@param key  The key.
		@param encoded  The image file's bytes, retained for decoding it again.
		@param picture  Its image decoded for the GPU, or null to decode `encoded` now. Ignored when the key is retained. Without
			`derive` the texture owns it and disposes it once sent; with `derive` it stays the caller's.
		@param derive  Optional. Produces the texture's pixels from the decoded image (one channel of it), in place of sending the image
			as it is. An image decoded here is disposed after it.
		@return  The id. */
	public static function fromEncoded(key:String, encoded:Bytes, picture:Null<IDecodedImage>, ?derive:IDecodedImage->ImageData):Int {
		restores();
		if (redecode == null)
			redecode = (e, id) -> {
				e.refetching = true;
				Runtime.decoding.decodeForGpu(e.encoded, decoded -> {
					if (entries.get(id) != e || !e.refetching || e.gpu != 0) {
						decoded.dispose();
						return;
					}
					e.refetching = false;
					e.width = decoded.width;
					e.height = decoded.height;
					if (e.derive != null) {
						e.image = e.derive(decoded);
						e.owned = true;
						decoded.dispose();
					} else
						e.decoded = decoded;
				}, _ -> if (entries.get(id) == e && e.refetching) {
					e.refetching = false;
					e.lost = true;
				});
			};
		if (byPath.exists(key)) {
			var id = byPath.get(key), e = entries.get(id);
			e.refs++;
			e.held++;
			return id;
		}
		var id = next++;
		var e:Entry = {
			path: key,
			image: null,
			encoded: encoded,
			derive: derive,
			gpu: 0,
			refs: 1,
			held: 1
		};
		entries.set(id, e);
		byPath.set(key, id);
		if (picture == null) {
			redecode(e, id);
			return id;
		}
		e.width = picture.width;
		e.height = picture.height;
		if (derive != null) {
			e.image = derive(picture);
			e.owned = true;
		} else
			e.decoded = picture;
		return id;
	}

	/** Returns a texture's width in pixels, or 0 for an id without a texture (a render texture's or the default font's, created
		elsewhere, is 0 too).

		@param id  The texture's id. */
	public static function widthOf(id:Int):Int {
		var e = entries.get(id);
		return e == null ? 0 : e.width;
	}

	/** Returns a texture's height in pixels, or 0 as `widthOf` is.

		@param id  The texture's id. */
	public static function heightOf(id:Int):Int {
		var e = entries.get(id);
		return e == null ? 0 : e.height;
	}

	// Claims a texture's pixels from its image decoded for the GPU, as its own, when an application touches them before it is drawn: the
	// picture is released, a load of the file again decoding it again.
	static function materialize(e:Entry):Void {
		var picture = e.decoded;
		if (picture == null)
			return;
		var pixels = picture.pixels();
		e.image = new ImageData(e.path, picture.width, picture.height, pixels.sub(0, pixels.length));
		e.owned = true;
		dropPicture(e);
	}

	// Releases a texture's image decoded for the GPU: a file's through Runtime.pictures, which stores it; a key's, or one without a
	// file, disposed here.
	static function dropPicture(e:Entry):Void {
		var picture = e.decoded;
		e.decoded = null;
		if (picture == null)
			return;
		if (e.path != "" && e.encoded == null)
			Runtime.forgetPicture(e.path);
		else
			picture.dispose();
	}

	/** Returns an id for a texture already on the GPU, retained by the application: a render texture's, or the default font's.

		@param gpu  Its handle.
		@return  The id. */
	public static function fromHandle(gpu:Int):Int {
		restores();
		var id = next++;
		entries.set(id, {
			path: "",
			image: null,
			gpu: gpu,
			refs: 1,
			held: 1,
			external: true
		});
		return id;
	}

	/** Forgets a texture `fromHandle` created without freeing its GPU handle, which its owner frees: a render target's depth texture
		(`LoadShadowmapRenderTexture`), freed with its target.

		@param id  The texture's id. */
	public static function forgetHandle(id:Int):Void {
		var e = entries.get(id);
		if (e == null)
			return;
		samplings.remove(e.gpu);
		entries.remove(id);
		forget(id);
	}

	// Whether graphicsRestored is in Runtime.restoring: placed there as the first texture is created.
	static var restoring = false;

	// Decodes a file again after a restore (Runtime.fetchImage), set as the first file's texture is created (fromDecoded), so an
	// application that doesn't load any file doesn't link the loading.
	static var refetch:Null<(path:String, failed:Void->Void) -> Void> = null;

	// Generates a texture's mipmaps again from its picture after a restore, set as the first are generated (generateMipmaps), so an
	// application that doesn't generate any doesn't link any mipmap builder.
	static var remipmap:Null<Entry->Void> = null;

	// Decodes a keyed texture's image file again (Runtime.decoding), set as the first is created (fromEncoded), so an application that
	// doesn't load any model doesn't link the decoding here.
	static var redecode:Null<(e:Entry, id:Int) -> Void> = null;

	static function restores():Void {
		if (restoring)
			return;
		restoring = true;
		Runtime.restoring.push(graphicsRestored);
	}

	/** Retains a texture's pixels in memory once they are sent, so a lost GPU context recovers them (`graphicsRestored`): a font's
		atlas, small and costly to create again. Ignored for a texture already sent, or a cubemap (whose pixels are retained where a
		context can be lost).

		@param id  The texture's id. */
	public static function keepPixels(id:Int):Void {
		var e = entries.get(id);
		if (e != null && e.cube == null)
			e.keep = true;
	}

	/** Sends every texture again, after the GPU's context was lost and restored (`Event.GraphicsRestored`): its GPU copy is lost, so
		each is sent to the GPU again when next drawn, from what is in memory. A file's is decoded again from its bytes
		(`Runtime.fetchImage`), or created from its pixels when an application requested them; a model's image's from its file's bytes
		stored with it (`fromEncoded`); one retained (`keepPixels`) from them; a render texture's handle the platform recreated, blank.
		The rest, pixels sent once and released (`LoadTextureFromImage`'s, a cubemap's), can't be restored: each isn't drawn and is
		warned of once. */
	public static function graphicsRestored():Void {
		samplings.clear();
		cubeHandles.clear();
		for (i in 0...gpus.length)
			gpus[i] = 0;
		for (id => e in entries) {
			if (e.gpu == 0)
				continue;
			if (e.external) {
				if (e.sampling != null)
					samplings.set(e.gpu, e.sampling);
				continue;
			}
			e.gpu = 0;
			if (e.keep && (e.image != null || e.cube != null))
				continue;
			e.image = null;
			e.levels = null;
			if (e.cube != null) {
				e.lost = true;
				continue;
			}
			if (e.encoded != null) {
				redecode(e, id);
				continue;
			}
			var pixels = e.path != "" ? Runtime.images.get(e.path) : null;
			if (pixels != null) {
				e.image = pixels;
				e.owned = false;
			} else if (e.path != "" && refetch != null && (Runtime.picture(e.path) != null || Runtime.files.exists(e.path))) {
				e.refetching = true;
				refetch(e.path, () -> if (entries.get(id) == e) {
					e.refetching = false;
					e.lost = true;
				});
			} else
				e.lost = true;
		}
	}

	/** Returns the id of a cubemap, retained by the application: its faces are sent to the GPU when first drawn. It is sampled linearly,
		through its mipmaps when it has them, as rlgl's cubemaps are, and its sampling remains unchanged by `setSampling`.

		@param size  Each face's width and height, in pixels.
		@param levels  Its levels, each half the size of the last and at least 1: each its six faces, 8-bit RGBA, in the order +X, -X, +Y,
			-Y, +Z, -Z, rows top first.
		@return  The id. */
	public static function fromCube(size:Int, levels:Array<haxe.io.Bytes>):Int {
		restores();
		var id = next++;
		entries.set(id, {
			path: "",
			image: null,
			gpu: 0,
			refs: 1,
			held: 1,
			width: size,
			height: size,
			cube: {size: size, levels: levels},
			sampling: new helix.platform.Sampling(Linear, Clamp, Clamp, levels.length > 1 ? Linear : None),
			keep: RESTORES
		});
		return id;
	}

	/** Returns whether a texture is a cubemap (`fromCube`).

		@param id  The texture's id.
		@return  True when it is. */
	public static function isCube(id:Int):Bool {
		var e = entries.get(id);
		return e != null && e.cube != null;
	}

	/** Returns whether a GPU texture is a cubemap's, so a draw binds it only where a program samples a cube.

		@param gpu  The GPU handle.
		@return  True when it is. */
	public static function isCubeHandle(gpu:Int):Bool
		return cubeHandles.exists(gpu);

	static final cubeHandles = new Map<Int, Bool>();

	/** Returns whether a file's texture (or a key's, as `fromImage` accepts it) is retained, so a load of it shares it.

		@param path  The file, or the key.
		@return  True when it is. */
	public static function hasPath(path:String):Bool
		return byPath.exists(path);

	/** Returns whether the application retains a texture: whether a load of it hasn't been released (`releaseHeld`).

		@param id  The texture's id.
		@return  True when it does. */
	public static function isHeld(id:Int):Bool {
		var e = entries.get(id);
		return e != null && e.held > 0;
	}

	/** Releases one of the application's references to a texture, freeing it when it was the last.

		@param id  The texture's id.
		@return  True when the texture is freed, as `release` reports. */
	public static function releaseHeld(id:Int):Bool {
		var e = entries.get(id);
		if (e != null && e.held > 0)
			e.held--;
		return release(id);
	}

	/** Sets how a texture is sampled, by its GPU handle when it has one, or once it is sent.

		@param id  The texture's id.
		@param sampling  The sampling. */
	public static function setSampling(id:Int, sampling:helix.platform.Sampling):Void {
		var e = entries.get(id);
		if (e == null || e.cube != null)
			return;
		e.sampling = sampling;
		if (e.gpu != 0)
			samplings.set(e.gpu, sampling);
	}

	/** How a texture is sampled until `setSampling` specifies otherwise: raylib's point filter, its mipmaps not read, repeating past its
		edges as rlLoadTexture sets on desktop GL. */
	public static final DEFAULT_SAMPLING = new helix.platform.Sampling(Nearest, Repeat, Repeat, None);

	/** Returns how a texture is drawn, by its GPU handle: as `setSampling` set, else `DEFAULT_SAMPLING`.

		@param gpu  The GPU handle.
		@return  The sampling. */
	public static function samplingOf(gpu:Int):helix.platform.Sampling {
		var s = samplings.get(gpu);
		return s == null ? DEFAULT_SAMPLING : s;
	}

	static final samplings = new Map<Int, helix.platform.Sampling>();

	/** Returns how a texture is sampled, by its id: as `setSampling` set, else `DEFAULT_SAMPLING`.

		@param id  The texture's id.
		@return  The sampling. */
	public static function samplingOfId(id:Int):helix.platform.Sampling {
		var e = entries.get(id);
		return e == null || e.sampling == null ? DEFAULT_SAMPLING : e.sampling;
	}

	/** Returns a texture's pixels while they are in memory: those not yet sent to the GPU, or the image file it was loaded from.

		@param id  The texture's id.
		@return  The image (`DEFAULT`'s its white pixel), or null when its pixels are only on the GPU. */
	public static function imageOf(id:Int):Null<ImageData> {
		if (id == DEFAULT) {
			var white = haxe.io.Bytes.alloc(4);
			white.fill(0, 4, 255);
			return new ImageData("", 1, 1, white);
		}
		var e = entries.get(id);
		if (e == null)
			return null;
		if (e.image != null)
			return e.image;
		if (e.decoded != null && (e.path == "" || e.encoded != null))
			return new ImageData(e.path, e.decoded.width, e.decoded.height, e.decoded.pixels());
		return e.path != "" && e.encoded == null ? Runtime.image(e.path) : null;
	}

	/** Returns a texture's GPU handle, sending it to the GPU if this is its first use.

		@param id  The texture's id.
		@return  The handle, the frame's white texture for `DEFAULT`, or 0 for an id without a texture. */
	public static function handle(id:Int):Int {
		var gpu = id > 0 && id < gpus.length ? gpus[id] : 0;
		return gpu != 0 ? gpu : send(id);
	}

	// Each texture's GPU handle by its id, once `send` has returned one, else 0: what `handle` reads before anything else. A handle that
	// changes or is removed (`graphicsRestored`, `generateMipmaps`, `release`) is forgotten here, and `send` locates it again.
	static final gpus:Array<Int> = [];

	// Forgets a texture's GPU handle in `gpus`.
	static function forget(id:Int):Void {
		if (id > 0 && id < gpus.length)
			gpus[id] = 0;
	}

	// Returns a texture's GPU handle, sending it to the GPU if this is its first use, and stores it in `gpus`: `handle` once its handle
	// isn't stored.
	static function send(id:Int):Int {
		if (id == DEFAULT)
			return Runtime.frame.white;
		var e = entries.get(id);
		if (e == null)
			return 0;
		if (e.gpu == 0 && e.refetching && e.encoded == null) {
			// A file decoded again after a restore: its picture, once it is there.
			var picture = Runtime.picture(e.path);
			if (picture != null) {
				e.decoded = picture;
				e.refetching = false;
			}
		}
		if (e.gpu == 0 && e.lost && !e.warned) {
			e.warned = true;
			Runtime.log(4, 'TEXTURE: [ID $id] Lost with the GPU context and not in memory: not drawn');
		}
		if (e.gpu == 0 && e.mipmapped && e.levels == null && remipmap != null && (e.decoded != null || e.image != null))
			remipmap(e);
		if (e.gpu == 0 && e.decoded != null) {
			e.gpu = Runtime.graphics.createTextureFromImage(e.decoded);
			if (e.sampling != null)
				samplings.set(e.gpu, e.sampling);
			// It is on the GPU now, and its picture isn't required again: a load of the file again decodes it again.
			dropPicture(e);
		} else if (e.gpu == 0 && e.image != null) {
			var levels = e.levels == null ? [e.image.pixels] : [e.image.pixels].concat(e.levels);
			e.gpu = Runtime.graphics.createTexture(e.image.width, e.image.height, levels);
			if (e.sampling != null)
				samplings.set(e.gpu, e.sampling);
			// Its pixels are on the GPU now; the copy here isn't required again, unless retained for a restore.
			if (!e.keep) {
				e.image = null;
				e.levels = null;
			}
		} else if (e.gpu == 0 && e.cube != null && e.cube.levels != null) {
			e.gpu = Runtime.graphics.createCubeTexture(e.cube.size, e.cube.levels, helix.platform.TextureFormat.Rgba8);
			cubeHandles.set(e.gpu, true);
			samplings.set(e.gpu, e.sampling);
			if (!e.keep)
				e.cube = {size: e.cube.size, levels: null};
		}
		if (e.gpu != 0) {
			while (gpus.length <= id)
				gpus.push(0);
			gpus[id] = e.gpu;
		}
		return e.gpu;
	}

	/** Replaces a rectangle of a texture's pixels: in memory while it isn't on the GPU yet, else on the GPU in the frame's order
		(`Frame.updateTexture`).

		@param id  The texture's id.
		@param x  The rectangle's left edge, in pixels.
		@param y  Its top edge.
		@param width  Its width.
		@param height  Its height.
		@param rgba  Its pixels, 8-bit RGBA, rows top first. */
	public static function update(id:Int, x:Int, y:Int, width:Int, height:Int, rgba:haxe.io.Bytes):Void {
		var e = entries.get(id);
		if (e == null || e.cube != null)
			return;
		if (e.gpu == 0)
			materialize(e);
		if (e.gpu == 0 && e.image != null) {
			// Its own copy: a file's image may be shared with other loads, and the decoded file retained.
			if (!e.owned) {
				e.image = new ImageData(e.image.path, e.image.width, e.image.height, e.image.pixels.sub(0, e.image.pixels.length));
				e.owned = true;
			}
			for (row in 0...height)
				e.image.pixels.blit(((y + row) * e.image.width + x) * 4, rgba, row * width * 4, width * 4);
			return;
		}
		if (e.gpu != 0) {
			Runtime.frame.updateTexture(e.gpu, x, y, width, height, rgba);
			// A retained copy changes too, so a restore sends what the GPU had.
			if (e.keep && e.image != null) {
				if (!e.owned) {
					e.image = new ImageData(e.image.path, e.image.width, e.image.height, e.image.pixels.sub(0, e.image.pixels.length));
					e.owned = true;
				}
				for (row in 0...height)
					e.image.pixels.blit(((y + row) * e.image.width + x) * 4, rgba, row * width * 4, width * 4);
			}
		}
	}

	/** Returns a texture's GPU handle when it is on the GPU, without sending it there.

		@param id  The texture's id.
		@return  The handle, the frame's white texture for `DEFAULT`, or 0 while it is only in memory. */
	public static function onGpu(id:Int):Int {
		if (id == DEFAULT)
			return 0;
		var e = entries.get(id);
		return e == null ? 0 : e.gpu;
	}

	/** Generates a texture's mipmaps, as GL's `glGenerateMipmap` generates them (`Mipmaps`): in memory while it isn't on the GPU yet;
		else from its pixels read back from the GPU, a texture of them replacing it, the old one freed once the frame is drawn (draws
		requested before read the old). One updated this frame (`update`) is read once the frame is drawn, so the update is in its
		mipmaps.

		@param id  The texture's id. */
	public static function generateMipmaps(id:Int):Void {
		var e = entries.get(id);
		if (e == null || id == DEFAULT || e.cube != null)
			return;
		e.mipmapped = true;
		if (remipmap == null)
			remipmap = e -> {
				// Its mipmaps were generated from its pixels: generated again from them.
				materialize(e);
				e.levels = Mipmaps.build(e.image.width, e.image.height, e.image.pixels);
			};
		if (e.gpu == 0) {
			materialize(e);
			if (e.image != null)
				e.levels = Mipmaps.build(e.image.width, e.image.height, e.image.pixels);
			return;
		}
		function remake():Void {
			var gpu = e.gpu;
			Runtime.graphics.readPixels(gpu, (pixels, width, height) -> {
				if (entries.get(id) != e || e.gpu != gpu)
					return;
				var levels = [pixels].concat(Mipmaps.build(width, height, pixels));
				var made = Runtime.graphics.createTexture(width, height, levels);
				var sampling = samplings.get(gpu);
				if (sampling != null)
					samplings.set(made, sampling);
				e.gpu = made;
				// A retained copy's mipmaps are generated again from its pixels at a restore.
				if (e.keep)
					e.levels = null;
				forget(id);
				Runtime.frame.afterDraw(() -> {
					Runtime.graphics.disposeTexture(gpu);
					samplings.remove(gpu);
				});
			}, _ -> {});
		}
		if (Runtime.frame.isUpdating(e.gpu))
			Runtime.frame.afterDraw(remake);
		else
			remake();
	}

	/** Releases one of a texture's holders, freeing it when it was the last.

		@param id  The texture's id.
		@return  True when the texture is freed, now or already; false while others retain it, and for `DEFAULT` and 0. */
	public static function release(id:Int):Bool {
		if (id == DEFAULT || id == 0)
			return false;
		var e = entries.get(id);
		if (e == null)
			return true;
		if (--e.refs > 0)
			return false;
		dropPicture(e);
		if (e.gpu != 0) {
			// A draw requested earlier in the frame may sample it, as raylib's unload is safe once the draw call returns.
			var gpu = e.gpu;
			function free() {
				Runtime.graphics.disposeTexture(gpu);
				samplings.remove(gpu);
				cubeHandles.remove(gpu);
			}
			if (Runtime.frame != null)
				Runtime.frame.freeAfterDraws(free);
			else
				free();
		}
		entries.remove(id);
		forget(id);
		if (e.path != "" && byPath.get(e.path) == id)
			byPath.remove(e.path);
		return true;
	}

	/** Counts one more holder of a texture: a load of its file again, or a material map using it.

		@param id  The texture's id. */
	public static function retain(id:Int):Void {
		var e = entries.get(id);
		if (e != null)
			e.refs++;
	}
}

@:structInit
private class Entry {
	public final path:String;
	public var image:Null<ImageData>;
	// Its image decoded for the GPU (a file's, Runtime.pictures') while it isn't on the GPU and its pixels weren't requested.
	public var decoded:Null<IDecodedImage> = null;
	// A keyed texture's image file (fromEncoded), decoded again after a restore; null for every other texture.
	public var encoded:Null<Bytes> = null;
	// What produces a keyed texture's pixels from its decoded image (fromEncoded's derive), or null to send the image as it is.
	public var derive:Null<IDecodedImage->ImageData> = null;
	public var width:Int = 0;
	public var height:Int = 0;
	// Its mipmaps while it isn't on the GPU, or null when there aren't any.
	public var levels:Null<Array<haxe.io.Bytes>> = null;
	// Whether image is its own, so changing it doesn't change any other's (a file's image is shared with its other loads).
	public var owned:Bool = false;
	public var gpu:Int;
	public var refs:Int;
	public var held:Int;
	public var sampling:Null<helix.platform.Sampling> = null;
	// A cubemap's size, and its levels while it isn't on the GPU (null once it is); null for a 2D texture.
	public var cube:Null<{size:Int, levels:Null<Array<haxe.io.Bytes>>}> = null;
	// Whether its pixels stay in memory once sent, so a restore sends them again (keepPixels).
	public var keep:Bool = false;
	// Whether mipmaps were generated for it (generateMipmaps), so a restore generates them again.
	public var mipmapped:Bool = false;
	// Whether its GPU handle is one the platform remakes at a restore (a render target's, fromHandle), never sent from here.
	public var external:Bool = false;
	// After a restore: whether its file is being decoded again (its picture awaited), and whether its pixels are lost for good, warned
	// of once when it is drawn.
	public var refetching:Bool = false;
	public var lost:Bool = false;
	public var warned:Bool = false;
}
