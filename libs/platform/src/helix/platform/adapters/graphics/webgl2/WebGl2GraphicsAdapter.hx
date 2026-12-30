package helix.platform.adapters.graphics.webgl2;

import haxe.io.Bytes;
import helix.platform.Blend;
import helix.platform.BlendFactor;
import helix.platform.BlendOperation;
import helix.platform.ColorChannels;
import helix.math.Color;
import helix.platform.IGraphics;
import helix.platform.PipelineDesc;
import helix.platform.RenderTargetDepth;
import helix.platform.DepthTest;
import helix.platform.ClipFlip;
import helix.platform.Sampling;
import helix.platform.ShaderSource;
import helix.platform.TextureFormat;
import helix.platform.VertexBuffer;
import helix.platform.VertexFormat;
import helix.platform.adapters.shared.FragCoordUniform;
import helix.platform.adapters.shared.GraphicsHandle;
import helix.platform.adapters.shared.PipelineLayout;
import helix.platform.adapters.shared.dom.DomPage;
import js.html.webgl.WebGL2RenderingContext;

/** Represents a render target: the framebuffer of its texture and its depth buffer (null without), its size and whether it stores half
	floats; when multisampled, the framebuffer drawn into and its color; with `RenderTargetDepth.Texture`, its depth texture's handle in
	place of the buffer. */
private typedef Target = {
	framebuffer:Dynamic,
	cleared:Bool,
	depth:Dynamic,
	depthTexture:Dynamic,
	depthHandle:Int,
	half:Bool,
	drawn:Dynamic,
	color:Dynamic,
	width:Int,
	height:Int,
	// What created it: its depth, and the samples requested, so a restore creates it again.
	depthKind:RenderTargetDepth,
	asked:Int,
	// The samples it has.
	samples:Int,
	// Whether it is stored bottom row first, as GL stores it, so its passes aren't flipped.
	bottom:Bool
}

/** A texture array: the framebuffer its passes attach a level of a layer to, its layers' size, and its counts. */
private typedef TextureArray = {
	framebuffer:Dynamic,
	width:Int,
	height:Int,
	layers:Int,
	levels:Int
}

/** A program's uniform block: its binding point, which is its index in a draw's uniforms, its size, and whether the linked program
	retained it. */
private typedef ProgramBlock = {
	final point:Int;
	final size:Int;
	final bound:Bool;
}

/** A program: the linked program, its uniform blocks' points and sizes by slot, where the fragment rows' uniform is (its block's point
	and its offset there, -1 for a program without one), its textures' sampler locations by slot, and the source it was built from, built
	again at a restore. */
private typedef Program = {
	program:Dynamic,
	blocks:Array<ProgramBlock>,
	rowsPoint:Int,
	rowsOffset:Int,
	textures:Array<Dynamic>,
	unfiltered:Array<Bool>,
	kinds:Array<Int>,
	attributeTypes:Array<String>,
	points:Bool,
	source:ShaderSource,
	// The shaders of a program that the browser may still be building, or null once it is ready (finish).
	building:Null<{vertex:Dynamic, fragment:Dynamic}>
}

/** Provides `IGraphics` on a canvas's WebGL2 context.

	It builds programs from a `ShaderSource`'s GLSL ES 300 and pipelines from a `PipelineDesc`. A lost context (`Event.GraphicsLost`) is
	handled as `IGraphics` specifies: every call is ignored until the browser restores the context, when the adapter recreates programs,
	stream buffers, data textures, render targets, shadow maps and texture arrays under their handles from the descriptions it received, and discards
	textures and static buffers.

	A draw sets only the GL state that differs from the last draw's. A layout with a static buffer is stored as a vertex array object,
	bound again when the same mesh is drawn, and a uniform block that differs from the last draw's is written to a buffer of its own, used
	in turn over three frames, so a write never waits on a draw still reading. */
class WebGl2GraphicsAdapter implements IGraphics {
	var gl:WebGL2RenderingContext;

	var next = 1;
	var buffers:Map<Int, Dynamic> = [];
	// The stream buffers written this frame, so the frame's end can empty the ones appended to.
	var written:Array<Int> = [];
	var textures:Map<Int, Dynamic> = [];
	// One sampler object for each Sampling value used, created when first used.
	var samplers:Array<Dynamic> = [];
	// Whether each TextureFormat is sampled, and drawn into, once queried.
	var formats:Array<Null<Bool>> = [];
	var renderable:Array<Null<Bool>> = [];
	// Programs, by handle: the linked program, its uniform blocks' locations and sizes by slot, its textures' sampler locations by slot.
	// The placeholders for unbound slots, by kind (placeholder): 0 until created.
	var placeholders = [0, 0, 0, 0];

	static inline final TEXTURE_PLACEHOLDER = 0;
	static inline final CUBE_PLACEHOLDER = 1;
	static inline final SHADOW_PLACEHOLDER = 2;
	static inline final ARRAY_PLACEHOLDER = 3;

	// Each VertexFormat's component type, by its number.
	static final TYPES = [
		WebGL2RenderingContext.FLOAT,
		WebGL2RenderingContext.FLOAT,
		WebGL2RenderingContext.FLOAT,
		WebGL2RenderingContext.FLOAT,
		WebGL2RenderingContext.UNSIGNED_BYTE,
		WebGL2RenderingContext.BYTE,
		WebGL2RenderingContext.UNSIGNED_SHORT,
		WebGL2RenderingContext.SHORT,
		WebGL2RenderingContext.UNSIGNED_SHORT,
		WebGL2RenderingContext.SHORT,
		WebGL2RenderingContext.HALF_FLOAT,
		WebGL2RenderingContext.HALF_FLOAT
	];

	var shaders:Map<Int, Program> = [];
	// Pipelines, by handle: their description.
	var pipelines:Map<Int, PipelineDesc> = [];
	// Cube textures' handles.
	var cubes:Map<Int, Int> = [];
	// Data textures, by handle: their size.
	var dataTextures:Map<Int, {width:Int, height:Int}> = [];
	// createTexture's textures, by handle: their size and format.
	var plainTextures:Map<Int, {
		width:Int,
		height:Int,
		format:TextureFormat,
		levels:Int
	}> = [];
	var active = false;
	// In a target pass: drawn flipped, as GL's framebuffers' origin is the bottom left, so a target is stored top row first like any texture.
	var flipped = false;
	var inTarget = false;
	// The screen's size this frame, and whether endFrame has ended it (so it can be read back).
	var frameWidth = 0;
	var frameHeight = 0;
	var frameEnded = false;
	var passHeight = 0;
	// Render targets, by texture handle: their framebuffer, depth buffer and size; multisampled, the framebuffer drawn into (its color and
	// depth of the target's samples), resolved into the texture's at the pass's end.
	var targets:Map<Int, Target> = [];
	// The target a target pass draws into, or null.
	var drawing:Null<Target>;
	// Multisampling samples a pixel of the canvas, as the browser chose them.
	// Shadow maps, by texture handle: a framebuffer a layer, and their size.
	var shadowMaps:Map<Int, {framebuffers:Array<Dynamic>, size:Int}> = [];
	// Texture arrays, by texture handle: the framebuffer their passes attach a level of a layer to, their size and their counts.
	var textureArrays:Map<Int, TextureArray> = [];
	// The sampler shadow maps are read through: comparing, linear, clamped.
	var comparison:Dynamic = null;
	// A block's bytes with its flip uniform and the fragment rows' uniform written, the caller's unchanged; grown as required.
	var flippedBlock = new js.lib.Uint8Array(256);
	// The uniform buffers of each binding point (a vertex block's slot, a fragment block's 4 + its slot): poolDepth of them used in
	// turn, a draw each, so a draw's blocks are never written to a buffer a draw still in flight reads, which the GL driver would wait
	// for (ANGLE on GL passes the write through; the robots page required twice as long over GL as over Vulkan from that alone). Each
	// point's buffers are its largest block's size, recreated when a larger one arrives. The depth contains three frames of the most
	// draws a frame has issued, grown at a frame's start, and the buffers are created as their turn first arrives.
	var blockBuffers:Array<Array<Dynamic>> = [];
	var blockBufferSizes:Array<Int> = [];
	// The words last written for each binding point, and how many bytes of them: a draw whose block has the same words reads the buffer
	// bound there already (the draws of a shadow pass, or of one material, differ only in their records). 0 bytes when it isn't known.
	var blockWords:Array<js.lib.Int32Array> = [];
	var blockWordBytes:Array<Int> = [];
	var poolDepth = 256;
	var drawTurn = 0;
	var frameDraws = 0;
	// The texture the open target or shadow pass draws into, and the target's depth texture, 0 when there isn't one: a draw must not
	// sample either.
	var passTexture = 0;
	var passDepth = 0;
	// Render targets' depth textures (RenderTargetDepth.Texture), by handle: their target's handle.
	var depthTargets:Map<Int, Int> = [];
	// The framebuffer a texture is read back through, created the first time.
	var reading:Dynamic = null;
	// Attribute slots enabled by the last draw: each draw enables its own and disables the rest.
	var enabled:Array<Bool> = [];
	// The GL state after the last draw, so a draw requesting the same skips the call: the program in use, the unit active, each unit's
	// texture (by handle, 0 for not known) and sampler, each binding point's uniform buffer, the index buffer bound, the pipeline whose
	// fixed state (depth, cull, winding, color mask, blend) is set and whether it was set flipped, and the vertex layout fed (the
	// pipeline, its buffers, their offsets and the first instance). Forgotten where something else changes the state: a pass opened, a
	// texture created or updated on the unit active, a program, texture or buffer disposed, the context restored.
	var boundProgram:Dynamic = null;
	var activeUnit = 0;
	var unitTextures:Array<Int> = [];
	var unitSamplers:Array<Dynamic> = [];
	var boundIndex:Dynamic = null;
	var statePipeline:Null<PipelineDesc> = null;
	var stateFlipped = false;
	// Each part of the fixed state as GL has it, so another pipeline's sets only what differs: whether each capability (DEPTH_TEST and on)
	// is enabled, the depth function, the depth and color masks, the face culled, the winding, the blend last enabled and the depth bias;
	// -1 (NaN for the bias) where it isn't known.
	var capabilities = [-1, -1, -1, -1, -1];
	var depthFunction = -1;
	var depthMask = -1;
	var colorMask = -1;
	var culledFace = -1;
	var winding = -1;
	var blending = -1;
	var slopeBias = Math.NaN;
	var constantBias = Math.NaN;
	// The buffer bound to ARRAY_BUFFER, null when it isn't known.
	var boundArray:Dynamic = null;
	// Whether the context was lost as the pass opened. A draw after a loss within a pass doesn't draw anything, and what it caches is
	// released at the restore.
	var lost = false;

	static inline final DEPTH_TEST = 0;
	static inline final POLYGON_OFFSET = 1;
	static inline final CULL_FACE = 2;
	static inline final BLEND = 3;
	static inline final SCISSOR_TEST = 4;

	// GL's capability of each number above.
	static final CAPABILITIES = [
		WebGL2RenderingContext.DEPTH_TEST,
		WebGL2RenderingContext.POLYGON_OFFSET_FILL,
		WebGL2RenderingContext.CULL_FACE,
		WebGL2RenderingContext.BLEND,
		WebGL2RenderingContext.SCISSOR_TEST
	];

	var layoutPipeline:Null<PipelineDesc> = null;
	var layoutBuffers:Array<Int> = [];
	var layoutOffsets:Null<Array<Int>> = null;
	var layoutFirstInstance = 0;
	// The pipeline whose attribute constants (the values for slots not fed by any buffer) are set: context state, not a vertex
	// array's.
	var constantsPipeline:Null<PipelineDesc> = null;
	// A vertex array for each layout with a static buffer, keyed by the pipeline, the buffers and the static buffers' starts, so a mesh
	// drawn again binds one object in place of every attribute's pointer. A stream buffer's start changes with each draw (an instance's
	// records), so it isn't in the key: that buffer's pointers alone are set again when its start differs. The default vertex array feeds
	// layouts over stream buffers alone. The element buffer binding is each vertex array's own: boundIndex is the current one's, defaultIndex
	// the default's.
	var vaos:Map<Int, Map<Int, Array<Vao>>> = [];
	var vaoCount = 0;
	var currentVao:Dynamic = null;
	var defaultIndex:Dynamic = null;

