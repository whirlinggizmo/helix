package helix.raylib.internal;

import helix.math.MathTools;
import helix.math.Matrix4;
import haxe.io.Bytes;
import helix.platform.Blend;
import helix.platform.ColorChannels;
import helix.platform.IGraphics;
import helix.platform.Primitive;
import helix.platform.VertexFormat;
import helix.raylib.modules.RDebug;

/** Records a frame's drawing as rlgl orders it, and draws it at the frame's end: each render texture's pass, then the screen's.

	Shapes, text and textures are immediate vertices, collected in one buffer, uploaded once in each pass; a mesh draws from its own
	buffers. A run of quads of one texture through the default shader, flat in z and each quad one color over a rectangle of the texture
	(every `DrawTexture*`, `DrawRectangle*` and glyph), is stored as sprites instead: a 52-byte record a quad, drawn as instances of one
	quad through the sprite shader, a third of the bytes and a quarter of the writes of its four vertices. Anything else retains its
	vertices, and runs stay in order, so mixing them doesn't cost anything. As in rlgl, immediate vertices wait in a batch until it is
	flushed (`flush`: a change of mode, matrices, shader, blending, scissor or pass, and the pass's end), and are drawn then with the
	state and the program's values as they are at that moment: rlgl's state calls (wire and point mode, culling, depth) don't flush, so
	they reach what is in the batch. A mesh is drawn as it is requested, with the state then, ahead of the batch's vertices still
	waiting. */
@:noCompletion
class Frame {
	/** The bytes of an immediate vertex, raylib's batch vertex: a position, a texture coordinate and a normal as floats, and a color as
		four bytes. */
	static inline final STRIDE = 36;

	/** Each raylib attribute's place in an immediate vertex, in bytes. */
	static final OFFSETS = [
		"vertexPosition" => 0,
		"vertexTexCoord" => 12,
		"vertexNormal" => 20,
		"vertexColor" => 32
	];

	/** Each raylib attribute's format, in an immediate vertex, a mesh's buffer and the one record of `constants` alike: floats, but for a
		color's four bytes, as raylib feeds them. */
	static final FORMATS:Map<String, VertexFormat> = [
		"vertexPosition" => Float3,
		"vertexTexCoord" => Float2,
		"vertexNormal" => Float3,
		"vertexColor" => UByte4Norm,
		"vertexTangent" => Float4,
		"vertexTexCoord2" => Float2,
		"vertexBoneIds" => Float4,
		"vertexBoneIndices" => Float4,
		"vertexBoneWeights" => Float4
	];

	/** Each raylib attribute's buffer in a mesh, by raylib's buffer index: the bone ids by raylib 5.5's name or 6.2's. */
	static final MESH_BUFFERS = [
		"vertexPosition" => 0,
		"vertexTexCoord" => 1,
		"vertexNormal" => 2,
		"vertexColor" => 3,
		"vertexTangent" => 4,
		"vertexTexCoord2" => 5,
		"vertexBoneIds" => 7,
		"vertexBoneIndices" => 7,
		"vertexBoneWeights" => 8
	];

	/** rlgl's modes, as `rlBegin` accepts them and a run of the batch stores its vertices in: lines, triangles, and quads of four
		vertices each, drawn as two triangles through `quadIndices`. */
	public static inline final LINES = 1;

	public static inline final TRIANGLES = 4;
	public static inline final QUADS = 7;

	/** A run of sprites: quads stored as one record each, drawn as instances (`sprite.vs`). Never rlgl's mode, only a run's. */
	public static inline final SPRITES = 8;

	/** The bytes of a sprite's record: its four corners' x and y, its texture rectangle's u0, v0, u1 and v1 as floats, and its color as four
		bytes. */
	static inline final SPRITE_BYTES = 52;

	/** The bytes of the one record of `constants`. */
	static inline final CONSTANT_BYTES = 120;

	/** Where a matrix attribute's columns are in the one record of `constants`, in floats: each column 0, 0, 0, 1, GL's value for an
		attribute not fed by any buffer. A matrix is a program's instance transforms (`DrawMeshInstanced`), fed only there. */
	static inline final MATRIX_CONSTANT = 14;

	/** The attributes immediate vertices don't include, and where each is in the one record of `constants`, in floats: raylib's batch
		doesn't have them, so a shader reads raylib's defaults, 0. */
	static final CONSTANTS = [
		"vertexTangent" => 0,
		"vertexTexCoord2" => 4,
		"vertexBoneIds" => 6,
		"vertexBoneIndices" => 6,
		"vertexBoneWeights" => 10
	];

	final graphics:IGraphics;
	var data = Bytes.alloc(STRIDE * 6 * 1024);
	var vertices = 0;
	var buffer = 0;
	var capacity = 0;
	// The sprites' records, their count, their stream buffer and its capacity, as the vertices' above.
	var spriteData = Bytes.alloc(SPRITE_BYTES * 1024);
	var sprites = 0;
	var spriteBuffer = 0;
	var spriteCapacity = 0;
	// The quad sprites are instances of: four corner numbers as a vertex buffer, and its six indices; 0 until a sprite is drawn.
	var spriteQuad = 0;
	var spriteIndices = 0;
	// The instanced draws' transforms (storeInstances): a stream buffer for each instanced draw of a frame, the frame's first draw's the
	// first, retained from frame to frame and created again larger when a draw requires more; how many this frame has used.
	final instanceBuffers:Array<InstanceBuffer> = [];
	var instanceBufferCount = 0;
	// A transform's 16 numbers, as storeInstances reads them.
	final instanceNumbers:Array<Float> = [];

	/** Returns the sprite shader (`Defaults.spriteShader`): set by `Sprites.register` as a module adding quads starts, null in an
		application that doesn't add any, which then doesn't link the shader or the sprite path. It doesn't have an initial value, so
		Frame's own start (hxcpp boots the classes in its order) never resets what the module set. */
	public static var spriteShader:Null<Void->helix.services.shaders.Shader>;

	/** Lights a run of immediate vertices drawn through a program (`SceneLights`), set by the first `CreateLight`, null in an
		application that doesn't create any light. Receives the program, the batch's bytes, the run's first vertex, its vertex count and a
		vertex's bytes. It doesn't have an initial value, as `spriteShader` doesn't. */
	public static var lighting:Null<(p:Program, data:Bytes, first:Int, count:Int, stride:Int) -> Void>;

	// The sprite shader's program, created when first drawn through.
	var spriteProgram:Null<Program> = null;
	// A quad's corners as they arrive through `vertex`, retained until the fourth decides whether they are a sprite: how many so far,
	// and each one's texture, position, texture coordinate and color.
	var pending = 0;
	final pendingTexture = [0, 0, 0, 0];
	final pendingX = [0., 0, 0, 0];
	final pendingY = [0., 0, 0, 0];
	final pendingZ = [0., 0, 0, 0];
	final pendingU = [0., 0, 0, 0];
	final pendingV = [0., 0, 0, 0];
	final pendingColor = [0, 0, 0, 0];
	#if js
	// The buffers' floats, written through views rather than Bytes.setFloat; remade when a buffer grows.
	var floats:js.lib.Float32Array;
	var spriteFloats:js.lib.Float32Array;
	#end
	final passes:Array<Pass> = [];
	var pass:Pass;
	// The batch: runs of immediate vertices waiting to be drawn, and the one being added to.
	final batch:Array<Run> = [];

	var open:Null<Run> = null;

	/** raylib's default shader. */
	public final defaultProgram:Program;

	/** The white texture shapes draw with, and a texture without an image reads as. */
	public var white(default, null):Int;

	// The index buffer quads are drawn through, each quad's first, second and third corners then its first, third and fourth; 0 until a
	// quad is drawn. It contains quadCapacity quads, from the batch's first vertex.
	var quadIndices = 0;

	var quadCapacity = 0;

	// One record of zeros, for the attributes in CONSTANTS, read as an instance's so every vertex has it.
	var constants:Int;

	// The buffers replaced while the frame was requested, freed once it is drawn.
	final retired:Array<Int> = [];

	/** The program drawn with outside a material, `BeginShaderMode`'s or the default. */
	public var program:Program;

	/** The matrices drawn with: in 2D the screen's (or `BeginMode2D`'s camera's), in 3D the camera's. */
	public var view:Matrix4;

	public var projection:Matrix4;

	/** Whether the next draws test depth, as rlgl's `rlEnableDepthTest` sets it (`BeginMode3D` does, `EndMode3D` stops it); raylib's
		GL state, retained from frame to frame. */
	public var depthTest = false;

	/** Whether the next draws that test depth write it, rlgl's `rlEnableDepthMask`. */
	public var depthMask = true;

	/** Whether the next triangles' backs (or fronts, with `cullFront`) aren't drawn, rlgl's `rlEnableBackfaceCulling`: on, as raylib
		starts. */
	public var cull = true;

	/** Whether culling discards the fronts rather than the backs, rlgl's `rlSetCullFace`. */
	public var cullFront = false;

	/** Whether the next triangles are drawn as their edges, rlgl's `rlEnableWireMode`. */
	public var wire = false;

	/** Returns the points a run of the batch's triangles is drawn as, in rlgl's point mode (`rlEnablePointMode`): null while it is off.
		`rlEnablePointMode` sets it to `pointsOfRun`, so an application that doesn't draw points doesn't link any of it. It receives the
		run's first vertex, its vertex count and whether they are quads, and returns the first vertex and the count of the points. */
	public var pointRun:Null<(first:Int, count:Int, quads:Bool) -> Array<Int>> = null;

	/** Returns the points a mesh's triangles are drawn as, in rlgl's point mode: null while it is off. `rlEnablePointMode` sets it
		to `pointsOfMesh`. It receives the mesh, its transform and whether it is drawn as instances, and returns the index buffer of the
		points (0 when there isn't one: the vertices in order) and their count. */
	public var pointMesh:Null<(mesh:helix.raylib.Mesh, model:Matrix4, instanced:Bool) -> Array<Int>> = null;

	/** Whether the next draws blend as `blend` specifies, rlgl's `rlEnableColorBlend`; when not, they draw over what is there. */
	public var colorBlend = true;

	/** The screen's top left, in the pixels drawing is in: the visible area's (`helix.services.window.Window.visibleX`), negative where a
		fit grows the design, 0 without one. Render textures start at 0. */
	public var originX = 0.;

	public var originY = 0.;

	/** How many passes have begun, counting each `begin`, `toTarget` and `toScreen`. */
	public var passCount(default, null) = 0;

	/** The rectangle the next draws occupy, rlgl's `rlViewport`: x, y, width and height in framebuffer pixels from the bottom left; null
		for the whole pass, as each pass starts. */
	public var viewport:Null<Array<Int>> = null;

	/** The normal the next immediate vertices include, as raylib's `rlNormal3f` sets it: 0, 0, 0 until it is set. */
	public var nx = 0.;

	public var ny = 0.;
	public var nz = 0.;

	/** The matrix the next immediate vertices are moved by, rlgl's pushed one (`rlPushMatrix`); null when there isn't one. */
	public var transform:Null<Matrix4> = null;

	/** The mode of the draw call rlgl's next vertices join (`RL_LINES`, `RL_TRIANGLES` or `RL_QUADS`), as `rlBegin` sets it; each flush
		starts a new one in `RL_QUADS`, as rlgl's batch does. */
	public var drawMode = QUADS;

	/** The texture id of the draw call rlgl's next vertices join, as `rlSetTexture` and `rlBegin` set it; 0 for the white texture, as
		each flush starts. */
	public var drawTexture = 0;

