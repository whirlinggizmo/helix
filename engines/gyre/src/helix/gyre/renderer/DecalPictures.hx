package helix.gyre.renderer;

import haxe.io.Bytes;
import helix.gyre.Performance;
import helix.platform.Blend;
import helix.platform.IGraphics;
import helix.platform.Sampling;
import helix.services.images.ImageData;
import helix.services.shaders.Shader;

/** The decals' pictures at `DecalQuality.Full`, a layer each of one texture array, so a draw reads any of them: their color pictures and their
	normal maps. The layers are squares, as large as the largest picture, up to 1024 texels, with mipmaps, so a picture is scaled to its layer.

	A picture a decal is first drawn with is assigned a layer and copied into it at the next frame's start, before the frame's passes, from its
	texture for surfaces (`SurfaceTextures`), and its decals are drawn from then on. The array is created again, and its pictures copied
	again, as a picture past its layers or larger than them is added, with twice the layers, 64 at most. Past them, the picture the
	longest not drawn is replaced, and one more than a frame's draws have room for isn't drawn, which is logged once. */
@:noCompletion
@:allow(helix.gyre)
class DecalPictures {
	static inline final MOST_LAYERS = 64;
	static inline final LARGEST = 1024;

	final pass:ModelPass;
	final graphics:IGraphics;
	// The array, 0 until the first picture; its layers' size, and their count.
	var texture = 0;
	var size = 0;
	var layerCount = 0;
	// Each layer's picture, null for a free layer; whether it has been copied; and the frame it was last drawn in.
	final handles:Array<Null<ResourceHandle<ImageData>>> = [];
	final copied:Array<Bool> = [];
	final drawnFrames:Array<Int> = [];
	var frame = 0;
	// Whether a layer awaits its copy.
	var waiting = false;
	var logged = false;
	// The copies' program and its pipeline, 0 until the first; the triangle they draw, 0 until the first and after a lost context.
	var program:Null<Program> = null;
	var pipeline = 0;
	final corners = [0];
	final source = [0];
	final samplings = [new Sampling(Linear, Clamp, Clamp, Linear)];

	function new(pass:ModelPass) {
		this.pass = pass;
		graphics = pass.graphics;
		var renderer = pass.renderer;
		renderer.starts.push(startFrame);
		renderer.restores.push(restored);
		renderer.resources.releaseListeners.push((handle, _) -> {
			var layer = find(handle.toInt());
			if (layer >= 0)
				handles[layer] = null;
		});
		renderer.resources.replaceListeners.push((handle, _) -> {
			var layer = find(handle.toInt());
			if (layer >= 0) {
				copied[layer] = false;
				waiting = true;
			}
		});
	}

	function find(key:Int):Int {
		for (i in 0...handles.length)
			if (handles[i] != null && handles[i].toInt() == key)
				return i;
		return -1;
	}

	// A ready picture's layer, or -1 until it has been copied into one.
	function layerOf(handle:ResourceHandle<ImageData>):Int {
		var layer = find(handle.toInt());
		if (layer < 0) {
			layer = free();
			if (layer < 0) {
				if (!logged) {
					logged = true;
					helix.log.Log.warn('a layer\'s decals have $MOST_LAYERS different pictures at most, normal maps included, and those past them aren\'t drawn',
						"gyre");
				}
				return -1;
			}
			handles[layer] = handle;
			copied[layer] = false;
			waiting = true;
		}
		drawnFrames[layer] = frame;
		return copied[layer] ? layer : -1;
	}

	// A layer without a picture, a new one, or the one drawn the longest ago; -1 when the last frame drew each of them.
	function free():Int {
		var oldest = -1;
		for (i in 0...handles.length) {
			if (handles[i] == null)
				return i;
			if (drawnFrames[i] < frame - 1 && (oldest < 0 || drawnFrames[i] < drawnFrames[oldest]))
				oldest = i;
		}
		return handles.length < MOST_LAYERS ? handles.length : oldest;
	}

	// The frame's start: the pictures assigned a layer since the last one copied into it.
	function startFrame():Void {
		frame++;
		if (!waiting)
			return;
		waiting = false;
		var largest = size, count = handles.length;
		for (handle in handles) {
			var image = handle == null ? null : handle.resource;
			if (image != null)
				while (largest < LARGEST && (largest < image.width || largest < image.height))
					largest = largest == 0 ? 64 : largest * 2;
		}
		if (largest > size || count > layerCount) {
			if (texture != 0)
				graphics.disposeTexture(texture);
			var layers = layerCount == 0 ? 8 : layerCount;
			while (layers < count)
				layers *= 2;
			size = largest;
			layerCount = layers;
			texture = graphics.createTexture2dArray(size, size, layerCount, levels());
			for (i in 0...copied.length)
				copied[i] = false;
		}
		for (i in 0...count)
			if (handles[i] != null && !copied[i])
				copied[i] = copy(handles[i], i);
	}

	// The levels of a layer: its size halved to a texel.
	function levels():Int {
		var count = 1, width = size;
		while (width > 1) {
			width >>= 1;
			count++;
		}
		return count;
	}

	// A picture copied into each level of a layer; false for one that isn't ready any longer.
	function copy(handle:ResourceHandle<ImageData>, layer:Int):Bool {
		var from = pass.surfaceTextures.texture(handle);
		if (from == 0)
			return false;
		var p = useProgram();
		if (corners[0] == 0) {
			// The triangle's corners in clip space: the bottom left, past the right and past the top, covering the level.
			var places = Bytes.alloc(24);
			for (i => v in [-1., -1, 3, -1, -1, 3])
				places.setFloat(i * 4, v);
			corners[0] = graphics.createStaticBuffer(places, 24, false);
		}
		source[0] = from;
		for (level in 0...levels()) {
			graphics.beginTexture2dArrayPass(texture, layer, level, 0, 0, 0, 0);
			graphics.draw(pipeline, corners, null, 0, 0, 3, 0, 1, source, samplings, p.uniforms);
			graphics.endTargetPass();
			Performance.countDraw(3, 1);
		}
		return true;
	}

	function useProgram():Program {
		if (program == null) {
			var p = program = new Program(graphics, Shader.compile("shaders/decal_picture.vert", "shaders/decal_picture.frag"));
			pipeline = graphics.createPipeline({
				shader: p.handle,
				buffers: [
					{
						stride: 8,
						instanced: false,
						attributes: [{slot: p.shader.getAttribute("vertexPosition").slot, format: Float2, offset: 0}]
					}
				],
				primitive: Triangles,
				indexed: false,
				blend: Blend.OPAQUE,
				depthTest: Always,
				depthWrite: false,
				cull: None,
				clockwise: false,
				depthOnly: false,
				flip: ClipScale,
				flipBlockSlot: p.placeOf("clipScale").blockSlot,
				flipOffset: p.placeOf("clipScale").offset
			});
		}
		return program;
	}

	// After a lost context: the platform has created the array again, its texels cleared, and each picture is copied again.
	function restored():Void {
		corners[0] = 0;
		for (i in 0...copied.length)
			copied[i] = false;
		waiting = handles.length > 0;
	}
}