	// Vertex arrays retained before they are all released, so a run of layouts never seen again doesn't retain them forever.
	static inline final MOST_VAOS = 1024;

	/** Creates the adapter on a canvas's WebGL2 context.

		The context has a depth buffer without a stencil, and alpha only when transparent, its colors not premultiplied. When
		antialiased, the browser chooses the number of samples, nearly always 4.
		@param options  The canvas's id, its samples, whether its drawing buffer is preserved and whether it is transparent.
		@throws String  The page doesn't have a canvas with that id.
		@throws GraphicsUnavailableException  The browser doesn't have WebGL2. */
	public function new(options:WebGl2GraphicsAdapterOptions) {
		gl = cast DomPage.canvas(options.canvasId).getContext("webgl2", {
			alpha: options.transparent,
			premultipliedAlpha: false,
			antialias: options.msaaSampleCount > 1,
			depth: true,
			stencil: false,
			preserveDrawingBuffer: options.preserveDrawingBuffer
		});
		if (gl == null)
			throw new helix.platform.GraphicsUnavailableException("WebGL2 is required");
		this.msaaSampleCount = Std.int(Math.max(1, gl.getParameter(WebGL2RenderingContext.SAMPLES)));
		// Cancelled, so the browser restores the context (the events adapter cancels it too, and notifies the application).
		canvas = DomPage.canvas(options.canvasId);
		cancelLoss = e -> e.preventDefault();
		restored = _ -> restore();
		canvas.addEventListener("webglcontextlost", cancelLoss);
		canvas.addEventListener("webglcontextrestored", restored);
	}

	// The canvas, and its context's listeners, removed by dispose.
	var canvas:js.html.CanvasElement;
	var cancelLoss:js.html.Event->Void;
	var restored:js.html.Event->Void;

	// Whether the context is lost: its calls don't perform or return anything, so the adapter doesn't check or cache anything while it
	// is.
	inline function gone():Bool
		return gl.isContextLost();

	// The GL state isn't known: the next draw sets all of it.
	function forgetState():Void {
		boundProgram = null;
		unitTextures = [];
		unitSamplers = [];
		boundIndex = null;
		statePipeline = null;
		capabilities = [-1, -1, -1, -1, -1];
		depthFunction = depthMask = colorMask = culledFace = winding = blending = -1;
		slopeBias = constantBias = Math.NaN;
		boundArray = null;
		layoutPipeline = null;
		constantsPipeline = null;
		currentVao = null;
		defaultIndex = null;
	}

	// Enables or disables a capability, by its number, unless it is so already.
	function enable(capability:Int, on:Bool):Void {
		var value = on ? 1 : 0;
		if (capabilities[capability] == value)
			return;
		capabilities[capability] = value;
		if (on)
			gl.enable(CAPABILITIES[capability]);
		else
			gl.disable(CAPABILITIES[capability]);
	}

	// Sets whether depth is written, unless it is so already.
	function maskDepth(write:Bool):Void {
		var value = write ? 1 : 0;
		if (depthMask == value)
			return;
		depthMask = value;
		gl.depthMask(write);
	}

	// Sets the color channels written, unless they are so already.
	function maskColor(write:ColorChannels):Void {
		if (colorMask == (write : Int))
			return;
		colorMask = write;
		gl.colorMask(write.hasChannels(Red), write.hasChannels(Green), write.hasChannels(Blue), write.hasChannels(Alpha));
	}

	// Binds a buffer to ARRAY_BUFFER, unless it is bound already.
	function bindArray(buffer:Dynamic):Void {
		if (boundArray == buffer)
			return;
		boundArray = buffer;
		gl.bindBuffer(WebGL2RenderingContext.ARRAY_BUFFER, buffer);
	}

	// Releases every vertex array (deleted, or lost with the context).
	function dropVaos(delete:Bool):Void {
		if (delete)
			for (layouts in vaos)
				for (made in layouts)
					for (v in made)
						gl.deleteVertexArray(v.vao);
		vaos = [];
		vaoCount = 0;
		currentVao = null;
	}

	// Binds the default vertex array, whose element buffer is then the one bound.
	function defaultVao():Void {
		if (currentVao != null) {
			gl.bindVertexArray(null);
			currentVao = null;
		}
		boundIndex = defaultIndex;
	}

	// Binds a texture to create or change it, on the unit active, whose binding is then not known.
	inline function bindToChange(target:Int, tex:Dynamic):Void {
		gl.bindTexture(target, tex);
		unitTextures[activeUnit] = 0;
	}

	// The context restored: the old one's objects don't exist any longer. What was described is created again under its handle
	// (programs, stream buffers, data textures, render targets, shadow maps, texture arrays); textures and static buffers, whose contents were uploaded
	// once, are discarded.
	function restore():Void {
		msaaSampleCount = Std.int(Math.max(1, gl.getParameter(WebGL2RenderingContext.SAMPLES)));
		formats = [];
		renderable = [];
		samplers = [];
		comparison = null;
		reading = null;
		blockBuffers = [];
		blockBufferSizes = [];
		blockWordBytes = [];
		frameDraws = 0;
		enabled = [];
		dropVaos(false);
		forgetState();
		activeUnit = 0;
		placeholders = [0, 0, 0, 0];
		active = inTarget = flipped = frameEnded = false;
		drawing = null;
		passTexture = passDepth = 0;
		written = [];
		frameFences.resize(0);
		frameTimes.resize(0);
		limited = false;
		for (id in [for (id in textures.keys()) if (plainTextures.exists(id) || cubes.exists(id)) id]) {
			textures.remove(id);
			plainTextures.remove(id);
			cubes.remove(id);
		}
		for (id in [for (id => b in buffers) if (b.isStatic) id])
			buffers.remove(id);
		for (id => s in shaders)
			shaders[id] = start(s.source);
		for (b in buffers) {
			b.buffer = streamBuffer(b.capacity);
			b.used = 0;
			b.appended = b.updated = false;
		}
		for (id => d in dataTextures)
			textures[id] = dataTexture(d.width, d.height);
		for (id => t in targets) {
			var made = target(t.width, t.height, t.half, t.depthKind, t.asked);
			made.target.bottom = t.bottom;
			textures[id] = made.texture;
			targets[id] = made.target;
			made.target.depthHandle = t.depthHandle;
			if (t.depthHandle != 0)
				textures[t.depthHandle] = made.target.depthTexture;
		}
		for (id => m in shadowMaps) {
			var made = shadowMap(m.size, m.framebuffers.length);
			textures[id] = made.texture;
			shadowMaps[id] = made.map;
		}
		for (id => a in textureArrays) {
			textures[id] = textureArray(a.width, a.height, a.layers, a.levels);
			a.framebuffer = gl.createFramebuffer();
		}
	}

	@:isVar public var msaaSampleCount(get, null):Int = 1;

	function get_msaaSampleCount():Int
		return msaaSampleCount;

	// The canvas's own count when antialiased; otherwise the 4 browsers use, where the GPU has 4.
	public var maxMsaaSampleCount(get, never):Int;

	function get_maxMsaaSampleCount():Int
		return msaaSampleCount > 1 ? msaaSampleCount : gl.getParameter(WebGL2RenderingContext.MAX_SAMPLES) >= 4 ? 4 : 1;

	public var device(get, never):GraphicsDevice;

	function get_device():GraphicsDevice {
		var vendor:String = gl.getParameter(WebGL2RenderingContext.VENDOR),
			renderer:String = gl.getParameter(WebGL2RenderingContext.RENDERER);
		// Chrome and Safari mask the names ("WebKit", "WebKit WebGL") and report them through the extension; Firefox reports its own and
		// warns when the extension is requested.
		if (StringTools.startsWith(renderer, "WebKit")) {
			var names = gl.getExtension("WEBGL_debug_renderer_info");
			if (names != null) {
				vendor = gl.getParameter(names.UNMASKED_VENDOR_WEBGL);
				renderer = gl.getParameter(names.UNMASKED_RENDERER_WEBGL);
			}
		}
		return {
			api: "WebGL 2",
			vendor: vendor,
			renderer: renderer,
			version: gl.getParameter(WebGL2RenderingContext.VERSION),
			shadingLanguage: gl.getParameter(WebGL2RenderingContext.SHADING_LANGUAGE_VERSION)
		};
	}

	public function createTexture(width:Int, height:Int, levels:Array<Bytes>, format:TextureFormat = Rgba8):Int {
		if (width <= 0 || height <= 0 || levels.length == 0 || !canSample(format))
			throw "Invalid texture";
		var tex = gl.createTexture();
		bindToChange(WebGL2RenderingContext.TEXTURE_2D, tex);
		gl.pixelStorei(WebGL2RenderingContext.UNPACK_ALIGNMENT, 1);
		var lw = width, lh = height;
		for (i in 0...levels.length) {
			if (levels[i].length != format.levelBytes(lw, lh)) {
				gl.deleteTexture(tex);
				throw "Invalid texture";
			}
			upload(WebGL2RenderingContext.TEXTURE_2D, i, format, lw, lh, levels[i], 0);
			lw = lw > 1 ? Std.int(lw / 2) : 1;
			lh = lh > 1 ? Std.int(lh / 2) : 1;
		}
		gl.texParameteri(WebGL2RenderingContext.TEXTURE_2D, WebGL2RenderingContext.TEXTURE_MAX_LEVEL, levels.length - 1);
		var id = GraphicsHandle.make(GraphicsHandle.TEXTURE, next++);
		textures[id] = tex;
		plainTextures[id] = {
			width: width,
			height: height,
			format: format,
			levels: levels.length
		};
		return id;
	}

	public function createTextureFromImage(image:IDecodedImage, mipmapped:Bool = false):Int {
		var bitmap = image.bitmapHandle == 0 ? null : helix.platform.adapters.shared.dom.DomImages.get(image.bitmapHandle);
		if (bitmap == null)
			return withMipmaps(createTexture(image.width, image.height, [image.pixels()]), mipmapped);
		var tex = gl.createTexture();
		bindToChange(WebGL2RenderingContext.TEXTURE_2D, tex);
		// The file's texels as they are: the bitmap was decoded without premultiplying or color conversion, and the upload doesn't
		// perform either.
		gl.pixelStorei(WebGL2RenderingContext.UNPACK_FLIP_Y_WEBGL, 0);
		gl.pixelStorei(WebGL2RenderingContext.UNPACK_PREMULTIPLY_ALPHA_WEBGL, 0);
		gl.pixelStorei(WebGL2RenderingContext.UNPACK_COLORSPACE_CONVERSION_WEBGL, WebGL2RenderingContext.NONE);
		gl.texImage2D(WebGL2RenderingContext.TEXTURE_2D, 0, WebGL2RenderingContext.RGBA, WebGL2RenderingContext.RGBA, WebGL2RenderingContext.UNSIGNED_BYTE,
			bitmap);
		gl.texParameteri(WebGL2RenderingContext.TEXTURE_2D, WebGL2RenderingContext.TEXTURE_MAX_LEVEL, 0);
		var id = GraphicsHandle.make(GraphicsHandle.TEXTURE, next++);
		textures[id] = tex;
		plainTextures[id] = {
			width: image.width,
			height: image.height,
			format: Rgba8,
			levels: 1
		};
		return withMipmaps(id, mipmapped);
	}

	// The texture just created, still bound, with its mipmaps computed when it is mipmapped.
	function withMipmaps(id:Int, mipmapped:Bool):Int {
		if (!mipmapped)
			return id;
		var p = plainTextures[id],
			side = p.width > p.height ? p.width : p.height;
		while (side > 1) {
			side >>= 1;
			p.levels++;
		}
		gl.texParameteri(WebGL2RenderingContext.TEXTURE_2D, WebGL2RenderingContext.TEXTURE_MAX_LEVEL, p.levels - 1);
		gl.generateMipmap(WebGL2RenderingContext.TEXTURE_2D);
		return id;
	}