	// Where a vertex moves under the transform.
	final moved = new helix.math.Vector3();

	/** raylib's `BLEND_ALPHA` as rlgl sets it, `glBlendFunc(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA)`: alpha blended by the same factors as
		the color, so a render texture's alpha becomes alpha * alpha + its own * (1 - alpha). */
	public static final RAYLIB_ALPHA = new Blend(SourceAlpha, OneMinusSourceAlpha);

	/** How the next draws blend, as rlgl's `rlSetBlendMode` last set it. */
	public var blend:Blend = RAYLIB_ALPHA;

	/** The blend mode rlgl's `rlSetBlendMode` last set (`BLEND_*`), `BLEND_ALPHA` as raylib starts. */
	public var blendMode = 0;

	/** The GL factors and equations `BLEND_CUSTOM` and `BLEND_CUSTOM_SEPARATE` blend by, as rlgl stores them: `rlSetBlendFactors`'
		source, destination and equation, then `rlSetBlendFactorsSeparate`'s six; 0 as raylib starts. */
	public final customBlend = [for (_ in 0...9) 0];

	/** Whether `customBlend` changed since `rlSetBlendMode` last set a mode, so setting a custom mode again applies it. */
	public var customBlendChanged = false;

	/** The color channels the next draws write, rlgl's `rlColorMask`: all, as raylib starts. */
	public var colorMask:ColorChannels = All;

	/** The rectangle the next draws are clipped to, `BeginScissorMode`'s: x, y, width and height in the pass's pixels from its top left;
		null when there isn't one. */
	public var scissor:Null<Array<Float>> = null;

	/** What executes each frame as the screen's pass ends, before the frame is presented, in the order added: what reads the frame back,
		as the screenshots do once an application requests one (`Runtime.screenshots`). An application that doesn't request any doesn't
		link any. */
	public final ended:Array<() -> Void> = [];

	/** Leads the screen's pass into the fit's render target and adds the pass copying it to the screen (`FrameFit`): set by the first
		`SetScreenFit`, null before, so an application that doesn't set a fit doesn't link any of it. Executes as the frame's passes are
		drawn, and part way through a frame when the screen is read. */
	public var fitScreen:Null<() -> Void> = null;

	/** What executes each frame before its passes are drawn, in the order added: what the passes read and only an application requesting
		it writes, as the bone palette once an application poses a model (`Skinning`). */
	public final drawing:Array<() -> Void> = [];

	/** Draws a mesh `UpdateModelAnimation` posed, skinned: set by the first call (`Skinning`), null before, so an application without
		one doesn't link any of it. Receives the mesh, the shader, the material, the transform, the diffuse color, and the instances'
		buffer and count; returns false for a draw it declines, to be drawn as it is. */
	public var skinned:Null<(mesh:helix.raylib.Mesh, shader:helix.raylib.Shader, material:helix.raylib.Material, model:Matrix4, diffuse:Array<Float>,
			instances:Int, instanceCount:Int) -> Bool> = null;

	/** Creates the frame, with raylib's default shader and the white texture.

		@param graphics  The graphics. */
	public function new(graphics:IGraphics) {
		this.graphics = graphics;
		defaultProgram = new Program(graphics, Defaults.shader());
		program = defaultProgram;
		#if js
		floats = new js.lib.Float32Array(data.getData());
		spriteFloats = new js.lib.Float32Array(spriteData.getData());
		#end
		makeOwn();
		view = new Matrix4();
		projection = new Matrix4();
		pass = {
			target: 0,
			clear: 0xff000000,
			width: 1,
			height: 1,
			draws: [],
			updates: []
		};
		reset();
	}

	/** Starts the frame's drawing on the screen, at its size now. Render textures drawn into before it, as raylib allows, are retained.

		@param width  The screen's width, in the pixels drawing is in.
		@param height  The screen's height.
		@param originX  Optional. The screen's left edge, in the same pixels. Defaults to 0.
		@param originY  Optional. Its top edge. Defaults to 0. */
	public function begin(width:Float, height:Float, originX = 0., originY = 0.):Void {
		flush();
		var screen = passes[passes.length - 1];
		screen.width = width;
		screen.height = height;
		this.originX = originX;
		this.originY = originY;
		pass = screen;
		viewport = null;
		passCount++;
		program = defaultProgram;
		screen2D();
	}

	// The snapshots of the frame's draws' blocks, one a draw, retained from frame to frame so a draw doesn't allocate anything once a
	// frame's worth exist: each is reused after the frame is drawn.
	final snapshots:Array<helix.services.shaders.ShaderSnapshot> = [];
	var snapshotCount = 0;

	// After a frame is drawn: the recorded draws discarded, the screen's pass alone.
	function reset():Void {
		instanceBufferCount = 0;
		snapshotCount = 0;
		drawCount = 0;
		intCount = 0;
		var screen = passes.length > 0 ? passes[passes.length - 1] : null;
		passes.resize(0);
		vertices = 0;
		sprites = 0;
		pending = 0;
		pass = {
			target: 0,
			clear: 0xff000000,
			width: screen == null ? 1 : screen.width,
			height: screen == null ? 1 : screen.height,
			draws: [],
			updates: []
		};
		passes.push(pass);
		batch.resize(0);
		open = null;
		viewport = null;
		passCount++;
		program = defaultProgram;
		screen2D();
	}

	/** Returns a draw of a render target's whole texture into a rectangle of a pass, its texels as they are: an immediate quad through
		the default program, without blending, depth or culling, written after the batch's vertices.

		@param texture  The render target's texture.
		@param x  The rectangle's left edge, in the pass's pixels.
		@param y  Its top edge.
		@param width  Its width.
		@param height  Its height.
		@param passWidth  The pass's width.
		@param passHeight  The pass's height.
		@return  The draw, for the pass's draws. */
	public function copyDraw(texture:Int, x:Float, y:Float, width:Float, height:Float, passWidth:Float, passHeight:Float):Draw {
		vertices = (vertices + 3) & ~3;
		var first = vertices;
		for (c in 0...4) {
			var right = c >= 2, bottom = c == 1 || c == 2;
			var at = room();
			put(at, right ? x + width : x);
			put(at + 4, bottom ? y + height : y);
			put(at + 8, 0);
			put(at + 12, right ? 1 : 0);
			put(at + 16, bottom ? 1 : 0);
			put(at + 20, 0);
			put(at + 24, 0);
			put(at + 28, 1);
			data.fill(at + 32, 4, 255);
			vertices++;
		}
		var program = this.program,
			view = this.view,
			projection = this.projection,
			meshView = this.meshView,
			meshProjection = this.meshProjection;
		var colorBlend = this.colorBlend,
			colorMask = this.colorMask,
			depthTest = this.depthTest,
			cull = this.cull,
			scissor = this.scissor,
			viewport = this.viewport;
		this.program = defaultProgram;
		this.view = new Matrix4();
		this.projection = Matrix4.fromOrthographic(0, passWidth, passHeight, 0, 0, 1);
		this.meshView = this.meshProjection = null;
		this.colorBlend = this.depthTest = this.cull = false;
		this.colorMask = All;
		this.scissor = null;
		this.viewport = null;
		var copy = immediate(texture, Triangles, Std.int(first / 4) * 6, true);
		copy.count = 6;
		this.program = program;
		this.view = view;
		this.projection = projection;
		this.meshView = meshView;
		this.meshProjection = meshProjection;
		this.colorBlend = colorBlend;
		this.colorMask = colorMask;
		this.depthTest = depthTest;
		this.cull = cull;
		this.scissor = scissor;
		this.viewport = viewport;
		return copy;
	}

	/** Gets the current pass's size. */
	public var width(get, never):Float;

	function get_width():Float
		return pass.width;

	public var height(get, never):Float;

	function get_height():Float
		return pass.height;

	/** Gets whether the current pass draws into a render target rather than the screen. */
	public var inTarget(get, never):Bool;

	function get_inTarget():Bool
		return pass.target != 0;

	/** Sets the matrices to 2D over the current pass: pixels from its top left (the screen's from `originX` and `originY`), the batch
		flushed first. */
	public function screen2D():Void {
		flush();
		view = new Matrix4();
		var x = pass.target == 0 ? originX : 0,
			y = pass.target == 0 ? originY : 0;
		projection = Matrix4.fromOrthographic(x, x + pass.width, y + pass.height, y, 0, 1);
	}

	/** Starts drawing into a render target, as its own pass, until `toScreen`: over what it contains, as raylib's render textures retain
		it, unless `clear` clears it.

		@param target  The render target's handle.
		@param width  Its width.
		@param height  Its height. */
	public function toTarget(target:Int, width:Int, height:Int):Void {
		flush();
		pass = {
			target: target,
			clear: null,
			width: width,
			height: height,
			draws: [],
			updates: []
		};
		passes.insert(passes.length - 1, pass);
		viewport = null;
		passCount++;
		screen2D();
	}

	/** Begins a shadow pass, depth alone into a layer of a shadow map: set by the first `BeginShadowMode` (`Shadows`), null in an
		application that doesn't cast any shadow, so it doesn't link any of it. Receives the pass's target, -2 less its number
		(`addShadowPass`). It doesn't have an initial value, as `spriteShader` doesn't. */
	public static var beginShadow:Null<Int->Void>;

	/** Adds a pass drawing depth alone (`beginShadow`), after the render texture passes begun so far and before the screen's; the draws
		continue into the pass they were in.

		@param number  The pass's number, from 0, which `beginShadow` receives.
		@param size  Its width and height, in texels.
		@return  The pass, for `drawInto`. */
	public function addShadowPass(number:Int, size:Int):Any {
		var shadow:Pass = {
			target: -2 - number,
			clear: null,
			width: size,
			height: size,
			draws: [],
			updates: []
		};
		passes.insert(passes.length - 1, shadow);
		return shadow;
	}

	/** Directs the next draws into a pass, one `addShadowPass` returned or `currentPass` read, without flushing the batch.

		@param target  The pass. */
	public function drawInto(target:Any):Void
		pass = target;

	/** Gets the pass the draws are directed into now, for `drawInto`. */
	public var currentPass(get, never):Any;

	function get_currentPass():Any
		return pass;

	/** Returns to drawing on the screen. */
	public function toScreen():Void {
		flush();
		pass = passes[passes.length - 1];
		viewport = null;
		passCount++;
		screen2D();
	}

	/** Clears the current pass to a color, dropping what was drawn into it; the batch, not drawn yet, is drawn after, as in rlgl.

		@param color  0xAARRGGBB. */
	public function clear(color:Int):Void {
		pass.clear = color;
		pass.draws.resize(0);
	}

	/** Replaces a rectangle of a texture on the GPU in the frame's order, as rlgl's `rlUpdateTexture` does at once: in a render
		texture's pass, between its draws so far and those after (and the batch waiting); drawing on the screen, after the render texture
		passes so far and before those begun later. The screen's draws all observe it, as rlgl's batch drawn after it does.

		@param texture  The texture's GPU handle.
		@param x  The rectangle's left edge, in texels.
		@param y  Its top edge.
		@param width  Its width.
		@param height  Its height.
		@param rgba  Its texels, 8-bit RGBA, rows top first. */
	public function updateTexture(texture:Int, x:Int, y:Int, width:Int, height:Int, rgba:Bytes):Void {
		var update:Update = {
			texture: texture,
			x: x,
			y: y,
			width: width,
			height: height,
			rgba: rgba
		};
		if (pass.target != 0) {
			if (pass.draws.length == 0) {
				pass.updates.push(update);
				return;
			}
			// Drawn into already: those draws retain the old texels, and the pass proceeds after the update, retaining what they drew.
			// The batch waiting moves on with it, as rlgl's draws after the update.
			var next:Pass = {
				target: pass.target,
				clear: null,
				width: pass.width,
				height: pass.height,
				draws: [],
				updates: [update]
			};
			passes.insert(passes.indexOf(pass) + 1, next);
			pass = next;
			return;
		}
		var last = passes.length > 1 ? passes[passes.length - 2] : null;
		if (last != null && last.target == -1)
			last.updates.push(update);
		else
			passes.insert(passes.length - 1, {
				target: -1,
				clear: 0,
				width: 0,
				height: 0,
				draws: [],
				updates: [update]
			});
	}

	/** Returns whether a texture is updated in this frame's passes (`updateTexture`), not yet drawn.

		@param texture  The texture's GPU handle.
		@return  True when an update of it waits. */
	public function isUpdating(texture:Int):Bool {
		for (p in passes)
			for (u in p.updates)
				if (u.texture == texture)
					return true;
		return false;
	}

	/** Calls a function once the frame is drawn (`draw`), after its passes.

		@param call  The function. */
	public function afterDraw(call:() -> Void):Void {
		drawn.push(call);
	}

	// What waits for the frame to be drawn.
	final drawn:Array<() -> Void> = [];

	/** Frees what a draw may read: once the frame is drawn when draws wait in it (a mesh's, or the batch's), and at once otherwise, as
		raylib's unload is safe once the draw call returns.

		@param free  The function that frees it. */
	public function freeAfterDraws(free:() -> Void):Void {
		if (drawCount > 0 || vertices > 0 || sprites > 0)
			drawn.push(free);
		else
			free();
	}

	/** Draws the batch, rlgl's `rlDrawRenderBatchActive`: its runs into the pass, each through the current program, matrices and state
		(in wire mode, its triangles as their edges, those culling leaves; in point mode, their corners). */
	public function flush():Void {
		drawMode = QUADS;
		drawTexture = 0;
		// A quad left short of its corners isn't drawn, as rlgl's batch omits one.
		pending = 0;
		if (eyes != null)
			eyes(() -> drawBatch(), false);
		else if (batch.length > 0)
			drawBatch();
		batch.resize(0);
		open = null;
	}

	/** Draws what is added once for each eye, as rlgl's stereo rendering does: null while it is off, set by `rlEnableStereoRender`
		(`Stereo`), so an application not drawing in stereo doesn't link any of it. It receives what adds the draws, called once an eye,
		and whether they are a mesh's (raylib's `DrawMesh` moves only its mvp to each eye, through `meshView` and `meshProjection`). */
	public var eyes:Null<(add:() -> Void, mesh:Bool)->Void> = null;

	/** The view a mesh's mvp is computed with in place of `view`, an eye's in stereo; null otherwise. */
	public var meshView:Null<Matrix4> = null;

	/** The projection a mesh's mvp is computed with in place of `projection`, an eye's in stereo; null otherwise. */
	public var meshProjection:Null<Matrix4> = null;

	// The batch's runs as draws in the pass, through the current program, matrices and state.
	function drawBatch():Void {
		var m = wire && cull ? Matrix4.compose(view, projection, viewProjection) : null;
		for (run in batch) {
			if (run.mode == SPRITES) {
				if (run.count == 0)
					continue;
				// Wire and point modes read vertices: the sprites' written out as quads, drawn as a run of them.
				if (pointRun == null && !wire) {
					pass.draws.push(spriteDraw(run.texture, run.first, run.count));
					continue;
				}
				run = expand(run);
			}
			var quads = run.mode == QUADS, lines = run.mode == LINES;
			// A quad's vertices are drawn once all four are in.
			var count = quads ? run.count - run.count % 4 : run.count;
			if (count == 0)
				continue;
			if (lighting != null)
				lighting(program, data, run.first, count, STRIDE);
			// GL's point mode: each triangle's corners, as points.
			if (pointRun != null && !lines) {
				var points = pointRun(run.first, count, quads);
				var d = immediate(run.texture, Points, points[0], false);
				d.count = points[1];
				pass.draws.push(d);
				continue;
			}
			if (quads && !wire) {
				var d = immediate(run.texture, Triangles, Std.int(run.first / 4) * 6, true);
				d.count = Std.int(count / 4) * 6;
				pass.draws.push(d);
				continue;
			}
			if (!wire || lines) {
				var d = immediate(run.texture, lines ? Lines : Triangles, run.first, false);
				d.count = count;
				pass.draws.push(d);
				continue;
			}
			// GL's line mode: each triangle's edges, written after the batch's vertices, unless culling discards it.
			var d = immediate(run.texture, Lines, vertices, false);
			for (k in 0...Std.int(corners(count, quads) / 3)) {
				var a = corner(run.first, quads, k * 3) * STRIDE,
					b = corner(run.first, quads, k * 3 + 1) * STRIDE,
					c = corner(run.first, quads, k * 3 + 2) * STRIDE;
				if (m != null
					&& culled(m, data.getFloat(a), data.getFloat(a + 4), data.getFloat(a + 8), data.getFloat(b), data.getFloat(b + 4), data.getFloat(b + 8),
						data.getFloat(c), data.getFloat(c + 4), data.getFloat(c + 8)))
					continue;
				copyVertex(a);
				copyVertex(b);
				copyVertex(b);
				copyVertex(c);
				copyVertex(c);
				copyVertex(a);
				d.count += 6;
			}
			pass.draws.push(d);
		}
	}

	// The corners of a run's triangles: each quad's two triangles have six.
	static inline function corners(count:Int, quads:Bool):Int
		return quads ? Std.int(count / 4) * 6 : count;

	// The vertex at a corner of a run's triangles: a quad's first, second and third corners, then its first, third and fourth.
	static inline function corner(first:Int, quads:Bool, k:Int):Int {
		if (!quads)
			return first + k;
		var j = k % 6;
		return first + Std.int(k / 6) * 4 + (j < 3 ? j : j == 3 ? 0 : j - 1);
	}

	// The quads' index buffer, created to contain the quads up to a vertex, the batch's vertices all at most.
	function quadIndexBuffer(end:Int):Int {
		var needed = Std.int((end + 3) / 4);
		if (needed <= quadCapacity)
			return quadIndices;
		if (quadIndices != 0)
			retire(quadIndices);
		quadCapacity = Std.int(Math.max(needed, data.length / STRIDE / 4));
		var bytes = Bytes.alloc(quadCapacity * 24);
		for (q in 0...quadCapacity) {
			var at = q * 24, v = q * 4;
			bytes.setInt32(at, v);
			bytes.setInt32(at + 4, v + 1);
			bytes.setInt32(at + 8, v + 2);
			bytes.setInt32(at + 12, v);
			bytes.setInt32(at + 16, v + 2);
			bytes.setInt32(at + 20, v + 3);
		}
		quadIndices = graphics.createStaticBuffer(bytes, bytes.length, true);
		return quadIndices;
	}

	// A sprite run's records written out as a run of quads after the batch's vertices, for the modes that read vertices.
	function expand(run:Run):Run {
		vertices = (vertices + 3) & ~3;
		var quads:Run = {
			texture: run.texture,
			mode: QUADS,
			first: vertices,
			count: run.count * 4
		};
		for (i in run.first...run.first + run.count) {
			var at = i * SPRITE_BYTES;
			var u0 = spriteData.getFloat(at + 32),
				v0 = spriteData.getFloat(at + 36),
				u1 = spriteData.getFloat(at + 40),
				v1 = spriteData.getFloat(at + 44);
			var r = spriteData.get(at + 48),
				g = spriteData.get(at + 49),
				b = spriteData.get(at + 50),
				a = spriteData.get(at + 51);
			for (c in 0...4)
				addVertex(run.texture, QUADS, spriteData.getFloat(at + c * 8), spriteData.getFloat(at + c * 8 + 4), 0,
					c < 2 ? u0 : u1, c == 0 || c == 3 ? v0 : v1, r, g, b, a);
		}
		return quads;
	}

	// A draw of a run of sprites, instances of the one quad through the sprite program, with the current matrices and state.
	function spriteDraw(texture:Int, first:Int, count:Int):Draw {
		var p = spriteProgram;
		if (p == null)
			p = spriteProgram = new Program(graphics, spriteShader());
		if (spriteQuad == 0) {
			var corners = Bytes.alloc(16);
			for (c in 0...4)
				corners.setFloat(c * 4, c);
			spriteQuad = graphics.createStaticBuffer(corners, 16, false);
			var indices = Bytes.alloc(24);
			for (k => i in [0, 1, 2, 0, 2, 3])
				indices.setInt32(k * 4, i);
			spriteIndices = graphics.createStaticBuffer(indices, 24, true);
		}
		var state = states();
		var pipeline = p.pipeline('s$state', () -> graphics.createPipeline({
			shader: p.handle,
			buffers: [
				{stride: 4, instanced: false, attributes: [{slot: 0, format: Float1, offset: 0}]},
				{
					stride: SPRITE_BYTES,
					instanced: true,
					attributes: [
						{slot: 1, format: Float4, offset: 0},
						{slot: 2, format: Float4, offset: 16},
						{slot: 3, format: Float4, offset: 32},
						{slot: 4, format: UByte4Norm, offset: 48}
					]
				}
			],
			primitive: Triangles,
			indexed: true,
			blend: colorBlend ? blend : Blend.OPAQUE,
			colorWrite: colorMask,
			depthTest: depthTest ? LessEqual : Off,
			depthWrite: depthTest && depthMask,
			cull: cullFace(),
			clockwise: false,
			depthOnly: false,
			flip: ClipScale,
			flipBlockSlot: p.flipSlot,
			flipOffset: p.flipOffset
		}));
		var textures = p.bindTextures([]);
		if (p.texture0 >= 0)
			textures[p.texture0] = texture;
		return {
			pipeline: pipeline,
			buffers: null,
			sprite: true,
			indices: spriteIndices,
			first: 0,
			count: 6,
			texture: texture,
			primitive: Triangles,
			scissor: scissor,
			viewport: viewport,
			textures: textures,
			cubes: p.cubes,
			uniforms: values(p, new Matrix4(), [1, 1, 1, 1]),
			instances: count,
			firstInstance: first
		};
	}