	public function createDataTexture(width:Int, height:Int):Int {
		var largest:Int = gone() ? 1 << 30 : gl.getParameter(WebGL2RenderingContext.MAX_TEXTURE_SIZE);
		if (width <= 0 || height <= 0 || width > largest || height > largest)
			throw "Invalid data texture";
		var id = GraphicsHandle.make(GraphicsHandle.TEXTURE, next++);
		textures[id] = dataTexture(width, height);
		dataTextures[id] = {width: width, height: height};
		return id;
	}

	function dataTexture(width:Int, height:Int):Dynamic {
		var tex = gl.createTexture();
		bindToChange(WebGL2RenderingContext.TEXTURE_2D, tex);
		// One immutable level: complete under any sampler, as texelFetch reads it.
		gl.texStorage2D(WebGL2RenderingContext.TEXTURE_2D, 1, WebGL2RenderingContext.RGBA32F, width, height);
		return tex;
	}

	public function updateTexture(handle:Int, x:Int, y:Int, width:Int, height:Int, data:Bytes):Void {
		GraphicsHandle.expect(handle, GraphicsHandle.TEXTURE, "Invalid texture update");
		var d = dataTextures[handle];
		if (d != null) {
			if (x != 0 || y != 0 || width != d.width || height != d.height || data.length < d.width * d.height * 16)
				throw "Invalid data texture update";
			bindToChange(WebGL2RenderingContext.TEXTURE_2D, textures[handle]);
			gl.pixelStorei(WebGL2RenderingContext.UNPACK_ALIGNMENT, 4);
			gl.texSubImage2D(WebGL2RenderingContext.TEXTURE_2D, 0, 0, 0, d.width, d.height, WebGL2RenderingContext.RGBA, WebGL2RenderingContext.FLOAT,
				new js.lib.Float32Array(data.getData(), 0, d.width * d.height * 4));
			return;
		}
		var p = plainTextures[handle];
		if (p == null
			|| active
			|| p.format != Rgba8
			&& p.format != Rgba16f
			|| x < 0
			|| y < 0
			|| width <= 0
			|| height <= 0
			|| x + width > p.width
			|| y + height > p.height
			|| data.length < p.format.levelBytes(width, height))
			throw "Invalid texture update";
		bindToChange(WebGL2RenderingContext.TEXTURE_2D, textures[handle]);
		gl.pixelStorei(WebGL2RenderingContext.UNPACK_ALIGNMENT, 1);
		// The texture's first row is its top, as uploaded: GL's y counts from it.
		if (p.format == Rgba8)
			gl.texSubImage2D(WebGL2RenderingContext.TEXTURE_2D, 0, x, y, width, height, WebGL2RenderingContext.RGBA, WebGL2RenderingContext.UNSIGNED_BYTE,
				new js.lib.Uint8Array(data.getData(), 0, width * height * 4));
		else
			gl.texSubImage2D(WebGL2RenderingContext.TEXTURE_2D, 0, x, y, width, height, WebGL2RenderingContext.RGBA, WebGL2RenderingContext.HALF_FLOAT,
				new js.lib.Uint16Array(data.getData(), 0, width * height * 4));
	}

	public function createCubeTexture(size:Int, levels:Array<Bytes>, format:TextureFormat):Int {
		if (size <= 0 || levels.length == 0 || !canSample(format))
			throw "Invalid cube texture";
		var tex = gl.createTexture();
		bindToChange(WebGL2RenderingContext.TEXTURE_CUBE_MAP, tex);
		gl.pixelStorei(WebGL2RenderingContext.UNPACK_ALIGNMENT, 1);
		var s = size, held = 0;
		for (i in 0...levels.length) {
			var face = format.levelBytes(s, s);
			held += face * 6;
			if (levels[i].length != face * 6) {
				gl.deleteTexture(tex);
				throw "Invalid cube texture";
			}
			for (f in 0...6)
				upload(WebGL2RenderingContext.TEXTURE_CUBE_MAP_POSITIVE_X + f, i, format, s, s, levels[i], f * face);
			s = s > 1 ? Std.int(s / 2) : 1;
		}
		gl.texParameteri(WebGL2RenderingContext.TEXTURE_CUBE_MAP, WebGL2RenderingContext.TEXTURE_MAX_LEVEL, levels.length - 1);
		var id = GraphicsHandle.make(GraphicsHandle.TEXTURE, next++);
		textures[id] = tex;
		cubes[id] = held;
		return id;
	}

	// Uploads level `level` of the bound texture at target (a 2D texture or a cube's face), width x height of format, from bytes at offset.
	function upload(target:Int, level:Int, format:TextureFormat, width:Int, height:Int, bytes:Bytes, offset:Int):Void {
		var length = format.levelBytes(width, height);
		switch format {
			case Rgba8:
				gl.texImage2D(target, level, WebGL2RenderingContext.RGBA, width, height, 0, WebGL2RenderingContext.RGBA, WebGL2RenderingContext.UNSIGNED_BYTE,
					new js.lib.Uint8Array(bytes.getData(), offset, length));
			case Rgba16f:
				gl.texImage2D(target, level, WebGL2RenderingContext.RGBA16F, width, height, 0, WebGL2RenderingContext.RGBA, WebGL2RenderingContext.HALF_FLOAT,
					new js.lib.Uint16Array(bytes.getData(), offset, Std.int(length / 2)));
			case _:
				gl.compressedTexImage2D(target, level, glFormat(format), width, height, 0, new js.lib.Uint8Array(bytes.getData(), offset, length));
		}
	}

	// The GL internal format of a compressed one, from its extension.
	static function glFormat(format:TextureFormat):Int
		return switch format {
			case Bc7: 0x8E8C; // COMPRESSED_RGBA_BPTC_UNORM_EXT
			case Astc4x4: 0x93B0; // COMPRESSED_RGBA_ASTC_4x4_KHR
			case Etc2Rgba8: 0x9278; // COMPRESSED_RGBA8_ETC2_EAC
			case Rgba8: WebGL2RenderingContext.RGBA8;
			case Rgba16f: WebGL2RenderingContext.RGBA16F;
		}

	public function canSample(format:TextureFormat):Bool {
		var known = formats[format];
		if (known == null) {
			// Requesting an extension also enables it. A lost context doesn't return anything: yes for now, and queried again once it is
			// restored.
			known = gone() ? true : switch format {
				// WebGL2 filters half floats without an extension.
				case Rgba8 | Rgba16f: true;
				case Bc7: gl.getExtension("EXT_texture_compression_bptc") != null;
				case Astc4x4: gl.getExtension("WEBGL_compressed_texture_astc") != null;
				case Etc2Rgba8: gl.getExtension("WEBGL_compressed_texture_etc") != null;
			}
			if (!gone())
				formats[format] = known;
		}
		return known;
	}

	// The sampler object for sampling: linear or nearest; the mipmaps not read (their levels clamped to the top), the nearest, or the two
	// nearest blended; each axis's wrap; and the anisotropy, where the browser has EXT_texture_filter_anisotropic, only with every filter
	// linear, as the native adapters apply it.
	function sampler(sampling:Sampling):Dynamic {
		var index:Int = sampling;
		if (samplers[index] == null) {
			var wraps = [
				WebGL2RenderingContext.CLAMP_TO_EDGE,
				WebGL2RenderingContext.REPEAT,
				WebGL2RenderingContext.MIRRORED_REPEAT
			];
			var linear = sampling.filter == helix.platform.Filter.Linear,
				made = gl.createSampler();
			var minify = switch sampling.mipmapFilter {
				case Linear: linear ? WebGL2RenderingContext.LINEAR_MIPMAP_LINEAR : WebGL2RenderingContext.NEAREST_MIPMAP_LINEAR;
				case Nearest: linear ? WebGL2RenderingContext.LINEAR_MIPMAP_NEAREST : WebGL2RenderingContext.NEAREST_MIPMAP_NEAREST;
				case None: linear ? WebGL2RenderingContext.LINEAR : WebGL2RenderingContext.NEAREST;
			}
			gl.samplerParameteri(made, WebGL2RenderingContext.TEXTURE_MIN_FILTER, minify);
			gl.samplerParameteri(made, WebGL2RenderingContext.TEXTURE_MAG_FILTER, linear ? WebGL2RenderingContext.LINEAR : WebGL2RenderingContext.NEAREST);
			gl.samplerParameteri(made, WebGL2RenderingContext.TEXTURE_WRAP_S, wraps[(sampling.wrapU : Int) % 3]);
			gl.samplerParameteri(made, WebGL2RenderingContext.TEXTURE_WRAP_T, wraps[(sampling.wrapV : Int) % 3]);
			if (linear && sampling.mipmapFilter == Linear && sampling.anisotropy > 1) {
				var extension = gl.getExtension("EXT_texture_filter_anisotropic");
				if (extension != null) {
					var most:Float = gl.getParameter(0x84FF); // MAX_TEXTURE_MAX_ANISOTROPY_EXT
					gl.samplerParameterf(made, 0x84FE, Math.min(sampling.anisotropy, most)); // TEXTURE_MAX_ANISOTROPY_EXT
				}
			}
			samplers[index] = made;
		}
		return samplers[index];
	}

	public function createBuffer(capacityBytes:Int):Int {
		if (capacityBytes <= 0 || capacityBytes % 4 != 0)
			throw "Invalid buffer capacity";
		var id = GraphicsHandle.make(GraphicsHandle.BUFFER, next++);
		buffers[id] = {
			buffer: streamBuffer(capacityBytes),
			capacity: capacityBytes,
			used: 0,
			index: false,
			isStatic: false,
			appended: false,
			updated: false
		};
		return id;
	}

	function streamBuffer(capacityBytes:Int):Dynamic {
		var buffer = gl.createBuffer();
		bindArray(buffer);
		gl.bufferData(WebGL2RenderingContext.ARRAY_BUFFER, capacityBytes, WebGL2RenderingContext.DYNAMIC_DRAW);
		return buffer;
	}

	public function createStaticBuffer(data:Bytes, bytes:Int, index:Bool):Int {
		if (bytes <= 0 || bytes % 4 != 0 || bytes > data.length)
			throw "Invalid static buffer";
		var target = index ? WebGL2RenderingContext.ELEMENT_ARRAY_BUFFER : WebGL2RenderingContext.ARRAY_BUFFER;
		var buffer = gl.createBuffer();
		// An element buffer binds into the vertex array current: the default's, not a cached layout's.
		if (index) {
			defaultVao();
			gl.bindBuffer(target, buffer);
		} else
			bindArray(buffer);
		gl.bufferData(target, new js.lib.Uint8Array(data.getData(), 0, bytes), WebGL2RenderingContext.STATIC_DRAW);
		if (index)
			boundIndex = defaultIndex = buffer;
		var id = GraphicsHandle.make(GraphicsHandle.BUFFER, next++);
		buffers[id] = {
			buffer: buffer,
			capacity: bytes,
			used: bytes,
			index: index,
			isStatic: true
		};
		return id;
	}

	public function updateBuffer(handle:Int, data:Bytes, usedBytes:Int):Void {
		GraphicsHandle.expect(handle, GraphicsHandle.BUFFER, "Invalid upload");
		var b = buffers[handle];
		if (!active || b == null || b.isStatic || b.appended || usedBytes < 0 || usedBytes % 4 != 0 || usedBytes > b.capacity || usedBytes > data.length)
			throw "Invalid upload";
		bindArray(b.buffer);
		gl.bufferSubData(WebGL2RenderingContext.ARRAY_BUFFER, 0, new js.lib.Uint8Array(data.getData(), 0, usedBytes));
		b.used = usedBytes;
		if (!b.updated) {
			b.updated = true;
			written.push(handle);
		}
	}

	public function appendBuffer(handle:Int, data:Bytes, usedBytes:Int):Int {
		GraphicsHandle.expect(handle, GraphicsHandle.BUFFER, "Invalid append");
		var b = buffers[handle];
		if (!active
			|| b == null
			|| b.isStatic
			|| usedBytes <= 0
			|| usedBytes % 4 != 0
			|| usedBytes > data.length
			|| b.updated
			|| (b.appended ? b.used : 0) + usedBytes > b.capacity)
			throw "Invalid append";
		var at:Int = b.appended ? b.used : 0;
		bindArray(b.buffer);
		gl.bufferSubData(WebGL2RenderingContext.ARRAY_BUFFER, at, new js.lib.Uint8Array(data.getData(), 0, usedBytes));
		if (!b.appended) {
			b.appended = true;
			written.push(handle);
		}
		b.used = at + usedBytes;
		return at;
	}