	/** Adds a draw of instances of one quad through a program of its own (the Particles extra's 3D emitters), after the batch, which is
		flushed first: the quad's two triangles, its corners 0, 1, 2 then 0, 2, 3, numbered 0 to 3 in its first buffer, drawn once an
		instance with the current matrices and state. Through `eyes` while they're on, as a mesh is: once an eye in stereo, and not drawn
		in a shadow pass, as the quads don't cast a shadow.

		@param p  The program.
		@param layout  Its buffers' layouts, the corner numbers' first: one float each, not instanced.
		@param buffers  The buffers, in the layout's order, read when the frame is drawn; the first is set here to the quad's corners.
		@param instanceCount  How many instances.
		@param textures  The texture at each of the program's slots, a GPU handle, 0 when there isn't one. Copied.
		@param model  The model's matrix.
		@param diffuse  The diffuse color, 0 to 1 each. */
	public function quads(p:Program, layout:Array<helix.platform.VertexBuffer>, buffers:Array<Int>, instanceCount:Int, textures:Array<Int>, model:Matrix4,
			diffuse:Array<Float>):Void {
		flush();
		if (spriteQuad == 0) {
			var corners = Bytes.alloc(16);
			for (c in 0...4)
				corners.setFloat(c * 4, c);
			spriteQuad = graphics.createStaticBuffer(corners, 16, false);
			var indices = Bytes.alloc(24);
			for (k => i in [0, 1, 2, 0, 2, 3])
				indices.setInt32(k * 4, i);
			spriteIndices = graphics.createStaticBuffer(indices, 24, true);
		}
		buffers[0] = spriteQuad;
		var state = states();
		var pipeline = p.cached(state);
		if (pipeline == -1)
			pipeline = p.pipeline(state, () -> graphics.createPipeline({
				shader: p.handle,
				buffers: layout,
				primitive: Triangles,
				indexed: true,
				blend: colorBlend ? blend : Blend.OPAQUE,
				colorWrite: colorMask,
				depthTest: depthTest ? LessEqual : Off,
				depthWrite: depthTest && depthMask,
				cull: cullFace(),
				clockwise: false,
				depthOnly: false,
				flip: ClipScale,
				flipBlockSlot: p.flipSlot,
				flipOffset: p.flipOffset
			}));
		var bound = ints();
		for (t in textures)
			bound.push(t);
		if (eyes != null)
			quadsEyes(pipeline, buffers, bound, p, model, diffuse, instanceCount);
		else
			addMesh(pipeline, buffers, spriteIndices, 6, Triangles, bound, p, model, diffuse, instanceCount);
	}

	// A draw of quads once for each eye, as a mesh's (meshEyes); not drawn in a shadow pass, as the quads don't cast a shadow.
	function quadsEyes(pipeline:Int, buffers:Array<Int>, bound:Array<Int>, p:Program, model:Matrix4, diffuse:Array<Float>, instanceCount:Int):Void
		eyes(() -> if (pass.target > -2) addMesh(pipeline, buffers, spriteIndices, 6, Triangles, bound, p, model, diffuse, instanceCount), true);

	// The frame's own GPU things: the white texture and the constants' record (an identity matrix for the attributes that aren't fed
	// by any buffer).
	function makeOwn():Void {
		var texel = Bytes.alloc(4);
		texel.fill(0, 4, 255);
		white = graphics.createTexture(1, 1, [texel]);
		var record = Bytes.alloc(CONSTANT_BYTES);
		record.fill(0, CONSTANT_BYTES, 0);
		for (column in 0...4)
			record.setFloat((MATRIX_CONSTANT + column * 4 + 3) * 4, 1);
		constants = graphics.createStaticBuffer(record, CONSTANT_BYTES, false);
	}

	/** Creates the frame's own GPU things again after the GPU's context was lost and restored (`Event.GraphicsRestored`): the white
		texture and the constants, lost with the context; the quads' indices, created again when next required. The vertex buffer, the
		programs and the pipelines retain their handles, recreated by the platform. */
	public function graphicsRestored():Void {
		makeOwn();
		quadIndices = 0;
		quadCapacity = 0;
		spriteQuad = spriteIndices = 0;
	}

	/** Flushes the batch, as a change rlgl flushes for does: `flush`. */
	public inline function cut():Void {
		flush();
	}

	/** Adds an immediate vertex.

		@param texture  The texture.
		@param mode  What it produces, with the vertices before it in its run: `LINES`, `TRIANGLES` or `QUADS`.
		@param x  Position.
		@param y  Position.
		@param z  Position.
		@param u  Texture coordinate.
		@param v  Texture coordinate.
		@param color  Its color. */
	public function vertex(texture:Int, mode:Int, x:Float, y:Float, z:Float, u:Float, v:Float, color:helix.raylib.Color):Void {
		if (transform != null) {
			transform.transformPoint(x, y, z, moved);
			x = moved.x;
			y = moved.y;
			z = moved.z;
		}
		if (mode == QUADS && program == defaultProgram && spriteShader != null) {
			// A quad's corners wait for the fourth: a sprite when all four are one texture and color, flat, and read the texture's rectangle
			// corner by corner as a sprite's rectangle; otherwise the four vertices they always were.
			var i = pending++;
			pendingTexture[i] = texture;
			pendingX[i] = x;
			pendingY[i] = y;
			pendingZ[i] = z;
			pendingU[i] = u;
			pendingV[i] = v;
			pendingColor[i] = color.r | color.g << 8 | color.b << 16 | color.a << 24;
			if (pending < 4)
				return;
			pending = 0;
			if (isSprite()) {
				sprite(texture, pendingU[0], pendingV[0], pendingU[2], pendingV[2], color.r, color.g, color.b, color.a);
				return;
			}
			for (c in 0...4) {
				var packed = pendingColor[c];
				addVertex(pendingTexture[c], QUADS, pendingX[c], pendingY[c], pendingZ[c], pendingU[c], pendingV[c], packed & 255, packed >> 8 & 255,
					packed >> 16 & 255, packed >>> 24);
			}
			return;
		}
		addVertex(texture, mode, x, y, z, u, v, color.r, color.g, color.b, color.a);
	}

	/** Adds a quad of one texture, one color and a rectangle of the texture, its corners in rlgl's order (`DrawTexturePro`'s): a sprite
		record when it draws as one (the default shader, flat under the transform pushed, the sprite shader set), else its four vertices.
		What `vertex` decides from four calls, decided at once.

		@param texture  The texture.
		@param ax  The first corner.
		@param ay  The first corner.
		@param bx  The second.
		@param by  The second.
		@param cx  The third.
		@param cy  The third.
		@param ex  The fourth.
		@param ey  The fourth.
		@param u0  The rectangle's left, at the first and second corners.
		@param v0  Its top, at the first and fourth.
		@param u1  Its right, at the third and fourth.
		@param v1  Its bottom, at the second and third.
		@param color  Its color. */
	public function quad(texture:Int, ax:Float, ay:Float, bx:Float, by:Float, cx:Float, cy:Float, ex:Float, ey:Float, u0:Float, v0:Float, u1:Float, v1:Float,
			color:helix.raylib.Color):Void {
		if (transform != null || program != defaultProgram || spriteShader == null) {
			vertex(texture, QUADS, ax, ay, 0, u0, v0, color);
			vertex(texture, QUADS, bx, by, 0, u0, v1, color);
			vertex(texture, QUADS, cx, cy, 0, u1, v1, color);
			vertex(texture, QUADS, ex, ey, 0, u1, v0, color);
			return;
		}
		var at = spriteRoom(texture);
		putSprite(at, ax);
		putSprite(at + 4, ay);
		putSprite(at + 8, bx);
		putSprite(at + 12, by);
		putSprite(at + 16, cx);
		putSprite(at + 20, cy);
		putSprite(at + 24, ex);
		putSprite(at + 28, ey);
		putSprite(at + 32, u0);
		putSprite(at + 36, v0);
		putSprite(at + 40, u1);
		putSprite(at + 44, v1);
		putSpriteByte(at + 48, color.r);
		putSpriteByte(at + 49, color.g);
		putSpriteByte(at + 50, color.b);
		putSpriteByte(at + 51, color.a);
	}

	// Whether the four corners waiting form a sprite: one texture, one color, z 0, and texture coordinates u0, v0, then u0, v1, then u1,
	// v1, then u1, v0.
	function isSprite():Bool {
		return pendingTexture[1] == pendingTexture[0]
			&& pendingTexture[2] == pendingTexture[0]
			&& pendingTexture[3] == pendingTexture[0]
			&& pendingColor[1] == pendingColor[0]
			&& pendingColor[2] == pendingColor[0]
			&& pendingColor[3] == pendingColor[0]
			&& pendingZ[0] == 0
			&& pendingZ[1] == 0
			&& pendingZ[2] == 0
			&& pendingZ[3] == 0
			&& pendingU[1] == pendingU[0]
			&& pendingV[2] == pendingV[1]
			&& pendingU[3] == pendingU[2]
			&& pendingV[3] == pendingV[0];
	}

	// Where the next sprite's record is placed, in a run of sprites of its texture, the buffer grown to contain it.
	function spriteRoom(texture:Int):Int {
		if (open == null || open.texture != texture || open.mode != SPRITES) {
			open = {
				texture: texture,
				mode: SPRITES,
				first: sprites,
				count: 0
			};
			batch.push(open);
		}
		open.count++;
		var at = sprites++ * SPRITE_BYTES;
		if (at + SPRITE_BYTES > spriteData.length) {
			var grown = Bytes.alloc(spriteData.length * 2);
			grown.blit(0, spriteData, 0, at);
			spriteData = grown;
			#if js
			spriteFloats = new js.lib.Float32Array(spriteData.getData());
			#end
		}
		return at;
	}

	// Adds a sprite from the corners waiting: its record, in a run of sprites of its texture.
	function sprite(texture:Int, u0:Float, v0:Float, u1:Float, v1:Float, r:Int, g:Int, b:Int, a:Int):Void {
		var at = spriteRoom(texture);
		for (c in 0...4) {
			putSprite(at + c * 8, pendingX[c]);
			putSprite(at + c * 8 + 4, pendingY[c]);
		}
		putSprite(at + 32, u0);
		putSprite(at + 36, v0);
		putSprite(at + 40, u1);
		putSprite(at + 44, v1);
		putSpriteByte(at + 48, r);
		putSpriteByte(at + 49, g);
		putSpriteByte(at + 50, b);
		putSpriteByte(at + 51, a);
	}

	// Writes a float into the sprites' buffer.
	inline function putSprite(at:Int, value:Float):Void {
		#if cpp
		untyped __global__.__hxcpp_memory_set_float(spriteData.getData(), at, value);
		#elseif js
		spriteFloats[at >> 2] = value;
		#else
		spriteData.setFloat(at, value);
		#end
	}

	// Writes a byte into the sprites' buffer.
	inline function putSpriteByte(at:Int, value:Int):Void {
		#if cpp
		untyped __global__.__hxcpp_memory_set_byte(spriteData.getData(), at, value);
		#else
		spriteData.set(at, value);
		#end
	}

	// Adds an immediate vertex to the run of its texture and mode, starting one when the open run is another's.
	function addVertex(texture:Int, mode:Int, x:Float, y:Float, z:Float, u:Float, v:Float, r:Int, g:Int, b:Int, a:Int):Void {
		if (open == null || open.texture != texture || open.mode != mode) {
			// A run of quads starts at a multiple of four, where the quads' indices for it start.
			if (mode == QUADS)
				vertices = (vertices + 3) & ~3;
			open = {
				texture: texture,
				mode: mode,
				first: vertices,
				count: 0
			};
			batch.push(open);
		}
		open.count++;
		var at = room();
		put(at, x);
		put(at + 4, y);
		put(at + 8, z);
		put(at + 12, u);
		put(at + 16, v);
		put(at + 20, nx);
		put(at + 24, ny);
		put(at + 28, nz);
		data.set(at + 32, r);
		data.set(at + 33, g);
		data.set(at + 34, b);
		data.set(at + 35, a);
		vertices++;
	}

	// Writes a float into the buffer where room reserved space for it: natively without Bytes.setFloat's bounds check and call, in a
	// page through the buffer's float view.
	inline function put(at:Int, value:Float):Void {
		#if cpp
		untyped __global__.__hxcpp_memory_set_float(data.getData(), at, value);
		#elseif js
		floats[at >> 2] = value;
		#else
		data.setFloat(at, value);
		#end
	}

	/** Removes the last vertices added, a shape left short of its corners.

		@param count  How many, at most those of the run being added to. */
	public function dropVertices(count:Int):Void {
		// The corners still waiting first, then the open run's: a run of sprites by whole sprites.
		var waiting = count < pending ? count : pending;
		pending -= waiting;
		count -= waiting;
		if (count <= 0 || open == null)
			return;
		if (open.mode == SPRITES) {
			var n = Std.int(count / 4);
			if (n > open.count)
				n = open.count;
			open.count -= n;
			sprites -= n;
			return;
		}
		var n = count < open.count ? count : open.count;
		open.count -= n;
		vertices -= n;
	}

	// Where the next vertex is placed in the buffer, grown to contain it.
	function room():Int {
		var at = vertices * STRIDE;
		if (at + STRIDE > data.length) {
			var grown = Bytes.alloc(data.length * 2);
			grown.blit(0, data, 0, at);
			data = grown;
			#if js
			floats = new js.lib.Float32Array(data.getData());
			#end
		}
		return at;
	}

	// Adds a copy of the vertex at a byte offset in the buffer.
	function copyVertex(from:Int):Void {
		var at = room();
		data.blit(at, data, from, STRIDE);
		vertices++;
	}

	/** Returns the points a run of the batch's triangles is drawn as in point mode, `pointRun` while it is on: each whole triangle's
		corners, in order (a quad's two triangles', six); with culling, those of the triangles it leaves. Those not in the run in order are
		copied after the batch's vertices, as GL culls the triangles whose corners it draws.

		@param first  The run's first vertex.
		@param count  Its vertex count.
		@param quads  Whether its vertices are quads.
		@return  The first vertex of the points and their count. */
	public function pointsOfRun(first:Int, count:Int, quads:Bool):Array<Int> {
		if (!cull && !quads)
			return [first, count - count % 3];
		var m = cull ? Matrix4.compose(view, projection, viewProjection) : null,
			from = vertices;
		for (k in 0...Std.int(corners(count, quads) / 3)) {
			var a = corner(first, quads, k * 3) * STRIDE,
				b = corner(first, quads, k * 3 + 1) * STRIDE,
				c = corner(first, quads, k * 3 + 2) * STRIDE;
			if (m != null
				&& culled(m, data.getFloat(a), data.getFloat(a + 4), data.getFloat(a + 8), data.getFloat(b), data.getFloat(b + 4), data.getFloat(b + 8),
					data.getFloat(c), data.getFloat(c + 4), data.getFloat(c + 8)))
				continue;
			copyVertex(a);
			copyVertex(b);
			copyVertex(c);
		}
		return [from, vertices - from];
	}

	/** Returns the points a mesh's triangles are drawn as in point mode, `pointMesh` while it is on: each index of its triangles, or
		each vertex of its whole triangles when it doesn't have indices, as GL draws them; with culling, the corners of the triangles it
		retains, from an index buffer created for the frame.

		Instances are drawn whole, culling not determined for them, as in wire mode.
		@param mesh  The mesh, uploaded.
		@param model  Its transform.
		@param instanced  Whether it is drawn as instances.
		@return  The index buffer of the points (0 when there isn't one) and their count. */
	public function pointsOfMesh(mesh:helix.raylib.Mesh, model:Matrix4, instanced:Bool):Array<Int> {
		var indices = mesh.indices;
		if (!cull || instanced)
			return indices != null ? [mesh.gpu.indexBuffer, mesh.triangleCount * 3] : [0, mesh.vertexCount - mesh.vertexCount % 3];
		var m = Matrix4.compose(Matrix4.compose(model, view, viewProjection), projection, viewProjection);
		var p = mesh.animVertices != null ? mesh.animVertices : mesh.vertices, corners = [];
		for (k in 0...(indices != null ? mesh.triangleCount : Std.int(mesh.vertexCount / 3))) {
			var a = indices == null ? k * 3 : indices[k * 3],
				b = indices == null ? k * 3 + 1 : indices[k * 3 + 1],
				c = indices == null ? k * 3 + 2 : indices[k * 3 + 2];
			if (!culled(m, p[a * 3], p[a * 3 + 1], p[a * 3 + 2], p[b * 3], p[b * 3 + 1], p[b * 3 + 2], p[c * 3], p[c * 3 + 1], p[c * 3 + 2]))
				for (i in [a, b, c])
					corners.push(i);
		}
		if (corners.length == 0)
			return [0, 0];
		var bytes = Bytes.alloc(corners.length * 4);
		for (i => index in corners)
			bytes.setInt32(i * 4, index);
		var buffer = graphics.createStaticBuffer(bytes, bytes.length, true);
		retire(buffer);
		return [buffer, corners.length];
	}

	// A draw of immediate vertices from first, through the current program, matrices and state; indexed, of quads through the quads'
	// indices, first and the count then being indices.
	function immediate(texture:Int, primitive:Primitive, first:Int, indexed:Bool):Draw {
		var p = program, state = states();
		var key = 'i${indexed ? "x" : ""}${(primitive : Int)}$state';
		var pipeline = p.pipeline(key, () -> graphics.createPipeline({
			shader: p.handle,
			buffers: [
				{
					stride: STRIDE,
					instanced: false,
					attributes: [
						for (i => name in p.attributes)
							if (OFFSETS.exists(name)) {slot: i, format: FORMATS.get(name), offset: OFFSETS.get(name)}
					]
				},
				{
					stride: CONSTANT_BYTES,
					instanced: true,
					attributes: constantAttributes(p.attributes)
				}
			],
			primitive: primitive,
			indexed: indexed,
			blend: colorBlend ? blend : Blend.OPAQUE,
			colorWrite: colorMask,
			depthTest: depthTest ? LessEqual : Off,
			depthWrite: depthTest && depthMask,
			cull: cullFace(),
			clockwise: false,
			depthOnly: p.depthOnly,
			flip: ClipScale,
			flipBlockSlot: p.flipSlot,
			flipOffset: p.flipOffset
		}));
		var textures = p.bindTextures([]);
		if (p.texture0 >= 0)
			textures[p.texture0] = texture;
		var model = new Matrix4();
		return {
			pipeline: pipeline,
			buffers: null,
			indices: indexed ? quadIndexBuffer(vertices) : 0,
			first: first,
			count: 0,
			texture: texture,
			primitive: primitive,
			scissor: scissor,
			viewport: viewport,
			textures: textures,
			cubes: p.cubes,
			uniforms: values(p, model, [1, 1, 1, 1]),
			instances: 1
		};
	}

	// The attributes the constants' one record feeds: those immediate vertices don't include, and each matrix's columns.
	static function constantAttributes(names:Array<String>):Array<helix.platform.VertexAttribute> {
		var attributes:Array<helix.platform.VertexAttribute> = [];
		for (i => name in names)
			if (CONSTANTS.exists(name))
				attributes.push({slot: i, format: FORMATS.get(name), offset: CONSTANTS.get(name) * 4});
			else if (isMatrix(names, i))
				for (column in 0...4)
					attributes.push({slot: i + column, format: Float4, offset: (MATRIX_CONSTANT + column * 4) * 4});
		return attributes;
	}

	// Whether a program's attribute at a slot is a mat4, its other columns' slots following it unnamed.
	static function isMatrix(names:Array<String>, slot:Int):Bool
		return names[slot] != "" && slot + 1 < names.length && names[slot + 1] == "";

	/** Draws a mesh.

		@param mesh  The mesh, uploaded.
		@param p  The program.
		@param model  Its transform.
		@param diffuse  The diffuse color, 0 to 1 each.
		@param textures  The texture at each of the program's slots: a GPU handle (0 for white), or -1 for the program's own
			(`SetShaderValueTexture`'s).
		@param instances  Optional. The instances' transforms, a buffer of 16 floats each, column by column (`storeInstances`), fed to
			the program's mat4 attribute; 0 for one instance, the attribute fed GL's default.
		@param instanceCount  Optional. How many instances; defaults to 1. */
	public function mesh(mesh:helix.raylib.Mesh, p:Program, model:Matrix4, diffuse:Array<Float>, textures:Array<Int>, instances:Int = 0,
			instanceCount:Int = 1):Void {
		meshBuffers = null;
		// In point mode, the mesh's triangles drawn as their corners: those culling retains, determined here, as GL's point mode culls
		// the triangles whose corners it draws.
		var points:Null<Array<Int>> = null;
		if (pointMesh != null) {
			points = pointMesh(mesh, model, instances != 0);
			if (points[1] == 0)
				return;
		}
		// In wire mode, the mesh's triangles drawn as their edges, from an index buffer of them: those culling retains, determined here,
		// as GL's line mode culls the triangles it outlines.
		var edges = 0, edgeCount = mesh.triangleCount * 6;
		if (wire && cull && instances == 0) {
			var front = frontEdges(mesh, Matrix4.compose(Matrix4.compose(model, view, viewProjection), projection, viewProjection));
			edgeCount = front.length;
			if (edgeCount == 0)
				return;
			var bytes = Bytes.alloc(edgeCount * 4);
			for (i => index in front)
				bytes.setInt32(i * 4, index);
			edges = graphics.createStaticBuffer(bytes, bytes.length, true);
			retire(edges);
		} else if (wire)
			edges = Models.edges(mesh);
		var primitive:Primitive = points != null ? Points : wire ? Lines : Triangles;
		// Point mode and wire mode are never both on: each ends the other, as GL's one polygon mode.
		var indexed = points != null ? points[0] != 0 : wire || mesh.gpu.indexBuffer != 0;
		var key = meshKey(indexed, primitive, instances != 0);
		var pipeline = p.cached(key);
		if (pipeline == -1)
			pipeline = meshPipeline(p, key, primitive, indexed, instances);
		// The draw's textures and buffers, from the frame's pool: read when the frame is drawn, reused after.
		var bound = p.bindTextures(ints());
		for (slot => t in textures)
			if (t >= 0 && slot < bound.length)
				bound[slot] = t;
		for (i in 0...bound.length)
			if (bound[i] == 0)
				bound[i] = white;
		// A buffer an attribute: the platform accepts eight, as many as raylib's attributes.
		var names = p.attributes, buffers = ints();
		for (i => name in names)
			if (isMatrix(names, i))
				buffers.push(instances != 0 ? instances : constants);
			else if (name != "")
				buffers.push(Models.buffer(mesh, MESH_BUFFERS.get(name)));
		meshBuffers = buffers;
		var indices = points != null ? points[0] : wire ? edges : mesh.gpu.indexBuffer,
			count = points != null ? points[1] : wire ? edgeCount : indexed ? mesh.triangleCount * 3 : mesh.vertexCount;
		if (eyes != null)
			meshEyes(pipeline, buffers, indices, count, primitive, bound, p, model, diffuse, instanceCount);
		else
			addMesh(pipeline, buffers, indices, count, primitive, bound, p, model, diffuse, instanceCount);
	}

	// A mesh's draw, in the pass: its blocks captured as they are now.
	function addMesh(pipeline:Int, buffers:Array<Int>, indices:Int, count:Int, primitive:Primitive, bound:Array<Int>, p:Program, model:Matrix4,
			diffuse:Array<Float>, instanceCount:Int):Void {
		var d = drawCount < drawPool.length ? drawPool[drawCount] : null;
		if (d == null)
			drawPool[drawCount] = d = {
				pipeline: 0,
				buffers: null,
				indices: 0,
				first: 0,
				count: 0,
				texture: 0,
				primitive: Triangles,
				scissor: null,
				viewport: null,
				textures: null,
				cubes: null,
				uniforms: null,
				instances: 0
			};
		drawCount++;
		d.pipeline = pipeline;
		d.buffers = buffers;
		d.sprite = false;
		d.indices = indices;
		d.first = 0;
		d.count = count;
		d.texture = 0;
		d.primitive = primitive;
		d.scissor = scissor;
		d.viewport = viewport;
		d.textures = bound;
		d.cubes = p.cubes;
		d.uniforms = values(p, model, diffuse);
		d.instances = instanceCount;
		d.firstInstance = 0;
		pass.draws.push(d);
	}