	function compile(type:Int, source:String):Dynamic {
		var s = gl.createShader(type);
		gl.shaderSource(s, source);
		gl.compileShader(s);
		return s;
	}

	public function createShader(source:ShaderSource):Int {
		var id = GraphicsHandle.make(GraphicsHandle.SHADER, next++);
		shaders[id] = start(source);
		return id;
	}

	public function isShaderReady(handle:Int):Bool {
		GraphicsHandle.expect(handle, GraphicsHandle.SHADER, "Invalid shader");
		var made = shaders[handle];
		if (made == null)
			throw "Invalid shader";
		if (made.building == null || gone())
			return true;
		// Without the extension, a browser reports it only after waiting for the program.
		if (parallelCompile == null)
			parallelCompile = gl.getExtension("KHR_parallel_shader_compile") != null;
		if (parallelCompile && !gl.getProgramParameter(made.program, COMPLETION_STATUS))
			return false;
		finish(made);
		return true;
	}

	// Whether the browser reports when a program is built, read at the first isShaderReady, and the extension's constant.
	var parallelCompile:Null<Bool> = null;

	static inline final COMPLETION_STATUS = 0x91B1;

	// A program's build started from its source: its shaders compiled and linked, which a browser does beside the page until something of the
	// program is read (finish).
	function start(source:ShaderSource):Program {
		var v = compile(WebGL2RenderingContext.VERTEX_SHADER, source.glsl300es.vertex),
			f = compile(WebGL2RenderingContext.FRAGMENT_SHADER, source.glsl300es.fragment);
		var p = gl.createProgram();
		gl.attachShader(p, v);
		gl.attachShader(p, f);
		// A matrix is bound at its first column's slot, its other columns following it; they don't have a name of their own.
		for (i in 0...source.attributes.length)
			if (source.attributes[i] != "")
				gl.bindAttribLocation(p, i, source.attributes[i]);
		gl.linkProgram(p);
		return {
			program: p,
			blocks: [],
			rowsPoint: FragCoordUniform.index(source),
			rowsOffset: FragCoordUniform.offset(source),
			textures: [],
			unfiltered: [],
			kinds: [],
			attributeTypes: source.attributeTypes,
			points: source.points == true,
			source: source,
			building: {
				vertex: v,
				fragment: f
			}
		};
	}

	// A program deleted, with its shaders while it is building.
	function drop(made:Program):Void {
		if (made.building != null) {
			gl.deleteShader(made.building.vertex);
			gl.deleteShader(made.building.fragment);
		}
		gl.deleteProgram(made.program);
	}

	// A program's build waited for, then its blocks bound to their points and its samplers to their units. For a program that doesn't build
	// the compiler's log is thrown, each time.
	function finish(made:Program):Void {
		var building = made.building, source = made.source, p = made.program;
		if (!gone() && !gl.getProgramParameter(p, WebGL2RenderingContext.LINK_STATUS)) {
			var log:String = gl.getProgramInfoLog(p);
			for (s in [building.vertex, building.fragment])
				if (!gl.getShaderParameter(s, WebGL2RenderingContext.COMPILE_STATUS)) {
					log = gl.getShaderInfoLog(s);
					break;
				}
			throw log;
		}
		made.building = null;
		gl.deleteShader(building.vertex);
		gl.deleteShader(building.fragment);
		// Each block at a binding point of its own: a vertex block's slot, a fragment block's 4 + its slot (a block both read, the vertex
		// stage's), its bytes the draw's at that index.
		for (b in source.uniformBlocks) {
			var point = b.stage == "fragment" ? 4 + b.slot : b.slot;
			var index = gl.getUniformBlockIndex(p, b.glslName);
			if (index != WebGL2RenderingContext.INVALID_INDEX)
				gl.uniformBlockBinding(p, index, point);
			made.blocks.push({point: point, size: b.size, bound: index != WebGL2RenderingContext.INVALID_INDEX});
		}
		// Bound to set its sampler units, which the next draw must be aware of.
		gl.useProgram(p);
		boundProgram = p;
		for (t in source.textures) {
			made.textures[t.slot] = gl.getUniformLocation(p, t.glslName);
			made.unfiltered[t.slot] = t.data;
			made.kinds[t.slot] = t.shadow ? SHADOW_PLACEHOLDER : t.cube ? CUBE_PLACEHOLDER : t.array ? ARRAY_PLACEHOLDER : TEXTURE_PLACEHOLDER;
			// Texture slot i samples unit i.
			gl.uniform1i(made.textures[t.slot], t.slot);
		}
	}

	public function disposeShader(handle:Int):Void {
		GraphicsHandle.expect(handle, GraphicsHandle.SHADER, "Invalid shader");
		var s = shaders[handle];
		if (s == null)
			throw "Invalid shader";
		for (id => desc in pipelines)
			if (desc.shader == handle)
				pipelines.remove(id);
		drop(s);
		shaders.remove(handle);
		if (boundProgram == s.program)
			boundProgram = null;
	}

	public function createPipeline(desc:PipelineDesc):Int {
		GraphicsHandle.expect(desc.shader, GraphicsHandle.SHADER, "Invalid pipeline shader");
		if (!shaders.exists(desc.shader))
			throw "Invalid pipeline shader";
		if (desc.primitive == Points && !shaders[desc.shader].points)
			throw "Invalid pipeline: Points over a program compiled without ShaderCompileOptions.points";
		// The rules every adapter applies, though WebGL2 may allow more, so a pipeline created here is created natively too.
		PipelineLayout.check(desc, shaders[desc.shader].attributeTypes);
		if (!validBlend(desc.blend) || desc.colorWrite != null && ((desc.colorWrite : Int) < 0 || (desc.colorWrite : Int) > 15))
			throw "Invalid pipeline blend or color write";
		var flipSlot = desc.flipBlockSlot == null ? 0 : desc.flipBlockSlot,
			flipOffset = desc.flipOffset == null ? 0 : desc.flipOffset;
		if (desc.flip != None && (flipSlot < 0 || flipSlot > 3 || flipOffset < 0 || flipOffset % 4 != 0))
			throw "Invalid pipeline flip place";
		if (shaders[desc.shader].building != null)
			finish(shaders[desc.shader]);
		var id = GraphicsHandle.make(GraphicsHandle.PIPELINE, next++);
		pipelines[id] = desc;
		return id;
	}

	public function disposePipeline(handle:Int):Void {
		GraphicsHandle.expect(handle, GraphicsHandle.PIPELINE, "Invalid pipeline");
		if (!pipelines.exists(handle))
			throw "Invalid pipeline";
		pipelines.remove(handle);
		dropVaosOver(0, handle);
	}

	public function canRender(format:TextureFormat):Bool {
		var known = renderable[format];
		if (known == null) {
			// Requesting the extension also enables it: half floats then draw, blend and (WebGL2's own) filter.
			known = switch format {
				case Rgba8: true;
				case Rgba16f: gone() || gl.getExtension("EXT_color_buffer_float") != null;
				case _: false;
			}
			if (!gone())
				renderable[format] = known;
		}
		return known;
	}

	public var textureBytes(get, never):Float;

	// Counted from what each texture alive was created as.
	function get_textureBytes():Float {
		var total = 0.;
		for (p in plainTextures) {
			var w = p.width, h = p.height;
			for (_ in 0...p.levels) {
				total += p.format.levelBytes(w, h);
				w = w > 1 ? w >> 1 : 1;
				h = h > 1 ? h >> 1 : 1;
			}
		}
		for (bytes in cubes)
			total += bytes;
		for (d in dataTextures)
			total += d.width * d.height * 16.;
		// The texture sampled, the samples drawn into when multisampled, and the depth, 4 bytes a sample.
		for (t in targets) {
			var area:Float = t.width * t.height, texel = t.half ? 8 : 4;
			total += area * texel + (t.samples > 1 ? area * texel * t.samples : 0) + (t.depthKind != None ? area * 4 * t.samples : 0);
		}
		for (m in shadowMaps)
			total += m.size * m.size * 4. * m.framebuffers.length;
		for (a in textureArrays)
			for (level in 0...a.levels)
				total += Math.max(1, a.width >> level) * Math.max(1, a.height >> level) * 4. * a.layers;
		return total;
	}

	public var bufferBytes(get, never):Float;

	function get_bufferBytes():Float {
		var total = 0.;
		for (b in buffers)
			total += b.capacity;
		return total;
	}

	public function getMaxRenderTargetMsaaSampleCount(format:TextureFormat):Int {
		if (!canRender(format))
			return 1;
		// The most of 2, 4 and 8 that a renderbuffer of the format accepts.
		var taken:js.lib.Int32Array = gl.getInternalformatParameter(WebGL2RenderingContext.RENDERBUFFER,
			format == Rgba16f ? WebGL2RenderingContext.RGBA16F : WebGL2RenderingContext.RGBA8, WebGL2RenderingContext.SAMPLES);
		var most = 1;
		if (taken != null)
			for (n in taken)
				if (n > most && (n == 2 || n == 4 || n == 8))
					most = n;
		return most;
	}

	public function createRenderTarget(width:Int, height:Int, format:TextureFormat = Rgba8, depth:RenderTargetDepth = Buffer, msaaSampleCount:Int = 0,
			bottomRowFirst:Bool = false):Int {
		if (width <= 0 || height <= 0 || !canRender(format) || msaaSampleCount < 0 || depth == Texture && msaaSampleCount != 1)
			throw "Invalid render target";
		var made = target(width, height, format == Rgba16f, depth, msaaSampleCount);
		made.target.bottom = bottomRowFirst;
		var id = GraphicsHandle.make(GraphicsHandle.TEXTURE, next++);
		textures[id] = made.texture;
		targets[id] = made.target;
		if (depth == Texture) {
			var handle = made.target.depthHandle = GraphicsHandle.make(GraphicsHandle.TEXTURE, next++);
			textures[handle] = made.target.depthTexture;
			depthTargets[handle] = id;
		}
		return id;
	}

	public function getRenderTargetDepth(target:Int):Int {
		var t = targets[target];
		if (t == null || t.depthHandle == 0)
			throw "Invalid render target depth: not a render target created with RenderTargetDepth.Texture";
		return t.depthHandle;
	}