	// A mesh's draws in stereo, one an eye, sharing its buffers (meshBuffers).
	function meshEyes(pipeline:Int, buffers:Array<Int>, indices:Int, count:Int, primitive:Primitive, bound:Array<Int>, p:Program, model:Matrix4,
			diffuse:Array<Float>, instanceCount:Int):Void
		eyes(() -> addMesh(pipeline, buffers, indices, count, primitive, bound, p, model, diffuse, instanceCount), true);

	// Creates the pipeline drawing a mesh through a program in a way, under its key.
	function meshPipeline(p:Program, key:String, primitive:Primitive, indexed:Bool, instances:Int):Int {
		var names = p.attributes;
		return p.pipeline(key, () -> {
			// A matrix's columns from the instances' transforms, or from the constants' record.
			var layouts:Array<helix.platform.VertexBuffer> = [
				for (i => name in names)
					if (isMatrix(names, i)) {
						stride: instances != 0 ? 64 : CONSTANT_BYTES,
						instanced: true,
						attributes: [
							for (column in 0...4)
								{slot: i + column, format: Float4, offset: (instances != 0 ? 0 : MATRIX_CONSTANT * 4) + column * 16}
						]
					} else if (name != "") {
						stride: FORMATS.get(name).bytes,
						instanced: false,
						attributes: [{slot: i, format: FORMATS.get(name), offset: 0}]
					}
			];
			graphics.createPipeline({
				shader: p.handle,
				buffers: layouts,
				primitive: primitive,
				indexed: indexed,
				blend: colorBlend ? blend : Blend.OPAQUE,
				colorWrite: colorMask,
				depthTest: depthTest ? LessEqual : Off,
				depthWrite: depthTest && depthMask,
				cull: primitive == Triangles ? cullFace() : None,
				clockwise: false,
				depthOnly: p.depthOnly,
				flip: ClipScale,
				flipBlockSlot: p.flipSlot,
				flipOffset: p.flipOffset
			});
		});
	}

	// The key of a mesh's pipeline: how it is drawn and the render state (states), stored for the state last determined, so a draw
	// doesn't build any.
	function meshKey(indexed:Bool, primitive:Primitive, instanced:Bool):String {
		var state = states();
		if (state != meshKeysState) {
			meshKeysState = state;
			meshKeys.resize(0);
		}
		var at = (primitive : Int) * 4 + (indexed ? 2 : 0) + (instanced ? 1 : 0);
		var key = at < meshKeys.length ? meshKeys[at] : null;
		if (key == null) {
			key = 'm${indexed ? "x" : ""}${(primitive : Int)}${instanced ? "i" : ""}$state';
			while (meshKeys.length <= at)
				meshKeys.push(null);
			meshKeys[at] = key;
		}
		return key;
	}

	// The mesh keys created for meshKeysState, by meshKey's index.
	final meshKeys:Array<Null<String>> = [];
	var meshKeysState:Null<String> = null;

	// The frame's mesh draws, and the arrays its draws contain, retained from frame to frame and reused after the frame is drawn.
	final drawPool:Array<Draw> = [];
	var drawCount = 0;
	final intPool:Array<Array<Int>> = [];
	var intCount = 0;

	// An empty array of the frame's, retained by a draw until the frame is drawn.
	function ints():Array<Int> {
		var a = intCount < intPool.length ? intPool[intCount] : null;
		if (a == null)
			intPool[intCount] = a = [];
		else
			a.resize(0);
		intCount++;
		return a;
	}

	/** The buffers, by the program's slot, of the draws the last `mesh` added, which a caller may change before the frame is drawn (a
		mesh posed on the CPU, `Skinning`); null when it didn't add any. */
	public var meshBuffers:Null<Array<Int>> = null;

	// The view and projection together, reused.
	final viewProjection = new Matrix4();

	// Whether culling discards a triangle, its corners moved by a matrix to clip space: by the sign of its area on the screen, GL's
	// rule, counterclockwise its front, one of zero area its back. One with a corner behind the eye is retained.
	function culled(m:Matrix4, ax:Float, ay:Float, az:Float, bx:Float, by:Float, bz:Float, cx:Float, cy:Float, cz:Float):Bool {
		var aw = m.m3 * ax + m.m7 * ay + m.m11 * az + m.m15,
			bw = m.m3 * bx + m.m7 * by + m.m11 * bz + m.m15,
			cw = m.m3 * cx + m.m7 * cy + m.m11 * cz + m.m15;
		if (aw <= 0 || bw <= 0 || cw <= 0)
			return false;
		var x0 = (m.m0 * ax + m.m4 * ay + m.m8 * az + m.m12) / aw,
			y0 = (m.m1 * ax + m.m5 * ay + m.m9 * az + m.m13) / aw;
		var x1 = (m.m0 * bx + m.m4 * by + m.m8 * bz + m.m12) / bw,
			y1 = (m.m1 * bx + m.m5 * by + m.m9 * bz + m.m13) / bw;
		var x2 = (m.m0 * cx + m.m4 * cy + m.m8 * cz + m.m12) / cw,
			y2 = (m.m1 * cx + m.m5 * cy + m.m9 * cz + m.m13) / cw;
		// In window coordinates, snapped to a 256th of a pixel as GL rasterizers snap them, so a triangle seen almost edge-on has the area
		// GL computes for it.
		var w = pass.width * 128, h = pass.height * 128;
		x0 = Math.round(x0 * w);
		y0 = Math.round(y0 * h);
		x1 = Math.round(x1 * w);
		y1 = Math.round(y1 * h);
		x2 = Math.round(x2 * w);
		y2 = Math.round(y2 * h);
		var area = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0);
		// GL treats a triangle as facing it only when its area is above 0.
		return cullFront ? area > 0 : area <= 0;
	}

	// The edges, two indices each, of a mesh's triangles culling retains, its positions (an animation's, when one moved it) moved to
	// clip space by a matrix.
	function frontEdges(mesh:helix.raylib.Mesh, m:Matrix4):Array<Int> {
		var p = mesh.animVertices != null ? mesh.animVertices : mesh.vertices, indices = mesh.indices, edges = [];
		for (k in 0...mesh.triangleCount) {
			var a = indices == null ? k * 3 : indices[k * 3],
				b = indices == null ? k * 3 + 1 : indices[k * 3 + 1],
				c = indices == null ? k * 3 + 2 : indices[k * 3 + 2];
			if (culled(m, p[a * 3], p[a * 3 + 1], p[a * 3 + 2], p[b * 3], p[b * 3 + 1], p[b * 3 + 2], p[c * 3], p[c * 3 + 1], p[c * 3 + 2]))
				continue;
			for (i in [a, b, b, c, c, a])
				edges.push(i);
		}
		return edges;
	}

	// The render state a pipeline is created for, as part of its key: created again only when the state changes.
	function states():String {
		var text = stateText;
		if (text == null
			|| depthTest != stateDepthTest
			|| depthMask != stateDepthMask
			|| cull != stateCull
			|| cullFront != stateCullFront
			|| colorBlend != stateColorBlend
			|| (blend : Int) != stateBlend || (colorMask : Int) != stateColorMask) {
			stateDepthTest = depthTest;
			stateDepthMask = depthMask;
			stateCull = cull;
			stateCullFront = cullFront;
			stateColorBlend = colorBlend;
			stateBlend = blend;
			stateColorMask = colorMask;
			stateText = text = '${depthTest ? "d" : ""}${depthTest && depthMask ? "w" : ""}${cull ? (cullFront ? "f" : "b") : ""}${colorBlend ? (blend : Int) : -1}c${(colorMask : Int)}';
		}
		return text;
	}

	// The state stateText was created for.
	var stateText:Null<String> = null;
	var stateDepthTest = false;
	var stateDepthMask = false;
	var stateCull = false;
	var stateCullFront = false;
	var stateColorBlend = false;
	var stateBlend = 0;
	var stateColorMask = 0;

	function cullFace():helix.platform.CullFace
		return cull ? (cullFront ? Front : Back) : None;

	// The program's blocks as they are now, with raylib's own values set: the matrices and the diffuse color.
	function values(p:Program, model:Matrix4, diffuse:Array<Float>):Array<Null<Bytes>> {
		var snapshot = snapshotCount < snapshots.length ? snapshots[snapshotCount] : null;
		if (snapshot == null)
			snapshots[snapshotCount] = snapshot = new helix.services.shaders.ShaderSnapshot();
		snapshotCount++;
		return p.capture(snapshot, model, view, projection, diffuse, meshView, meshProjection);
	}

	/** Draws the frame: each render texture's pass, then the screen's, then presents it unless instructed to wait for `present`. A frame
		ended and not presented yet is presented first.

		@param framebufferWidth  The screen's framebuffer width.
		@param framebufferHeight  Its height.
		@param show  Whether the screen's pass is presented as it ends; when false, `present` presents it. */
	public function draw(framebufferWidth:Int, framebufferHeight:Int, show:Bool):Void {
		flush();
		present();
		for (call in drawing)
			call();
		drawPasses(framebufferWidth, framebufferHeight, show, 0);
		for (b in retired) {
			graphics.disposeBuffer(b);
		}
		retired.resize(0);
		reset();
		var calls = drawn.copy();
		drawn.resize(0);
		for (call in calls)
			call();
	}

	// Draws the frame's passes: each one's updates, then its draws into its target, the screen's into screen (0 for the screen itself).
	// The frame's vertices and sprites are uploaded once, in the first pass drawn: every pass draws from the same buffers.
	inline function drawPasses(framebufferWidth:Int, framebufferHeight:Int, show:Bool, screen:Int):Void {
		var uploaded = false;
		for (p in passes) {
			for (u in p.updates)
				graphics.updateTexture(u.texture, u.x, u.y, u.width, u.height, u.rgba);
			if (p.target == -1)
				continue;
			var color:Int = p.clear == null ? 0xff000000 : p.clear;
			if (targetOf(p.target, screen) == 0)
				graphics.beginFrame(framebufferWidth, framebufferHeight, color);
			else if (p.target < -1)
				beginShadow(p.target);
			else if (p.clear == null)
				graphics.resumeTargetPass(targetOf(p.target, screen));
			else
				graphics.beginTargetPass(targetOf(p.target, screen), (color >> 16 & 255) / 255, (color >> 8 & 255) / 255, (color & 255) / 255,
					(color >>> 24) / 255);
			if (!uploaded) {
				upload();
				uploaded = true;
			}
			var width = p.target == 0 ? framebufferWidth : Std.int(p.width),
				height = p.target == 0 ? framebufferHeight : Std.int(p.height);
			var clipped:Null<Array<Float>> = null,
				port:Null<Array<Int>> = null;
			for (d in p.draws) {
				if (d.count == 0)
					continue;
				if (d.viewport != port) {
					port = d.viewport;
					if (port == null)
						graphics.applyViewport(0, 0, width, height);
					else
						graphics.applyViewport(port[0], port[1], port[2] < 1 ? 1 : port[2], port[3] < 1 ? 1 : port[3]);
				}
				if (d.scissor != clipped) {
					clipped = d.scissor;
					if (clipped == null)
						graphics.resetScissor();
					else
						clip(clipped, width / p.width, height / p.height, width, height);
				}
				var count = d.primitive == Points ? d.count : d.primitive == Lines ? d.count - d.count % 2 : d.count - d.count % 3;
				// A texture binds only to a sampler of its kind, a cubemap to a samplerCube; any other reads the platform's clear texture.
				// Into arrays of the frame's, as the graphics adapter reads them during the call alone.
				var textures = drawTextures, samplings = drawSamplings;
				textures.resize(0);
				samplings.resize(0);
				for (slot => t in d.textures)
					textures.push(t != 0 && (slot < d.cubes.length && d.cubes[slot]) != Textures.isCubeHandle(t) ? 0 : t);
				for (t in textures)
					samplings.push(Textures.samplingOf(t));
				var buffers = d.buffers;
				if (buffers == null) {
					buffers = ownBuffers;
					buffers[0] = d.sprite ? spriteQuad : buffer;
					buffers[1] = d.sprite ? spriteBuffer : constants;
				}
				graphics.draw(d.pipeline, buffers, null, d.indices, d.first, count, d.firstInstance, d.instances, textures, samplings, d.uniforms);
			}
			if (targetOf(p.target, screen) == 0) {
				graphics.endFrame();
				for (call in ended)
					call();
				if (show)
					graphics.present();
				else
					unshown = true;
			} else
				graphics.endTargetPass();
		}
	}

	// A pass's target as drawPasses draws into it: the screen's into screen.
	static inline function targetOf(target:Int, screen:Int):Int
		return screen != 0 && target == 0 ? screen : target;

	// What draw passes the graphics adapter a draw's textures, samplings and the frame's own buffers in.
	final drawTextures:Array<Int> = [];
	final drawSamplings:Array<helix.platform.Sampling> = [];
	final ownBuffers:Array<Int> = [0, 0];

	/** Stores instances' transforms for an instanced draw this frame, 16 floats each, column by column, in the stream buffer of the
		frame's instanced draws that is the draw's own. The buffer is uploaded with the frame's vertices and retained for the next frame's
		draw in the same turn.

		@param transforms  The instances' transforms.
		@param count  How many instances, from the first.
		@return  The stream buffer, its records from the first. */
	public function storeInstances(transforms:Array<helix.raylib.Matrix>, count:Int):Int {
		var bytes = count * 64;
		var own = instanceBufferCount < instanceBuffers.length ? instanceBuffers[instanceBufferCount] : null;
		if (own == null || own.capacity < bytes) {
			// The buffer the turn had is read by the frames before alone, drawn already.
			if (own != null && own.handle != 0)
				graphics.disposeBuffer(own.handle);
			own = instanceBuffers[instanceBufferCount] = new InstanceBuffer(MathTools.max(INSTANCE_BYTES, bytes));
		}
		instanceBufferCount++;
		// A buffer retired by a draw part way through the frame (FrameReads.freeBuffers) is created again for the draws after it.
		if (own.handle == 0)
			own.handle = graphics.createBuffer(own.capacity);
		var numbers = instanceNumbers, data = own.data;
		for (i in 0...count) {
			transforms[i].toArray(numbers);
			for (k in 0...16)
				data.setFloat((i * 16 + k) * 4, numbers[k]);
		}
		own.used = bytes;
		return own.handle;
	}

	// The smallest instance buffer, in bytes: 64 transforms.
	static inline final INSTANCE_BYTES = 64 * 64;

	/** Frees a buffer once the frame is drawn, as draws requested already may read it.

		@param buffer  The buffer. */
	public function retire(buffer:Int):Void {
		retired.push(buffer);
	}

	/** Presents the frame `draw` ended and didn't present; ignored when there isn't one. */
	public function present():Void {
		if (!unshown)
			return;
		unshown = false;
		graphics.present();
	}

	// Whether the screen's pass ended without being presented.
	var unshown = false;

	// A scissor in the pass's pixels from its top left, as the framebuffer's from its bottom left, within it.
	function clip(r:Array<Float>, scaleX:Float, scaleY:Float, width:Int, height:Int):Void {
		var left = Math.round(r[0] * scaleX),
			right = Math.round((r[0] + r[2]) * scaleX);
		var bottom = height - Math.round((r[1] + r[3]) * scaleY),
			top = height - Math.round(r[1] * scaleY);
		left = left < 0 ? 0 : left > width ? width : left;
		right = right < left ? left : right > width ? width : right;
		bottom = bottom < 0 ? 0 : bottom > height ? height : bottom;
		top = top < bottom ? bottom : top > height ? height : top;
		graphics.applyScissor(left, bottom, right - left, top - bottom);
	}

	function upload():Void {
		if (vertices > 0) {
			var bytes = vertices * STRIDE;
			if (bytes > capacity) {
				if (buffer != 0) {
					graphics.disposeBuffer(buffer);
				}
				capacity = data.length;
				buffer = graphics.createBuffer(capacity);
			}
			graphics.updateBuffer(buffer, data, bytes);
		}
		if (sprites > 0) {
			var bytes = sprites * SPRITE_BYTES;
			if (bytes > spriteCapacity) {
				if (spriteBuffer != 0) {
					graphics.disposeBuffer(spriteBuffer);
				}
				spriteCapacity = spriteData.length;
				spriteBuffer = graphics.createBuffer(spriteCapacity);
			}
			graphics.updateBuffer(spriteBuffer, spriteData, bytes);
		}
		for (i in 0...instanceBufferCount) {
			var own = instanceBuffers[i];
			if (own.handle != 0)
				graphics.updateBuffer(own.handle, own.data, own.used);
		}
	}

	/** Frees the buffers, the white texture and the default and sprite programs. */
	public function dispose():Void {
		for (b in [buffer, constants, quadIndices, spriteBuffer, spriteQuad, spriteIndices].concat(retired))
			if (b != 0)
				graphics.disposeBuffer(b);
		for (own in instanceBuffers)
			if (own.handle != 0)
				graphics.disposeBuffer(own.handle);
		instanceBuffers.resize(0);
		graphics.disposeTexture(white);
		defaultProgram.dispose();
		if (spriteProgram != null)
			spriteProgram.dispose();
	}
}