	// A render target width x height, of half floats or bytes, with its depth, of the samples requested (0: the screen's): a depth
	// texture (DEPTH_COMPONENT24, as the renderbuffer is) for one sampled.
	function target(width:Int, height:Int, half:Bool, depth:RenderTargetDepth, msaaSampleCount:Int):{texture:Dynamic, target:Target} {
		// Half floats draw only once their extension is requested, which a restored context hasn't been yet.
		if (half)
			canRender(Rgba16f);
		var internal = half ? WebGL2RenderingContext.RGBA16F : WebGL2RenderingContext.RGBA8;
		var tex = gl.createTexture();
		bindToChange(WebGL2RenderingContext.TEXTURE_2D, tex);
		gl.texImage2D(WebGL2RenderingContext.TEXTURE_2D, 0, internal, width, height, 0, WebGL2RenderingContext.RGBA,
			half ? WebGL2RenderingContext.HALF_FLOAT : WebGL2RenderingContext.UNSIGNED_BYTE, null);
		gl.texParameteri(WebGL2RenderingContext.TEXTURE_2D, WebGL2RenderingContext.TEXTURE_MAX_LEVEL, 0);
		// The count requested (0: the screen's), rounded down to 1, 2, 4 or 8 and to one the format accepts (the list's, most first);
		// with or without depth.
		var asked = Std.int(Math.min(msaaSampleCount == 0 ? this.msaaSampleCount : msaaSampleCount, 8)), count = 1;
		var taken:js.lib.Int32Array = gl.getInternalformatParameter(WebGL2RenderingContext.RENDERBUFFER, internal, WebGL2RenderingContext.SAMPLES);
		if (taken != null)
			for (n in taken)
				if (n <= asked && n > count && (n == 2 || n == 4 || n == 8))
					count = n;
		var depthBuffer:Dynamic = null, depthTexture:Dynamic = null;
		if (depth == Texture) {
			depthTexture = gl.createTexture();
			bindToChange(WebGL2RenderingContext.TEXTURE_2D, depthTexture);
			gl.texStorage2D(WebGL2RenderingContext.TEXTURE_2D, 1, WebGL2RenderingContext.DEPTH_COMPONENT24, width, height);
		} else if (depth != None) {
			depthBuffer = gl.createRenderbuffer();
			gl.bindRenderbuffer(WebGL2RenderingContext.RENDERBUFFER, depthBuffer);
			if (count > 1)
				gl.renderbufferStorageMultisample(WebGL2RenderingContext.RENDERBUFFER, count, WebGL2RenderingContext.DEPTH_COMPONENT24, width, height);
			else
				gl.renderbufferStorage(WebGL2RenderingContext.RENDERBUFFER, WebGL2RenderingContext.DEPTH_COMPONENT24, width, height);
		}
		var framebuffer = gl.createFramebuffer();
		gl.bindFramebuffer(WebGL2RenderingContext.FRAMEBUFFER, framebuffer);
		gl.framebufferTexture2D(WebGL2RenderingContext.FRAMEBUFFER, WebGL2RenderingContext.COLOR_ATTACHMENT0, WebGL2RenderingContext.TEXTURE_2D, tex, 0);
		if (depthTexture != null)
			gl.framebufferTexture2D(WebGL2RenderingContext.FRAMEBUFFER, WebGL2RenderingContext.DEPTH_ATTACHMENT, WebGL2RenderingContext.TEXTURE_2D,
				depthTexture, 0);
		else if (depthBuffer != null && count <= 1)
			gl.framebufferRenderbuffer(WebGL2RenderingContext.FRAMEBUFFER, WebGL2RenderingContext.DEPTH_ATTACHMENT, WebGL2RenderingContext.RENDERBUFFER,
				depthBuffer);
		var complete = gl.checkFramebufferStatus(WebGL2RenderingContext.FRAMEBUFFER) == WebGL2RenderingContext.FRAMEBUFFER_COMPLETE;
		var drawn:Dynamic = null, color:Dynamic = null;
		if (count > 1) {
			color = gl.createRenderbuffer();
			gl.bindRenderbuffer(WebGL2RenderingContext.RENDERBUFFER, color);
			gl.renderbufferStorageMultisample(WebGL2RenderingContext.RENDERBUFFER, count, internal, width, height);
			drawn = gl.createFramebuffer();
			gl.bindFramebuffer(WebGL2RenderingContext.FRAMEBUFFER, drawn);
			gl.framebufferRenderbuffer(WebGL2RenderingContext.FRAMEBUFFER, WebGL2RenderingContext.COLOR_ATTACHMENT0, WebGL2RenderingContext.RENDERBUFFER,
				color);
			gl.framebufferRenderbuffer(WebGL2RenderingContext.FRAMEBUFFER, WebGL2RenderingContext.DEPTH_ATTACHMENT, WebGL2RenderingContext.RENDERBUFFER,
				depthBuffer);
			complete = complete
				&& gl.checkFramebufferStatus(WebGL2RenderingContext.FRAMEBUFFER) == WebGL2RenderingContext.FRAMEBUFFER_COMPLETE;
		}
		gl.bindFramebuffer(WebGL2RenderingContext.FRAMEBUFFER, null);
		if (!complete && !gone()) {
			gl.deleteFramebuffer(framebuffer);
			if (depthBuffer != null)
				gl.deleteRenderbuffer(depthBuffer);
			if (depthTexture != null)
				gl.deleteTexture(depthTexture);
			if (drawn != null) {
				gl.deleteFramebuffer(drawn);
				gl.deleteRenderbuffer(color);
			}
			gl.deleteTexture(tex);
			throw "Render target incomplete";
		}
		return {
			texture: tex,
			target: {
				framebuffer: framebuffer,
				cleared: false,
				depth: depthBuffer,
				depthTexture: depthTexture,
				depthHandle: 0,
				half: half,
				drawn: drawn,
				color: color,
				width: width,
				height: height,
				depthKind: depth,
				asked: msaaSampleCount,
				samples: count,
				bottom: false
			}
		};
	}

	public function createShadowMap(size:Int, layerCount:Int):Int {
		var largest:Int = gone() ? 1 << 30 : gl.getParameter(WebGL2RenderingContext.MAX_TEXTURE_SIZE),
			most:Int = gone() ? 1 << 30 : gl.getParameter(WebGL2RenderingContext.MAX_ARRAY_TEXTURE_LAYERS);
		if (size <= 0 || layerCount <= 0 || size > largest || layerCount > most)
			throw "Invalid shadow map";
		var made = shadowMap(size, layerCount);
		var id = GraphicsHandle.make(GraphicsHandle.TEXTURE, next++);
		textures[id] = made.texture;
		shadowMaps[id] = made.map;
		return id;
	}

	// A shadow map of layerCount layers, size x size, a framebuffer a layer.
	function shadowMap(size:Int, layerCount:Int):{texture:Dynamic, map:{framebuffers:Array<Dynamic>, size:Int}} {
		// Created inside a pass too (a draw's placeholder), so the pass's framebuffer is bound again after.
		var bound = gone() ? null : gl.getParameter(WebGL2RenderingContext.FRAMEBUFFER_BINDING);
		var tex = gl.createTexture();
		bindToChange(WebGL2RenderingContext.TEXTURE_2D_ARRAY, tex);
		gl.texStorage3D(WebGL2RenderingContext.TEXTURE_2D_ARRAY, 1, WebGL2RenderingContext.DEPTH_COMPONENT24, size, size, layerCount);
		var framebuffers = [];
		for (layer in 0...layerCount) {
			var framebuffer = gl.createFramebuffer();
			gl.bindFramebuffer(WebGL2RenderingContext.FRAMEBUFFER, framebuffer);
			gl.framebufferTextureLayer(WebGL2RenderingContext.FRAMEBUFFER, WebGL2RenderingContext.DEPTH_ATTACHMENT, tex, 0, layer);
			// Depth only: colors aren't drawn.
			gl.drawBuffers([WebGL2RenderingContext.NONE]);
			gl.readBuffer(WebGL2RenderingContext.NONE);
			framebuffers.push(framebuffer);
		}
		// Checked once here, never at a pass (a check at every pass stalls the browser).
		var complete = gl.checkFramebufferStatus(WebGL2RenderingContext.FRAMEBUFFER) == WebGL2RenderingContext.FRAMEBUFFER_COMPLETE;
		gl.bindFramebuffer(WebGL2RenderingContext.FRAMEBUFFER, bound);
		if (!complete && !gone()) {
			for (framebuffer in framebuffers)
				gl.deleteFramebuffer(framebuffer);
			gl.deleteTexture(tex);
			throw "Shadow map incomplete";
		}
		return {texture: tex, map: {framebuffers: framebuffers, size: size}};
	}

	// The sampler for shadow maps: each read compares with the map's depth (less or equal), filtered linearly over its texels.
	function comparisonSampler():Dynamic {
		if (comparison == null) {
			comparison = gl.createSampler();
			gl.samplerParameteri(comparison, WebGL2RenderingContext.TEXTURE_MIN_FILTER, WebGL2RenderingContext.LINEAR);
			gl.samplerParameteri(comparison, WebGL2RenderingContext.TEXTURE_MAG_FILTER, WebGL2RenderingContext.LINEAR);
			gl.samplerParameteri(comparison, WebGL2RenderingContext.TEXTURE_WRAP_S, WebGL2RenderingContext.CLAMP_TO_EDGE);
			gl.samplerParameteri(comparison, WebGL2RenderingContext.TEXTURE_WRAP_T, WebGL2RenderingContext.CLAMP_TO_EDGE);
			gl.samplerParameteri(comparison, WebGL2RenderingContext.TEXTURE_COMPARE_MODE, WebGL2RenderingContext.COMPARE_REF_TO_TEXTURE);
			gl.samplerParameteri(comparison, WebGL2RenderingContext.TEXTURE_COMPARE_FUNC, WebGL2RenderingContext.LEQUAL);
		}
		return comparison;
	}

	public function beginShadowPass(map:Int, layerIndex:Int):Void {
		GraphicsHandle.expect(map, GraphicsHandle.TEXTURE, "Invalid shadow pass");
		var m = shadowMaps[map];
		if (active || m == null || layerIndex < 0 || layerIndex >= m.framebuffers.length)
			throw "Invalid shadow pass";
		gl.bindFramebuffer(WebGL2RenderingContext.FRAMEBUFFER, m.framebuffers[layerIndex]);
		// Not flipped: a shadow map's rows are stored bottom first, as its lookups expect.
		inTarget = true;
		flipped = false;
		passTexture = map;
		passDepth = 0;
		open(m.size, m.size, true, 0, 0, 0, 0);
	}

	public function createTexture2dArray(width:Int, height:Int, layerCount:Int, levelCount:Int = 1):Int {
		var largest:Int = gone() ? 1 << 30 : gl.getParameter(WebGL2RenderingContext.MAX_TEXTURE_SIZE),
			most:Int = gone() ? 1 << 30 : gl.getParameter(WebGL2RenderingContext.MAX_ARRAY_TEXTURE_LAYERS);
		if (width <= 0
			|| height <= 0
			|| layerCount <= 0
			|| levelCount <= 0
			|| width > largest
			|| height > largest
			|| layerCount > most
			|| levelCount > 31
			|| (width > height ? width : height) >> (levelCount - 1) == 0)
			throw "Invalid texture array";
		var id = GraphicsHandle.make(GraphicsHandle.TEXTURE, next++);
		textures[id] = textureArray(width, height, layerCount, levelCount);
		textureArrays[id] = {
			framebuffer: gl.createFramebuffer(),
			width: width,
			height: height,
			layers: layerCount,
			levels: levelCount
		};
		return id;
	}

	// A texture array's texture, whose texels WebGL creates as transparent black.
	function textureArray(width:Int, height:Int, layerCount:Int, levelCount:Int):Dynamic {
		var tex = gl.createTexture();
		bindToChange(WebGL2RenderingContext.TEXTURE_2D_ARRAY, tex);
		gl.texStorage3D(WebGL2RenderingContext.TEXTURE_2D_ARRAY, levelCount, WebGL2RenderingContext.RGBA8, width, height, layerCount);
		return tex;
	}

	public function beginTexture2dArrayPass(handle:Int, layerIndex:Int, levelIndex:Int, red:Float, green:Float, blue:Float, alpha:Float):Void {
		GraphicsHandle.expect(handle, GraphicsHandle.TEXTURE, "Invalid texture array pass");
		var a = textureArrays[handle];
		if (active || a == null || layerIndex < 0 || layerIndex >= a.layers || levelIndex < 0 || levelIndex >= a.levels)
			throw "Invalid texture array pass";
		gl.bindFramebuffer(WebGL2RenderingContext.FRAMEBUFFER, a.framebuffer);
		gl.framebufferTextureLayer(WebGL2RenderingContext.FRAMEBUFFER, WebGL2RenderingContext.COLOR_ATTACHMENT0, textures[handle], levelIndex, layerIndex);
		// Flipped, as a target stored top row first is.
		inTarget = flipped = true;
		passTexture = handle;
		passDepth = 0;
		var width = a.width >> levelIndex, height = a.height >> levelIndex;
		open(width > 0 ? width : 1, height > 0 ? height : 1, true, red, green, blue, alpha);
	}

	public function beginTargetPass(target:Int, red:Float, green:Float, blue:Float, alpha:Float):Void
		beginTarget(target, true, red, green, blue, alpha);

	public function resumeTargetPass(target:Int):Void
		beginTarget(target, false, 0, 0, 0, 0);

	// A pass into a target, cleared or retaining what it contains (cleared to transparent black the first time): its multisampled
	// framebuffer when it has one, which retains its samples from pass to pass, resolved into the texture at each pass's end.
	function beginTarget(target:Int, clear:Bool, red:Float, green:Float, blue:Float, alpha:Float):Void {
		GraphicsHandle.expect(target, GraphicsHandle.TEXTURE, "Invalid target pass");
		var t = targets[target];
		if (active || t == null)
			throw "Invalid target pass";
		gl.bindFramebuffer(WebGL2RenderingContext.FRAMEBUFFER, t.drawn != null ? t.drawn : t.framebuffer);
		drawing = t;
		passTexture = target;
		passDepth = t.depthHandle;
		inTarget = true;
		flipped = !t.bottom;
		open(t.width, t.height, clear || !t.cleared, red, green, blue, alpha);
		t.cleared = true;
	}

	public function endTargetPass():Void {
		if (!inTarget)
			throw "A target pass isn't open";
		// Multisampled: its samples resolved into the texture (a blit, which the scissor would cut).
		var t = drawing;
		if (t != null && t.drawn != null) {
			enable(SCISSOR_TEST, false);
			gl.bindFramebuffer(WebGL2RenderingContext.READ_FRAMEBUFFER, t.drawn);
			gl.bindFramebuffer(WebGL2RenderingContext.DRAW_FRAMEBUFFER, t.framebuffer);
			gl.blitFramebuffer(0, 0, t.width, t.height, 0, 0, t.width, t.height, WebGL2RenderingContext.COLOR_BUFFER_BIT, WebGL2RenderingContext.NEAREST);
		}
		drawing = null;
		passTexture = passDepth = 0;
		gl.bindFramebuffer(WebGL2RenderingContext.FRAMEBUFFER, null);
		active = inTarget = flipped = false;
	}

	public function beginFrame(width:Int, height:Int, clearColor:Int):Void {
		if (active || width <= 0 || height <= 0)
			throw "Invalid pass";
		inTarget = flipped = frameEnded = false;
		frameWidth = width;
		frameHeight = height;
		// Three frames of blocks apart: the last frame's draws, three times, rounded up to a power of two, when the pool is shallower.
		while (frameDraws * 3 > poolDepth)
			poolDepth *= 2;
		frameDraws = 0;
		open(width, height, true, Color.getRed(clearColor) / 255, Color.getGreen(clearColor) / 255, Color.getBlue(clearColor) / 255,
			Color.getAlpha(clearColor) / 255);
	}

	// Opens a pass on the bound framebuffer, width x height, cleared or not.
	function open(width:Int, height:Int, clear:Bool, red:Float, green:Float, blue:Float, alpha:Float):Void {
		active = true;
		passHeight = height;
		lost = gone();
		// The masks may change here: the first draw compares its pipeline's fixed state with what is set.
		statePipeline = null;
		enable(SCISSOR_TEST, false);
		if (clear) {
			maskDepth(true);
			// A depth-only draw or a color write mask before may have masked the colors off: a clear writes them all.
			maskColor(All);
			gl.clearColor(red, green, blue, alpha);
			gl.clearDepth(1);
			gl.clear(WebGL2RenderingContext.COLOR_BUFFER_BIT | WebGL2RenderingContext.DEPTH_BUFFER_BIT);
		}
		gl.viewport(0, 0, width, height);
	}

	public function applyScissor(x:Int, y:Int, w:Int, h:Int):Void {
		if (!active || w < 0 || h < 0)
			throw "Invalid scissor";
		enable(SCISSOR_TEST, true);
		// From the bottom left, as requested; a flipped pass's rows are upside down.
		gl.scissor(x, flipped ? passHeight - y - h : y, w, h);
	}

	public function resetScissor():Void {
		if (!active)
			throw "A pass isn't open";
		enable(SCISSOR_TEST, false);
	}

	public function applyViewport(x:Int, y:Int, w:Int, h:Int):Void {
		if (!active || w <= 0 || h <= 0)
			throw "Invalid viewport";
		// From the bottom left, as requested; a flipped pass's rows are upside down.
		gl.viewport(x, flipped ? passHeight - y - h : y, w, h);
	}

	// GL's blend factors and equations, by BlendFactor's and BlendOperation's values.
	static final FACTORS = [
		WebGL2RenderingContext.ZERO,
		WebGL2RenderingContext.ONE,
		WebGL2RenderingContext.SRC_COLOR,
		WebGL2RenderingContext.ONE_MINUS_SRC_COLOR,
		WebGL2RenderingContext.DST_COLOR,
		WebGL2RenderingContext.ONE_MINUS_DST_COLOR,
		WebGL2RenderingContext.SRC_ALPHA,
		WebGL2RenderingContext.ONE_MINUS_SRC_ALPHA,
		WebGL2RenderingContext.DST_ALPHA,
		WebGL2RenderingContext.ONE_MINUS_DST_ALPHA,
		WebGL2RenderingContext.SRC_ALPHA_SATURATE
	];

	static final OPERATIONS = [
		WebGL2RenderingContext.FUNC_ADD,
		WebGL2RenderingContext.FUNC_SUBTRACT,
		WebGL2RenderingContext.FUNC_REVERSE_SUBTRACT,
		WebGL2RenderingContext.MIN,
		WebGL2RenderingContext.MAX
	];

	// Whether a blend's every field is one GL has: four factors of 4 bits, below 11, and two operations of 3, below 5.
	static function validBlend(blend:Int):Bool {
		for (shift in [0, 4, 8, 12, 16, 19])
			if ((blend >> shift & (shift < 16 ? 15 : 7)) >= (shift < 16 ? 11 : 5))
				return false;
		return blend >>> 22 == 0;
	}

	function blend(mode:Blend):Void {
		enable(BLEND, mode != Blend.OPAQUE);
		if (mode != Blend.OPAQUE && blending != (mode : Int)) {
			blending = mode;
			gl.blendFuncSeparate(FACTORS[mode.colorSource], FACTORS[mode.colorDestination], FACTORS[mode.alphaSource], FACTORS[mode.alphaDestination]);
			gl.blendEquationSeparate(OPERATIONS[mode.colorOperation], OPERATIONS[mode.alphaOperation]);
		}
	}

	public function draw(pipeline:Int, buffers:Array<Int>, bufferOffsets:Null<Array<Int>>, indexBuffer:Int, firstElementIndex:Int, elementCount:Int,
			firstInstanceIndex:Int, instanceCount:Int, textures:Array<Int>, samplings:Array<Sampling>, uniforms:Array<Null<Bytes>>):Void {
		GraphicsHandle.expect(pipeline, GraphicsHandle.PIPELINE, "Invalid draw");
		for (texture in textures)
			if (texture != 0)
				GraphicsHandle.expect(texture, GraphicsHandle.TEXTURE, "Invalid draw texture");
		for (buffer in buffers)
			if (buffer != 0)
				GraphicsHandle.expect(buffer, GraphicsHandle.BUFFER, "Invalid draw");
		var p = pipelines[pipeline];
		if (!active || p == null)
			throw "Invalid draw";
		var shader = shaders[p.shader],
			group = p.primitive == Points ? 1 : p.primitive == Lines ? 2 : 3,
			ix = p.indexed ? this.buffers[GraphicsHandle.expect(indexBuffer, GraphicsHandle.BUFFER, "Invalid draw")] : null;
		if (firstElementIndex < 0
			|| elementCount <= 0
			|| elementCount % group != 0
			|| firstInstanceIndex < 0
			|| instanceCount <= 0
			|| p.indexed
			&& (ix == null || !ix.index || (firstElementIndex + elementCount) * 4 > ix.used))
			throw "Invalid draw";
		// Each buffer's records must cover the draw: an instanced one's the instances, a vertex one's the vertices (indexed: GL checks them).
		for (i in 0...p.buffers.length) {
			var layout = p.buffers[i];
			if (layout.attributes.length == 0)
				continue;
			var b = i < buffers.length ? this.buffers[buffers[i]] : null;
			var offset = bufferOffsets != null && i < bufferOffsets.length ? bufferOffsets[i] : 0;
			if (b == null
				|| b.index
				|| offset < 0
				|| offset % 4 != 0
				|| offset > b.used
				|| layout.instanced
				&& offset + (firstInstanceIndex + instanceCount) * layout.stride > b.used
					|| !layout.instanced
					&& !p.indexed
					&& offset + (firstElementIndex + elementCount) * layout.stride > b.used)
				throw "Invalid draw";
		}
		if (lost)
			return;
		if (shader.building != null)
			finish(shader);
		if (boundProgram != shader.program) {
			gl.useProgram(shader.program);
			boundProgram = shader.program;
		}
		bindTextures(shader, textures, samplings);
		bindBlocks(shader, uniforms, p);
		var kept:Null<Vao> = anyStatic(p, buffers) ? vao(pipeline, p, buffers, bufferOffsets, firstInstanceIndex) : null;
		if (kept == null) {
			defaultVao();
			if (!sameLayout(p, buffers, bufferOffsets, firstInstanceIndex))
				feed(p, buffers, bufferOffsets, firstInstanceIndex);
		}
		if (constantsPipeline != p)
			constants(p, shader);
		if (statePipeline != p || stateFlipped != flipped)
			fixedState(p);
		var mode = p.primitive == Points ? WebGL2RenderingContext.POINTS : p.primitive == Lines ? WebGL2RenderingContext.LINES : WebGL2RenderingContext.TRIANGLES;
		if (p.indexed) {
			if (boundIndex != ix.buffer) {
				gl.bindBuffer(WebGL2RenderingContext.ELEMENT_ARRAY_BUFFER, ix.buffer);
				boundIndex = ix.buffer;
				if (kept != null)
					kept.index = ix.buffer;
				else
					defaultIndex = ix.buffer;
			}
			gl.drawElementsInstanced(mode, elementCount, WebGL2RenderingContext.UNSIGNED_INT, firstElementIndex * 4, instanceCount);
		} else
			gl.drawArraysInstanced(mode, firstElementIndex, elementCount, instanceCount);
	}

	// Whether a buffer the pipeline reads attributes from is static, so a vertex array over the layout is worth retaining.
	function anyStatic(p:PipelineDesc, buffers:Array<Int>):Bool {
		for (i in 0...p.buffers.length)
			if (p.buffers[i].attributes.length > 0 && this.buffers[buffers[i]].isStatic)
				return true;
		return false;
	}

	// Where a draw's records start in one of its buffers, in bytes. WebGL2 doesn't have a base instance: an instanced buffer's attributes
	// start at the draw's first record instead.
	static inline function startOf(p:PipelineDesc, i:Int, bufferOffsets:Null<Array<Int>>, firstInstanceIndex:Int):Int
		return (bufferOffsets != null && i < bufferOffsets.length ? bufferOffsets[i] : 0)
			+ (p.buffers[i].instanced ? firstInstanceIndex * p.buffers[i].stride : 0);

	// The vertex array for a layout with a static buffer, bound: created and fed the first time, located among the pipeline's after, and
	// its stream buffers' pointers set again where their starts differ from its last draw's.
	function vao(pipeline:Int, p:PipelineDesc, buffers:Array<Int>, bufferOffsets:Null<Array<Int>>, firstInstanceIndex:Int):Vao {
		var layouts = vaos.get(pipeline);
		if (layouts == null)
			vaos.set(pipeline, layouts = []);
		// Located by the first buffer, the mesh's vertices: many meshes are drawn through one pipeline.
		var made = layouts.get(buffers[0]);
		if (made != null)
			for (v in made) {
				if (!same(v.buffers, buffers))
					continue;
				var matches = true;
				for (i in 0...p.buffers.length)
					if (v.fixed[i] && v.starts[i] != startOf(p, i, bufferOffsets, firstInstanceIndex)) {
						matches = false;
						break;
					}
				if (!matches)
					continue;
				if (currentVao != v.vao) {
					gl.bindVertexArray(v.vao);
					currentVao = v.vao;
				}
				boundIndex = v.index;
				for (i in 0...p.buffers.length) {
					var start = startOf(p, i, bufferOffsets, firstInstanceIndex);
					if (v.starts[i] != start) {
						v.starts[i] = start;
						if (p.buffers[i].attributes.length > 0)
							point(p.buffers[i], buffers[i], start);
					}
				}
				return v;
			}
		if (vaoCount >= MOST_VAOS) {
			dropVaos(true);
			vaos.set(pipeline, layouts = []);
			made = null;
		}
		if (made == null)
			layouts.set(buffers[0], made = []);
		var kept:Vao = {
			vao: gl.createVertexArray(),
			index: null,
			buffers: buffers.copy(),
			starts: [for (i in 0...p.buffers.length) startOf(p, i, bufferOffsets, firstInstanceIndex)],
			fixed: [
				for (i in 0...p.buffers.length)
					p.buffers[i].attributes.length > 0 && this.buffers[buffers[i]].isStatic
			]
		};
		made.push(kept);
		vaoCount++;
		gl.bindVertexArray(kept.vao);
		currentVao = kept.vao;
		pointers(p, buffers, bufferOffsets, firstInstanceIndex);
		boundIndex = null;
		return kept;
	}