/** The stream buffer of one of a frame's instanced draws (`Frame.storeInstances`), and the bytes it is written from. */
private class InstanceBuffer {
	/** The stream buffer, 0 until created. */
	public var handle = 0;

	/** Its capacity, in bytes. */
	public final capacity:Int;

	/** What is uploaded to it each frame it is drawn from. */
	public final data:Bytes;

	/** The bytes written to it this frame. */
	public var used = 0;

	/** Creates an instance buffer's bytes, of a capacity in bytes. */
	public function new(capacity:Int) {
		this.capacity = capacity;
		data = Bytes.alloc(capacity);
	}
}

@:structInit
private class Pass {
	// The render target, 0 for the screen, or -1 without a pass: updates alone, between passes; for a shadow pass, -2 less its number
	// (beginShadow).
	public final target:Int;
	// The color the pass is cleared to, 0xAARRGGBB, or null to retain what a render texture contains (the screen's black).
	public var clear:Null<Int>;
	public var width:Float;
	public var height:Float;
	public final draws:Array<Draw>;
	// Textures' rectangles replaced before the pass begins.
	public final updates:Array<Update>;
}

@:structInit
private class Update {
	public final texture:Int;
	public final x:Int;
	public final y:Int;
	public final width:Int;
	public final height:Int;
	public final rgba:Bytes;
}

@:structInit
private class Draw {
	public var pipeline:Int;
	// The buffers by the pipeline's slots, or null for the frame's own: the batch's vertices and the constants, or for a sprite run
	// (sprite) the quad and the sprites' records, both read when the frame is drawn, as their buffers may be remade before.
	public var buffers:Null<Array<Int>>;
	public var sprite:Bool = false;
	public var indices:Int;
	public var first:Int;
	public var count:Int;
	public var texture:Int;
	public var primitive:Primitive;
	public var scissor:Null<Array<Float>>;
	public var viewport:Null<Array<Int>>;
	public var textures:Array<Int>;
	// Whether each slot's sampler is a samplerCube.
	public var cubes:Array<Bool>;
	public var uniforms:Array<Null<Bytes>>;
	public var instances:Int;
	// The first instance drawn: a sprite run's first record.
	public var firstInstance:Int = 0;
}

@:structInit
private class Run {
	public final texture:Int;
	// LINES, TRIANGLES, QUADS or SPRITES.
	public final mode:Int;
	// The run's first vertex, or first sprite record.
	public final first:Int;
	// Its vertices, or its sprites.
	public var count:Int;
}

/** Reads what a frame has drawn part way through it, for `LoadImageFromTexture`, `LoadImageFromScreen` and `TakeScreenshot`: the passes
	recorded so far drawn (`submit`), and the screen's passes retained in a render target from the first screen read on (`readScreen`),
	so a read between frames locates the frame last presented. Only those calls reach it, so an application that doesn't call any of
	them doesn't link any of it. */
@:noCompletion
@:allow(helix.raylib)
@:access(helix.raylib.internal.Frame)
@:access(helix.raylib.internal.Skinning)
@:access(helix.raylib.modules.RDebug)
class FrameReads {
	// The frame the retained target and the counts are for, null before the first read.
	static var owner:Null<Frame>;

	// drawHeld as a hook of the frame's drawing, one object, so it can be moved to the end of the hooks.
	static var hook:Null<Void->Void>;

	// keptFrame as a call after the frame is drawn, one object.
	static var after:Null<Void->Void>;

	// The render target the screen's passes draw into from the first screen read on, at the framebuffer's size, 0 before; whether the
	// frames draw into it (`keeping`), each copied to the screen as it ends; whether this frame's screen pass is drawn into it part way.
	static var held = 0;
	static var heldWidth = 0;
	static var heldHeight = 0;
	static var keeping = false;
	static var holding = false;

	// The draws, triangles and state changes drawn part way through the frame, added to the debug stats' as the frame is drawn (`counted`).
	static var partDraws = 0;
	static var partTriangles = 0;
	static var partChanges = 0;
	static var counting = false;

	/** Draws the passes recorded so far part way through a frame, as rlgl draws into its framebuffers at once: each render texture's
		pass and the textures' updates, and the screen's pass once the screen is read (`readScreen`). The draws waiting in the batch are
		drawn with their pass. The pass drawn into proceeds from where it stopped, retaining what it drew.

		@param frame  The frame.
		@param framebufferWidth  The screen's framebuffer width.
		@param framebufferHeight  Its height. */
	static function submit(frame:Frame, framebufferWidth:Int, framebufferHeight:Int):Void {
		own(frame);
		frame.cut();
		var passes = frame.passes;
		var screen = passes[passes.length - 1];
		// The screen's pass is drawn only while the screen is retained, so the frame's passes are those drawn while they are; under a
		// fit, into the fit's target, copied into the retained one.
		if (!holding)
			passes.pop();
		else if (frame.fitScreen != null)
			frame.fitScreen();
		if (passes.length == 0) {
			passes.push(screen);
			return;
		}
		// The bone palette as posed so far, which the passes read; it grows on from there.
		if (frame.skinned != null)
			Skinning.writeChunks();
		if (RDebug.hooked == frame)
			count(frame);
		frame.drawPasses(framebufferWidth, framebufferHeight, false, holding ? held : 0);
		freeBuffers(frame);
		passes.resize(0);
		var current = frame.pass;
		if (current != screen) {
			current.clear = null;
			current.draws.resize(0);
			current.updates.resize(0);
			passes.push(current);
		}
		if (holding) {
			screen.clear = null;
			screen.draws.resize(0);
		}
		passes.push(screen);
	}

	/** Reads the screen as the frame has drawn it so far: the passes recorded so far drawn (`submit`), the screen's into the retained
		render target, and that target read back. From the first read on, every frame draws into the target, which is copied to the
		screen as the frame ends, so between frames it contains the frame last presented.

		@param frame  The frame.
		@param framebufferWidth  The screen's framebuffer width.
		@param framebufferHeight  Its height.
		@param read  Receives the pixels, rows top first, and their width and height.
		@param failed  Receives why they couldn't be read. */
	static function readScreen(frame:Frame, framebufferWidth:Int, framebufferHeight:Int, read:(pixels:Bytes, width:Int, height:Int) -> Void,
			failed:String->Void):Void {
		own(frame);
		keep(frame);
		if (!holding) {
			fit(frame, framebufferWidth, framebufferHeight);
			holding = true;
		}
		submit(frame, framebufferWidth, framebufferHeight);
		frame.graphics.readPixels(held, read, failed);
	}

	/** Returns whether the screen has a frame to read now: a frame retained since the first read, or one cleared or drawn into on the
		screen so far. Before the first read, between frames and before a frame draws on the screen, there isn't one.

		@param frame  The frame.
		@return  True when there is one. */
	static function hasScreen(frame:Frame):Bool {
		if (owner == frame && keeping)
			return true;
		var screen = frame.passes[frame.passes.length - 1];
		return screen.draws.length > 0 || screen.clear != 0xff000000;
	}

	/** Reads the screen once the next frame is drawn: the frames are retained from then on, as after `readScreen`, and the retained
		target read as the frame is presented.

		@param frame  The frame.
		@param read  Receives the pixels, rows top first, and their width and height.
		@param failed  Receives why they couldn't be read. */
	static function readNext(frame:Frame, read:(pixels:Bytes, width:Int, height:Int) -> Void, failed:String->Void):Void {
		own(frame);
		keep(frame);
		frame.afterDraw(() -> {
			if (owner == frame && held != 0)
				frame.graphics.readPixels(held, read, failed);
			else
				failed("the window was closed");
		});
	}

	// Retains the frames from now on: each frame's screen pass drawn into the retained target (drawHeld), copied to the screen.
	static function keep(frame:Frame):Void {
		if (keeping)
			return;
		keeping = true;
		if (hook == null)
			hook = drawHeld;
		frame.drawing.push(hook);
	}

	// Starts again for a frame of a window created again (CloseWindow, InitWindow), whose graphics are its own.
	static function own(frame:Frame):Void {
		if (owner == frame)
			return;
		owner = frame;
		held = heldWidth = heldHeight = 0;
		keeping = holding = counting = false;
		partDraws = partTriangles = partChanges = 0;
	}

	// Sets the retained target to the framebuffer's size, before the screen's pass draws into it from its start. A target created again
	// is empty, so a screen pass retaining what the screen contains (a clear of null) is cleared black.
	static function fit(frame:Frame, framebufferWidth:Int, framebufferHeight:Int):Void {
		var screen = frame.passes[frame.passes.length - 1];
		if (held != 0 && heldWidth == framebufferWidth && heldHeight == framebufferHeight)
			return;
		var graphics = frame.graphics;
		if (held != 0)
			graphics.disposeTexture(held);
		else
			Runtime.closing.push(() -> {
				if (owner != frame)
					return;
				if (held != 0)
					graphics.disposeTexture(held);
				held = 0;
			});
		held = graphics.createRenderTarget(framebufferWidth, framebufferHeight);
		heldWidth = framebufferWidth;
		heldHeight = framebufferHeight;
		if (screen.clear == null)
			screen.clear = 0xff000000;
	}

	// Leads each frame's screen pass into the retained target as its drawing starts (a hook of Frame.drawing): the screen's pass
	// converted to a pass of the target, at the framebuffer's size, and a pass after it copying the target to the screen. A frame not
	// cleared and not read is cleared black, as the screen is.
	static function drawHeld():Void {
		var frame = owner;
		if (!keeping || frame == null)
			return;
		var width = Runtime.window.framebufferWidth,
			height = Runtime.window.framebufferHeight;
		var passes = frame.passes;
		var screen = passes[passes.length - 1];
		if (!holding) {
			fit(frame, width, height);
			if (screen.clear == null)
				screen.clear = 0xff000000;
		}
		holding = false;
		// The scissors, in the screen's pixels, as the target's.
		var scaleX = width / screen.width, scaleY = height / screen.height;
		var from:Null<Array<Float>> = null, to:Null<Array<Float>> = null;
		for (d in screen.draws)
			if (d.scissor != null) {
				if (d.scissor != from) {
					from = d.scissor;
					to = [from[0] * scaleX, from[1] * scaleY, from[2] * scaleX, from[3] * scaleY];
				}
				d.scissor = to;
			}
		passes[passes.length - 1] = {
			target: held,
			clear: screen.clear,
			width: width,
			height: height,
			draws: screen.draws,
			updates: screen.updates
		};
		passes.push({
			target: 0,
			clear: 0xff000000,
			width: screen.width,
			height: screen.height,
			draws: [
				frame.copyDraw(held, 0, 0, screen.width, screen.height, screen.width, screen.height)
			],
			updates: []
		});
		if (after == null)
			after = keptFrame;
		frame.afterDraw(after);
	}

	// After a frame is drawn into the retained target: the next screen pass retains what the target contains (a clear of null) until it
	// is cleared, so a read before then locates the frame last presented, and the retained frame's hook is moved after any added since.
	static function keptFrame():Void {
		var frame = owner;
		if (frame == null)
			return;
		frame.passes[frame.passes.length - 1].clear = null;
		frame.drawing.remove(hook);
		frame.drawing.push(hook);
	}

	// The frame's buffers, which the passes drawn part way read, freed once the frame is drawn and created again as the frame next
	// uploads, so a buffer grown later in the frame isn't freed while they read it.
	static function freeBuffers(frame:Frame):Void {
		if (frame.buffer != 0) {
			frame.retire(frame.buffer);
			frame.buffer = frame.capacity = 0;
		}
		if (frame.spriteBuffer != 0) {
			frame.retire(frame.spriteBuffer);
			frame.spriteBuffer = frame.spriteCapacity = 0;
		}
		for (own in frame.instanceBuffers)
			if (own.handle != 0) {
				frame.retire(own.handle);
				own.handle = 0;
			}
	}

	// Counts the frame's passes, those drawn part way, for the debug stats (RDebug.tally, which counts the frame's passes as it is drawn),
	// and adds them to the frame's after its tally, a hook added after RDebug's the first time.
	static function count(frame:Frame):Void {
		var draws = RDebug.draws,
			triangles = RDebug.triangles,
			changes = RDebug.changes;
		RDebug.tally(frame);
		partDraws += RDebug.draws;
		partTriangles += RDebug.triangles;
		partChanges += RDebug.changes;
		RDebug.draws = draws;
		RDebug.triangles = triangles;
		RDebug.changes = changes;
		if (counting)
			return;
		counting = true;
		frame.drawing.push(() -> {
			RDebug.draws += partDraws;
			RDebug.triangles += partTriangles;
			RDebug.changes += partChanges;
			partDraws = partTriangles = partChanges = 0;
		});
	}
}

/** Fits the screen to the window under a design size (`helix.raylib.extras.Screen`): each frame, the screen's pass is drawn into a
	render target and copied into the screen's viewport (`helix.services.window.Window.viewportX`), the bars around it in `barColor`. Only
	`SetScreenFit` reaches it, so an application that doesn't set a fit doesn't link any of it. */
@:noCompletion
@:allow(helix.raylib)
@:access(helix.raylib.internal.Frame)
class FrameFit {
	/** Whether the screen is drawn at the visible area's size in design pixels and presented scaled (`SCREEN_STRETCH_VIEWPORT`), rather
		than at the viewport's size. */
	public static var atDesignSize = false;

	/** The bars' color, 0xAARRGGBB: black until set. Its alpha is visible through a transparent window alone. */
	public static var barColor = 0xff000000;

	// The frame fitted, the render target the screen's pass draws into and its size, 0 before the first fitted frame; and fit as a hook
	// of the frame's drawing, one object.
	static var owner:Null<Frame>;
	static var target = 0;
	static var targetWidth = 0;
	static var targetHeight = 0;
	static var hook:Null<Void->Void>;

	/** Fits a frame's screen from its next drawing on, while the screen has a design size.

		@param frame  The frame. */
	public static function use(frame:Frame):Void {
		if (owner == frame)
			return;
		owner = frame;
		target = targetWidth = targetHeight = 0;
		if (hook == null)
			hook = fit;
		// Before the retained target's hook (FrameReads.drawHeld), which then retains the fitted frame, bars and all.
		frame.drawing.insert(0, hook);
		frame.fitScreen = hook;
		Runtime.closing.push(() -> {
			if (owner != frame)
				return;
			release();
			owner = null;
		});
	}

	/** Frees the render target, as the fit is cleared. */
	public static function release():Void {
		if (owner != null && target != 0)
			owner.graphics.disposeTexture(target);
		target = targetWidth = targetHeight = 0;
	}

	// Leads the frame's screen pass into the render target, its scissors and viewports in the target's pixels, and adds a pass after it
	// copying the target into the viewport, over black.
	static function fit():Void {
		var frame = owner, screen = Runtime.screen;
		if (frame == null || screen == null || screen.designWidth == 0)
			return;
		var passes = frame.passes;
		var pass = passes[passes.length - 1];
		var width = atDesignSize ? Math.round(pass.width) : screen.viewportWidth,
			height = atDesignSize ? Math.round(pass.height) : screen.viewportHeight;
		width = width < 1 ? 1 : width;
		height = height < 1 ? 1 : height;
		if (target == 0 || width != targetWidth || height != targetHeight) {
			release();
			target = frame.graphics.createRenderTarget(width, height);
			targetWidth = width;
			targetHeight = height;
			// A target created again is empty, so a pass retaining what the screen contains is cleared black.
			if (pass.clear == null)
				pass.clear = 0xff000000;
		}
		var scaleX = width / pass.width, scaleY = height / pass.height;
		var from:Null<Array<Float>> = null, to:Null<Array<Float>> = null;
		var fromPort:Null<Array<Int>> = null, toPort:Null<Array<Int>> = null;
		for (d in pass.draws) {
			if (d.scissor != null) {
				if (d.scissor != from) {
					from = d.scissor;
					to = [from[0] * scaleX, from[1] * scaleY, from[2] * scaleX, from[3] * scaleY];
				}
				d.scissor = to;
			}
			if (d.viewport != null) {
				if (d.viewport != fromPort) {
					fromPort = d.viewport;
					toPort = [
						Math.round(fromPort[0] * scaleX),
						Math.round(fromPort[1] * scaleY),
						Math.round(fromPort[2] * scaleX),
						Math.round(fromPort[3] * scaleY)
					];
				}
				d.viewport = toPort;
			}
		}
		passes[passes.length - 1] = {
			target: target,
			clear: pass.clear,
			width: width,
			height: height,
			draws: pass.draws,
			updates: pass.updates
		};
		var framebufferWidth = Runtime.window.framebufferWidth,
			framebufferHeight = Runtime.window.framebufferHeight;
		passes.push({
			target: 0,
			clear: barColor,
			width: framebufferWidth,
			height: framebufferHeight,
			draws: [
				frame.copyDraw(target, screen.viewportX, screen.viewportY, screen.viewportWidth, screen.viewportHeight, framebufferWidth, framebufferHeight)
			],
			updates: []
		});
	}
}