	// Whether two lists of ints contain the same, both null counting as the same.
	static function same(a:Null<Array<Int>>, b:Null<Array<Int>>):Bool {
		if (a == null || b == null)
			return a == b;
		if (a.length != b.length)
			return false;
		for (i in 0...a.length)
			if (a[i] != b[i])
				return false;
		return true;
	}

	// Releases the vertex arrays over a buffer, or of a pipeline (0 for any).
	function dropVaosOver(buffer:Int, pipeline:Int):Void {
		for (owner => layouts in vaos)
			for (first => made in layouts) {
				var i = made.length;
				while (--i >= 0) {
					var v = made[i];
					if (owner != pipeline && v.buffers.indexOf(buffer) < 0)
						continue;
					if (currentVao == v.vao) {
						gl.bindVertexArray(null);
						currentVao = null;
						boundIndex = defaultIndex;
					}
					gl.deleteVertexArray(v.vao);
					vaoCount--;
					made.splice(i, 1);
				}
				if (made.length == 0)
					layouts.remove(first);
			}
		vaos.remove(pipeline);
	}

	// Whether the vertex layout fed to the last draw is the one this draw requests: the same pipeline, buffers, offsets and first
	// instance.
	function sameLayout(p:PipelineDesc, buffers:Array<Int>, bufferOffsets:Null<Array<Int>>, firstInstanceIndex:Int):Bool {
		if (layoutPipeline != p || layoutFirstInstance != firstInstanceIndex || layoutBuffers.length != buffers.length)
			return false;
		for (i in 0...buffers.length)
			if (layoutBuffers[i] != buffers[i])
				return false;
		if (bufferOffsets == null)
			return layoutOffsets == null;
		if (layoutOffsets == null || layoutOffsets.length != bufferOffsets.length)
			return false;
		for (i in 0...bufferOffsets.length)
			if (layoutOffsets[i] != bufferOffsets[i])
				return false;
		return true;
	}

	// Feeds the pipeline's buffers to its attributes in the default vertex array: each attribute's pointer into its buffer, the slots the
	// last layout enabled and this one doesn't disabled, and the layout remembered.
	function feed(p:PipelineDesc, buffers:Array<Int>, bufferOffsets:Null<Array<Int>>, firstInstanceIndex:Int):Void {
		var used = pointers(p, buffers, bufferOffsets, firstInstanceIndex);
		for (slot in 0...enabled.length)
			if (enabled[slot] && used[slot] != true) {
				gl.disableVertexAttribArray(slot);
				gl.vertexAttribDivisor(slot, 0);
			}
		enabled = used;
		layoutPipeline = p;
		layoutBuffers = buffers.copy();
		layoutOffsets = bufferOffsets == null ? null : bufferOffsets.copy();
		layoutFirstInstance = firstInstanceIndex;
	}

	// Sets each attribute's pointer into its buffer, enabled, in the vertex array bound, and returns the slots fed.
	function pointers(p:PipelineDesc, buffers:Array<Int>, bufferOffsets:Null<Array<Int>>, firstInstanceIndex:Int):Array<Bool> {
		var used = [];
		for (i in 0...p.buffers.length) {
			var layout = p.buffers[i];
			if (layout.attributes.length == 0)
				continue;
			point(layout, buffers[i], startOf(p, i, bufferOffsets, firstInstanceIndex));
			for (a in layout.attributes) {
				gl.enableVertexAttribArray(a.slot);
				gl.vertexAttribDivisor(a.slot, layout.instanced ? 1 : 0);
				used[a.slot] = true;
			}
		}
		return used;
	}

	// Sets the pointers of one buffer's attributes, in the vertex array bound, from a start in bytes.
	function point(layout:VertexBuffer, buffer:Int, start:Int):Void {
		bindArray(this.buffers[buffer].buffer);
		for (a in layout.attributes)
			gl.vertexAttribPointer(a.slot, a.format.componentCount, TYPES[a.format],
				(a.format : Int) >= (UByte4Norm : Int) && (a.format : Int) <= (Short4Norm : Int), layout.stride, start + a.offset);
	}

	// Sets what isn't fed by any of the pipeline's buffers: the pipeline's constant, or (0, 0, 0, 1).
	function constants(p:PipelineDesc, shader:Program):Void {
		var fed = [];
		for (layout in p.buffers)
			for (a in layout.attributes)
				fed[a.slot] = true;
		for (slot in 0...shader.attributeTypes.length)
			if (fed[slot] != true)
				gl.vertexAttrib4f(slot, 0, 0, 0, 1);
		if (p.attributeConstants != null)
			for (c in p.attributeConstants) {
				var v = c.values;
				gl.vertexAttrib4f(c.slot, v.length > 0 ? v[0] : 0, v.length > 1 ? v[1] : 0, v.length > 2 ? v[2] : 0, v.length > 3 ? v[3] : 1);
			}
		constantsPipeline = p;
	}

	// Sets what of the pipeline's fixed state isn't set already: depth test and write, culling, winding (flipped, the front faces wind the
	// other way, gl_FrontFacing too), color mask and blend.
	function fixedState(p:PipelineDesc):Void {
		enable(DEPTH_TEST, p.depthTest != DepthTest.Off);
		if (p.depthTest != DepthTest.Off) {
			var test = p.depthTest == DepthTest.Greater ? WebGL2RenderingContext.GREATER : p.depthTest == DepthTest.Always ? WebGL2RenderingContext.ALWAYS : p.depthTest == DepthTest.Less ? WebGL2RenderingContext.LESS : WebGL2RenderingContext.LEQUAL;
			if (depthFunction != test) {
				depthFunction = test;
				gl.depthFunc(test);
			}
		}
		maskDepth(p.depthWrite);
		// GL's polygon offset: the slope's factor, then the constant in resolvable units.
		var bias = p.depthBias == null ? 0. : p.depthBias,
			slope = p.depthSlopeBias == null ? 0. : p.depthSlopeBias,
			biased = bias != 0 || slope != 0;
		enable(POLYGON_OFFSET, biased);
		if (biased && (constantBias != bias || slopeBias != slope)) {
			constantBias = bias;
			slopeBias = slope;
			gl.polygonOffset(slope, bias);
		}
		enable(CULL_FACE, p.cull != CullFace.None);
		if (p.cull != CullFace.None) {
			var face = p.cull == CullFace.Front ? WebGL2RenderingContext.FRONT : WebGL2RenderingContext.BACK;
			if (culledFace != face) {
				culledFace = face;
				gl.cullFace(face);
			}
		}
		var front = flipped != p.clockwise ? WebGL2RenderingContext.CW : WebGL2RenderingContext.CCW;
		if (winding != front) {
			winding = front;
			gl.frontFace(front);
		}
		maskColor(p.depthOnly ? None : p.colorWrite == null ? All : p.colorWrite);
		blend(p.blend);
		statePipeline = p;
		stateFlipped = flipped;
	}

	// What an unbound slot reads (a draw's texture 0 where the program declares one): a 1x1 texture of the slot's kind, clear, created
	// when first required.
	function placeholder(kind:Int):Int {
		if (placeholders[kind] == 0)
			placeholders[kind] = kind == CUBE_PLACEHOLDER ? createCubeTexture(1, [Bytes.alloc(24)],
				Rgba8) : kind == SHADOW_PLACEHOLDER ? createShadowMap(1,
					1) : kind == ARRAY_PLACEHOLDER ? createTexture2dArray(1, 1, 1) : createTexture(1, 1, [Bytes.alloc(4)]);
		return placeholders[kind];
	}

	// Binds textures by the program's slots, each sampled by its kind: a shadow map through the comparison sampler, a slot the program never
	// filters (it only fetches texels) and a data texture nearest, any other as its sampling specifies.
	function bindTextures(shader:Program, textures:Array<Int>, samplings:Array<Sampling>):Void
		for (slot in 0...shader.textures.length) {
			if (shader.textures[slot] == null)
				continue;
			// A slot unbound by the draw reads a placeholder of its kind.
			var handle = slot < textures.length && textures[slot] != 0 ? textures[slot] : placeholder(shader.kinds[slot]),
				t = this.textures[handle];
			if (t == null)
				throw "Invalid draw texture";
			if (handle == passTexture || passDepth != 0 && handle == passDepth)
				throw "Invalid draw texture: it is the pass's own target, which a draw into it can't sample";
			var shadow = shadowMaps.exists(handle),
				cube = !shadow && cubes.exists(handle);
			// A target's depth texture is read nearest, its wraps retained (Sampling's bits 1-4): WebGL2 doesn't filter a depth texture.
			var s = shadow ? comparisonSampler() : cube ? sampler(slot < samplings.length ? samplings[slot] : Sampling.LINEAR) : sampler(dataTextures.exists(handle)
				|| shader.unfiltered[slot]
				|| slot >= samplings.length ? Sampling.NEAREST : depthTargets.exists(handle) ? cast((samplings[slot] : Int) & 30) : samplings[slot]);
			var sameTexture = unitTextures[slot] == handle,
				sameSampler = unitSamplers[slot] == s;
			if (sameTexture && sameSampler)
				continue;
			if (!sameTexture) {
				if (activeUnit != slot) {
					gl.activeTexture(WebGL2RenderingContext.TEXTURE0 + slot);
					activeUnit = slot;
				}
				gl.bindTexture(shadow
					|| textureArrays.exists(handle) ? WebGL2RenderingContext.TEXTURE_2D_ARRAY : cube ? WebGL2RenderingContext.TEXTURE_CUBE_MAP : WebGL2RenderingContext.TEXTURE_2D,
					t);
				unitTextures[slot] = handle;
			}
			if (!sameSampler) {
				gl.bindSampler(slot, s);
				unitSamplers[slot] = s;
			}
		}

	// Uploads the program's uniform blocks from uniforms by stage and slot, each its declared size, into their binding points' buffers;
	// the pipeline's flip uniform written into a copy as its flip specifies, and the fragment rows' uniform: GL counts gl_FragCoord.y
	// from the framebuffer's first row, the image's top in a flipped pass.
	function bindBlocks(shader:Program, uniforms:Array<Null<Bytes>>, p:PipelineDesc):Void {
		// The turn moves round the pool; the pool can only have grown since the last draw, which maintains every turn's buffer as its
		// own.
		drawTurn = drawTurn + 1 < poolDepth ? drawTurn + 1 : 0;
		frameDraws++;
		for (block in shader.blocks) {
			var data = block.point < uniforms.length ? uniforms[block.point] : null;
			if (data == null || data.length < block.size)
				throw "Invalid draw uniforms: a block's bytes missing or short";
			if (!block.bound)
				continue;
			// The block's own bytes, read up to its size: a draw doesn't allocate anything.
			var bytes:js.lib.Uint8Array = @:privateAccess data.b;
			var flipSlot = p.flipBlockSlot == null ? 0 : p.flipBlockSlot,
				flipOffset = p.flipOffset == null ? 0 : p.flipOffset;
			var flips = p.flip != None && block.point == flipSlot && (p.flip == ClipScale || flipped),
				rows = block.point == shader.rowsPoint;
			if (flips || rows) {
				if (flippedBlock.length < block.size)
					flippedBlock = new js.lib.Uint8Array(block.size);
				var copy = flippedBlock.subarray(0, block.size);
				copy.set(bytes.length == block.size ? bytes : bytes.subarray(0, block.size));
				var floats = new js.lib.Float32Array(copy.buffer, 0, block.size >> 2),
					at = flipOffset >> 2,
					rowsAt = shader.rowsOffset >> 2;
				if (flips && p.flip == ClipScale && at + 4 <= floats.length) {
					floats[at] = 1;
					floats[at + 1] = flipped ? -1 : 1;
					floats[at + 2] = 1;
					floats[at + 3] = 1;
				} else if (flips && p.flip == ViewProjection && at + 16 <= floats.length)
					for (i in [1, 5, 9, 13])
						floats[at + i] = -floats[at + i];
				if (rows && rowsAt + 2 <= floats.length) {
					floats[rowsAt] = flipped ? -1 : 1;
					floats[rowsAt + 1] = flipped ? passHeight : 0;
				}
				bytes = copy;
			}
			if (sameWords(block, bytes))
				continue;
			var pool = blockBuffers[block.point];
			if (pool == null || blockBufferSizes[block.point] < block.size) {
				// A larger block than the point's buffers contain: they are deleted, and created again at its size as their turns
				// arrive.
				if (pool != null)
					for (made in pool)
						if (made != null)
							gl.deleteBuffer(made);
				pool = blockBuffers[block.point] = [];
				blockBufferSizes[block.point] = block.size;
			}
			var buffer = pool[drawTurn];
			if (buffer == null) {
				buffer = pool[drawTurn] = gl.createBuffer();
				gl.bindBuffer(WebGL2RenderingContext.UNIFORM_BUFFER, buffer);
				gl.bufferData(WebGL2RenderingContext.UNIFORM_BUFFER, blockBufferSizes[block.point], WebGL2RenderingContext.DYNAMIC_DRAW);
			} else
				gl.bindBuffer(WebGL2RenderingContext.UNIFORM_BUFFER, buffer);
			gl.bufferSubData(WebGL2RenderingContext.UNIFORM_BUFFER, 0, bytes, 0, block.size);
			// The point reads the whole buffer, the point's largest block, so a block of any size that fits reads it.
			gl.bindBufferBase(WebGL2RenderingContext.UNIFORM_BUFFER, block.point, buffer);
		}
	}

	// Whether a block's bytes are the ones the buffer bound to its point was written with; remembered as such when they aren't.
	function sameWords(block:ProgramBlock, bytes:js.lib.Uint8Array):Bool {
		var point = block.point, count = block.size >> 2;
		var kept = blockWords[point];
		if (kept == null || kept.length < count) {
			kept = blockWords[point] = new js.lib.Int32Array(count);
			blockWordBytes[point] = 0;
		}
		// The bytes as words, a view retained with them, as a caller writes the same bytes at each draw.
		var words:js.lib.Int32Array = untyped bytes.helixWords;
		if (words == null)
			untyped bytes.helixWords = words = new js.lib.Int32Array(bytes.buffer, bytes.byteOffset, bytes.length >> 2);
		var i = 0;
		if (blockWordBytes[point] >= block.size)
			while (i < count && kept[i] == words[i])
				i++;
		if (i == count)
			return true;
		while (i < count) {
			kept[i] = words[i];
			i++;
		}
		blockWordBytes[point] = block.size;
		return false;
	}

	public function endFrame():Void {
		if (!active || inTarget)
			throw "A screen pass isn't open";
		active = false;
		frameEnded = true;
		for (h in written) {
			var b = buffers[h];
			if (b == null)
				continue;
			if (b.appended)
				b.used = 0;
			b.appended = b.updated = false;
		}
		written = [];
	}

	// The fences of the frames presented that the GPU hasn't finished, the oldest first, when each was presented, and when the last was, in
	// milliseconds.
	final frameFences:Array<js.html.webgl.Sync> = [];
	final frameTimes:Array<Float> = [];
	var presentedAt = 0.;
	// Whether canBeginFrame limits the unfinished frames, and when a frame was last seen to be over PROMPT_FRAME old before the GPU finished
	// it. A limit from the first frame slows a phone that has just enough time for each: a frame it isn't ready for waits for the display's
	// next refresh. Without any, the frames an overloaded GPU is behind add up: about eight waiting stopped a UHD 630 for 300 ms at a time.
	var limited = false;
	var lateAt = 0.;
	// The mean time between frames presented, the last ones counting most, in milliseconds. A frame has a fence only while it is over SLOW_FRAME, as
	// one each frame costs a phone's frame several milliseconds.
	var meanInterval = 0.;

	static inline final UNFINISHED_FRAMES = 3;
	static inline final SLOW_FRAME = 25;
	// How old an unfinished frame is as the limit begins, and how old each is at most, for how long, before the limit ends, in
	// milliseconds. Three frames of a GPU that draws 30 a second are 100 old.
	static inline final LATE_FRAME = 250;
	static inline final PROMPT_FRAME = 100;
	static inline final PROMPT_TIME = 1000;
	// The longest a frame is delayed, in milliseconds, for a GPU whose fences don't pass, and the most fences retained for one.
	static inline final LONGEST_WAIT = 1000;
	static inline final MOST_FENCES = 64;

	public function present():Void {
		if (gone())
			return;
		var now = js.Browser.window.performance.now();
		// A stop, such as a hidden page's, counts as one late frame.
		meanInterval += (Math.min(now - presentedAt, LATE_FRAME) - meanInterval) / 10;
		presentedAt = now;
		readFences(now);
		if (!limited && meanInterval <= SLOW_FRAME)
			return;
		if (frameFences.length == MOST_FENCES)
			dropFence();
		frameFences.push(gl.fenceSync(WebGL2RenderingContext.SYNC_GPU_COMMANDS_COMPLETE, 0));
		frameTimes.push(now);
		gl.flush();
	}

	public function canBeginFrame():Bool {
		if (gone())
			return true;
		var now = js.Browser.window.performance.now();
		readFences(now);
		return !limited || frameFences.length < UNFINISHED_FRAMES || now - presentedAt > LONGEST_WAIT;
	}

	// Drops the fences that have passed, the GPU finishing frames in order, and begins or ends the limit by how old the frames are.
	function readFences(now:Float):Void {
		while (frameFences.length > 0
			&& gl.getSyncParameter(frameFences[0], WebGL2RenderingContext.SYNC_STATUS) != WebGL2RenderingContext.UNSIGNALED) {
			if (now - frameTimes[0] > PROMPT_FRAME)
				lateAt = now;
			dropFence();
		}
		if (frameFences.length > 0) {
			var age = now - frameTimes[0];
			if (age > PROMPT_FRAME)
				lateAt = now;
			if (age > LATE_FRAME)
				limited = true;
		}
		if (limited && now - lateAt > PROMPT_TIME)
			limited = false;
	}

	function dropFence():Void {
		gl.deleteSync(frameFences.shift());
		frameTimes.shift();
	}

	public function readPixels(handle:Int, read:(pixels:Bytes, width:Int, height:Int) -> Void, failed:String->Void):Void {
		if (handle != 0)
			GraphicsHandle.expect(handle, GraphicsHandle.TEXTURE, "Invalid texture to read");
		if (active)
			throw "Inside a pass";
		if (gone()) {
			failed("The graphics context is lost");
			return;
		}
		var t = targets[handle], p = plainTextures[handle];
		// Half floats read back only as floats in WebGL2: not this call's RGBA8.
		if (handle != 0 && (t == null || t.half) && (p == null || p.format != Rgba8))
			throw "Invalid texture to read";
		if (handle == 0 && !frameEnded) {
			failed("The frame hasn't ended");
			return;
		}
		var width = handle == 0 ? frameWidth : t != null ? t.width : p.width,
			height = handle == 0 ? frameHeight : t != null ? t.height : p.height;
		if (p != null) {
			// A texture's top level, through a framebuffer of its own, created the first time.
			if (reading == null)
				reading = gl.createFramebuffer();
			gl.bindFramebuffer(WebGL2RenderingContext.FRAMEBUFFER, reading);
			gl.framebufferTexture2D(WebGL2RenderingContext.FRAMEBUFFER, WebGL2RenderingContext.COLOR_ATTACHMENT0, WebGL2RenderingContext.TEXTURE_2D,
				textures[handle], 0);
		} else
			gl.bindFramebuffer(WebGL2RenderingContext.FRAMEBUFFER, handle == 0 ? null : t.framebuffer);
		var pixels = new js.lib.Uint8Array(width * height * 4);
		gl.readPixels(0, 0, width, height, WebGL2RenderingContext.RGBA, WebGL2RenderingContext.UNSIGNED_BYTE, pixels);
		gl.bindFramebuffer(WebGL2RenderingContext.FRAMEBUFFER, null);
		var raw = Bytes.ofData(pixels.buffer);
		if (handle != 0) {
			// A texture's rows are its first first, as uploaded, and a target's as stored: top first, drawn flipped, or bottom first.
			read(raw, width, height);
			return;
		}
		// The screen's rows arrive bottom first (GL's origin).
		var rgba = Bytes.alloc(raw.length), row = width * 4;
		for (y in 0...height)
			rgba.blit(y * row, raw, (height - 1 - y) * row, row);
		read(rgba, width, height);
	}

	public function disposeBuffer(handle:Int):Void {
		GraphicsHandle.expect(handle, GraphicsHandle.BUFFER, "Invalid buffer");
		var b = buffers[handle];
		if (b == null)
			throw "Invalid buffer";
		gl.deleteBuffer(b.buffer);
		if (boundArray == b.buffer)
			boundArray = null;
		buffers.remove(handle);
		// Deleted, it is unbound wherever it was bound; the layout fed may have read it, and a vertex array over it is deleted.
		dropVaosOver(handle, 0);
		if (boundIndex == b.buffer)
			boundIndex = null;
		if (defaultIndex == b.buffer)
			defaultIndex = null;
		layoutPipeline = null;
	}

	public function disposeTexture(handle:Int):Void {
		GraphicsHandle.expect(handle, GraphicsHandle.TEXTURE, "Invalid texture");
		var t = textures[handle];
		if (t == null || depthTargets.exists(handle))
			throw "Invalid texture";
		gl.deleteTexture(t);
		// Deleted, it is unbound from every unit it was on.
		for (unit in 0...unitTextures.length)
			if (unitTextures[unit] == handle)
				unitTextures[unit] = 0;
		textures.remove(handle);
		cubes.remove(handle);
		dataTextures.remove(handle);
		plainTextures.remove(handle);
		var map = shadowMaps[handle];
		if (map != null) {
			for (framebuffer in map.framebuffers)
				gl.deleteFramebuffer(framebuffer);
			shadowMaps.remove(handle);
		}
		var array = textureArrays[handle];
		if (array != null) {
			gl.deleteFramebuffer(array.framebuffer);
			textureArrays.remove(handle);
		}
		var target = targets[handle];
		if (target != null) {
			gl.deleteFramebuffer(target.framebuffer);
			if (target.depth != null)
				gl.deleteRenderbuffer(target.depth);
			if (target.drawn != null) {
				gl.deleteFramebuffer(target.drawn);
				gl.deleteRenderbuffer(target.color);
			}
			targets.remove(handle);
			// Its depth texture is disposed with it.
			if (target.depthHandle != 0) {
				depthTargets.remove(target.depthHandle);
				disposeTexture(target.depthHandle);
			}
		}
	}

	public function dispose():Void {
		canvas.removeEventListener("webglcontextlost", cancelLoss);
		canvas.removeEventListener("webglcontextrestored", restored);
		for (made in placeholders)
			if (made != 0)
				disposeTexture(made);
		placeholders = [0, 0, 0, 0];
		for (s in shaders)
			drop(s);
		shaders.clear();
		pipelines.clear();
		for (made in samplers)
			if (made != null)
				gl.deleteSampler(made);
		samplers = [];
		if (comparison != null)
			gl.deleteSampler(comparison);
		comparison = null;
		for (made in frameFences)
			gl.deleteSync(made);
		frameFences.resize(0);
		frameTimes.resize(0);
		limited = false;
		if (reading != null)
			gl.deleteFramebuffer(reading);
		reading = null;
		for (pool in blockBuffers)
			if (pool != null)
				for (made in pool)
					if (made != null)
						gl.deleteBuffer(made);
		blockBuffers = [];
		blockBufferSizes = [];
		blockWordBytes = [];
		dropVaos(true);
		forgetState();
	}
}

/** A vertex array retained for a layout: its object, the element buffer bound in it, the layout's buffers, where the records of each
	start as its pointers are set, in bytes, and whether each is static, its start then part of the key. */
private typedef Vao = {
	vao:Dynamic,
	index:Dynamic,
	buffers:Array<Int>,
	starts:Array<Int>,
	fixed:Array<Bool>
}
