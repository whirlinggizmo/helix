package helix.gyre.renderer;

import helix.gyre.Performance;
import haxe.io.Bytes;
import helix.gyre.ParticleEmitter3d;
import helix.math.Matrix4;
import helix.platform.Blend;
import helix.gyre.renderer.Program.UniformPlace;
import helix.platform.Sampling;
import helix.services.shaders.Shader;

/** `ParticleEmitter3d`'s draws: the walk collects each visible emitter, and the blended pass (`BlendedPass`) draws each one with
	particles alive in the camera's frustum as one instanced draw of a quad, through `particle.vert` and `particle.frag`. The vertex
	stage reads each particle's record (three texels of the emitter's data texture, written at its birth by `Emitters`) and computes
	where it is from its age, its color between its color at birth and the emitter's end color, and the quad's corners facing the
	camera (particles.glsl). The fragment stage draws a soft round dot, or a picture of the emitter's texture (`EmitterPictures`). A lit
	emitter is drawn through a program of its own (`EmitterLight`). An emitter whose texture loads isn't drawn.

	An emitter's records are uploaded whole before its draw when a particle was born since its last draw, as the platform rewrites a
	data texture whole. An emitter blended by alpha is an item of the back-to-front sort at the middle of its particles' box, an added
	one is drawn with the added surfaces, and an opaque one before the blended items, writing the depth. A lost context creates the
	records' textures again from the bytes each emitter retains, so the particles alive continue.

	Installed by the first `ParticleEmitter3d`, which installs the walk and the blended pass, so an application without particles
	doesn't link it. Cribbed from helix-raylib's `EmitterDraws` and `particle.vs` (the records, the instanced quad, the age). */
@:noCompletion
@:allow(helix.gyre)
@:access(helix.gyre.ParticleEmitter3d)
class EmitterDraws {
	// The hooks of an emitter with a texture (EmitterPictures) and of a lit one (EmitterLight). Without initial values, as SceneWalk's hooks.
	static var findPicture:Null<(draws:EmitterDraws, e:ParticleEmitter3d) -> Void>;
	static var createLit:Null<Void->Shader>;
	static var lightProgram:Null<(draws:EmitterDraws, p:Program) -> Void>;
	// The light volumes' hooks (LightVolumes.install): a lit emitter placed at a world matrix noted as inside or outside them; whether the emitter
	// drawn now, at its world matrix, is in one, which is then written into its program; and that program's shader. Without initial values, as those.
	static var noteLit:Null<(world:Matrix4) -> Void>;
	static var inVolume:Null<(world:Matrix4) -> Bool>;
	static var writeVolume:Null<(draws:EmitterDraws, p:Program) -> Void>;
	static var createVolumeLit:Null<Void->Shader>;

	// The layer whose emitters are drawn.
	static var layer:Null<SceneLayer3d> = null;

	// The emitters the walk placed this frame.
	static final placed:Array<ParticleEmitter3d> = [];
	static var placedCount = 0;
	// The camera's view and projection of the frame, read as the emitters are added, and its 16 values as the program's uniform reads
	// them.
	static var viewProjection:Null<Matrix4> = null;
	static final matrix:Array<Float> = [for (_ in 0...16) 0.];

	// Installs the emitters' collection in the walk and their draws in the blended pass.
	static function install():Void {
		if (SceneWalk.collectEmitter == null) {
			BlendedPass.install();
			SceneWalk.collectEmitter = collect;
			BlendedPass.addEmitters = add;
			BlendedPass.drawEmitters = draw;
			BlendedPass.endEmitters = end;
			SceneWalk.forgets.push(end);
		}
	}

	// The programs an emitter's particles are drawn through created, whether or not it has any.
	static function needEmitter(renderer:Renderer, lit:Bool, need:LayerNeeds):Void {
		var own = renderer.useEmitters();
		own.useProgram(lit);
		if (lit && need.hasVolumes && createVolumeLit != null)
			own.useVolumeProgram();
	}

	// An emitter placed by the walk.
	static function collect(node:helix.gyre.Node3d, world:Matrix4):Void {
		var emitter:ParticleEmitter3d = cast node;
		placed[placedCount++] = emitter;
		if (noteLit != null && emitter.lit)
			noteLit(world);
	}

	// The emitters forgotten after the blended pass, or as a walk that isn't drawn is replaced.
	static function end():Void {
		for (i in 0...placedCount)
			placed[i] = null;
		placedCount = 0;
		layer = null;
	}

	// Whether an emitter's texture is still loading, so its particles aren't drawn.
	static inline function loads(e:ParticleEmitter3d):Bool
		return e.imageHandle != ResourceHandle.none && !e.imageHandle.ready && !e.imageHandle.failed;

	// A picture's height over its width: 1 for a dot, and while the texture isn't ready.
	static function aspectOf(e:ParticleEmitter3d):Float {
		var image = e.imageHandle.resource;
		return image == null || image.width == 0 || image.height == 0 ? 1 : image.height * e.columnCount / (image.width * e.rowCount);
	}

	// How far a particle's corner reaches from its middle, in any facing, for a size of 1.
	static function reachOf(e:ParticleEmitter3d):Float {
		if (e.imageHandle == ResourceHandle.none)
			return Emitters.CORNER;
		var aspect = aspectOf(e);
		return .5 * Math.sqrt(1 + aspect * aspect);
	}

	// The emitters placed this frame with particles alive in the camera's frustum added to the blended pass, by their blend. A run's
	// key is the emitter's index, so each emitter is a draw of its own.
	static function add(renderer:Renderer, layer:SceneLayer3d):Void {
		var frustum = layer.camera.drawnFrustum;
		viewProjection = layer.camera.drawnViewProjection;
		if (frustum == null)
			return;
		EmitterDraws.layer = layer;
		for (i in 0...placedCount) {
			var e = placed[i];
			if (e.particleCount == 0 || e.span == 0 || loads(e) || !frustum.intersectsBounds(e.reach))
				continue;
			var box = e.reach;
			switch e.blend {
				case Opaque:
					BlendedPass.addCovering(BlendedPass.EMITTER, i, i);
				case Alpha:
					BlendedPass.add(BlendedPass.EMITTER, i, box.centerX, box.centerY, box.centerZ, i, 0, false);
				case Add:
					BlendedPass.add(BlendedPass.EMITTER, i, box.centerX, box.centerY, box.centerZ, i, 0, true);
			}
		}
	}

	// A run of emitters drawn, by their indices, BlendedPass.runLength of them: each one a draw of its own.
	static function draw(renderer:Renderer, indices:Array<Int>, additive:Bool):Void {
		var draws = renderer.useEmitters();
		for (k in 0...BlendedPass.runLength)
			draws.drawEmitter(placed[indices[k]]);
	}

	// The particles' shader: particle.vert over particle.frag, compiled as the application builds.
	static function shader():Shader
		return Shader.compile("shaders/particle.vert", "shaders/particle.frag");

	final renderer:Renderer;
	final graphics:helix.platform.IGraphics;
	// The program of the particles at their own colors and the lit ones', each created at its first draw.
	var plain:Null<EmitterProgram> = null;
	var lit:Null<EmitterProgram> = null;
	// The program of the lit particles in a light volume.
	var volumeLit:Null<EmitterProgram> = null;
	// The quad's four corner numbers and its six indices, and the particles' numbers from 0 (each instance's), as many as the largest
	// capacity drawn; 0 until the first draw and after a lost context. A smaller numbers' buffer a larger one replaced is disposed at
	// the next frame's start.
	var corners = 0;
	var quadIndices = 0;
	var numbers = 0;
	var numberCount = 0;
	final retired:Array<Int> = [];
	// A draw's buffers.
	final buffers = [0, 0];
	// The GPU texture of the emitter's image, set by findPicture, as hxcpp boxes an integer past 255 returned through a function value.
	var picture = 0;
	// The emitter drawn now, read by the light volumes' hook.
	var drawn:Null<ParticleEmitter3d> = null;

	function new(renderer:Renderer) {
		this.renderer = renderer;
		graphics = renderer.graphics;
		renderer.starts.push(startFrame);
		renderer.restores.push(restored);
	}

	// A frame started: the numbers' buffers replaced last frame disposed.
	function startFrame():Void {
		for (b in retired)
			graphics.disposeBuffer(b);
		retired.resize(0);
	}

	// After a lost context: the static buffers are created again at their next draw, as the platform has disposed them. Every emitter's
	// records, a data texture the platform recreated under its handle with its texels cleared, are uploaded again at its next draw.
	function restored():Void {
		corners = quadIndices = numbers = numberCount = 0;
		retired.resize(0);
		for (e in Emitters.emitters)
			if (e.recordsGraphics == graphics)
				e.recordsChanged = true;
	}

	// An emitter's particles drawn: its records uploaded when they changed, its uniforms written, then one instanced draw from its
	// oldest particle to its newest.
	function drawEmitter(e:ParticleEmitter3d):Void {
		drawn = e;
		var inside = e.lit && inVolume != null && inVolume(e.drawnWorld);
		var own = inside ? useVolumeProgram() : useProgram(e.lit),
			p = own.program;
		var width = Emitters.recordWidth(e.capacity),
			rows = Emitters.recordRows(e.capacity);
		if (e.records == 0 || e.recordsGraphics != graphics) {
			e.records = graphics.createDataTexture(width, rows);
			e.recordsGraphics = graphics;
			e.recordsChanged = true;
		}
		if (e.recordsChanged) {
			graphics.updateTexture(e.records, 0, 0, width, rows, e.recordBytes);
			e.recordsChanged = false;
		}
		useBuffers(e.capacity);
		viewProjection.toArray(matrix);
		var place = own.viewProjection;
		for (i in 0...16)
			place.bytes.setFloat(place.offset + i * 4, matrix[i]);
		var camera = CameraView.world;
		var oldest = (e.head - e.span + e.capacity) % e.capacity;
		writeAxis(own.right, camera.m0, camera.m1, camera.m2, oldest);
		writeAxis(own.up, camera.m4, camera.m5, camera.m6, e.capacity);
		writeVector(own.clock, e.clock - e.epoch, e.size, e.gravity, width / 3);
		var c = e.endColor;
		writeVector(own.endColor, ((c >> 16) & 255) / 255, ((c >> 8) & 255) / 255, (c & 255) / 255, ((c >> 24) & 255) / 255);
		writeVector(own.change, e.endScale, e.drag, e.stretchSeconds, e.fadeIn);
		writeVector(own.sheet, e.columnCount, e.rowCount, e.firstOfRange(), e.frameOrder == Random ? 0 : e.countOfRange());
		p.textures[own.recordSlot] = e.records;
		var image = e.imageHandle.resource, opaque = e.blend == Opaque ? 1 : 0;
		if (image != null) {
			// A lone picture's edges are clamped by its sampler, and one of several is read half a texel inside its own.
			var several = e.columnCount * e.rowCount > 1;
			writeVector(own.pictured, several ? .5 * e.columnCount / image.width : 0, several ? .5 * e.rowCount / image.height : 0, aspectOf(e), 0);
			writeVector(own.kind, 1, opaque, 0, 0);
			findPicture(this, e);
			p.textures[own.textureSlot] = picture;
		} else {
			writeVector(own.pictured, 0, 0, 1, 0);
			writeVector(own.kind, e.imageHandle.failed ? 2 : 0, opaque, 0, 0);
			p.textures[own.textureSlot] = 0;
		}
		if (e.lit) {
			lightProgram(this, p);
			if (inside)
				writeVolume(this, p);
			ModelPass.writeFour(p, "gyreOutput", renderer.exposure, 0, 0, 0);
		}
		var state = switch e.blend {
			case Opaque: 0;
			case Alpha: 1;
			case Add: 2;
		};
		graphics.draw(pipelineOf(own, state), buffers, null, quadIndices, 0, 6, 0, e.span, p.textures, p.samplings, p.uniforms);
		Performance.countDraw(6, e.span);
	}

	// The program of the lit particles, or of those at their own colors, created at its first draw.
	function useProgram(isLit:Bool):EmitterProgram {
		if (isLit) {
			if (lit == null)
				lit = new EmitterProgram(new Program(graphics, createLit()));
			return lit;
		}
		if (plain == null)
			plain = new EmitterProgram(new Program(graphics, shader()));
		return plain;
	}

	function useVolumeProgram():EmitterProgram {
		if (volumeLit == null)
			volumeLit = new EmitterProgram(new Program(graphics, createVolumeLit()));
		return volumeLit;
	}

	// The quad's corners and indices, created at the first draw, and the particles' numbers, created again for a larger capacity.
	function useBuffers(capacity:Int):Void {
		if (corners == 0) {
			var cornerNumbers = Bytes.alloc(16);
			for (c in 0...4)
				cornerNumbers.setFloat(c * 4, c);
			corners = graphics.createStaticBuffer(cornerNumbers, 16, false);
			var order = Bytes.alloc(24);
			var at = 0;
			for (i in [0, 1, 2, 0, 2, 3]) {
				order.setInt32(at, i);
				at += 4;
			}
			quadIndices = graphics.createStaticBuffer(order, 24, true);
		}
		if (numberCount < capacity) {
			if (numbers != 0)
				retired.push(numbers);
			var bytes = Bytes.alloc(capacity * 4);
			for (i in 0...capacity)
				bytes.setFloat(i * 4, i);
			numbers = graphics.createStaticBuffer(bytes, capacity * 4, false);
			numberCount = capacity;
		}
		buffers[0] = corners;
		buffers[1] = numbers;
	}

	// A camera's axis, normalized, and a number written into a uniform.
	static function writeAxis(place:UniformPlace, x:Float, y:Float, z:Float, w:Float):Void {
		var length = Math.sqrt(x * x + y * y + z * z);
		if (length > 0) {
			x /= length;
			y /= length;
			z /= length;
		}
		writeVector(place, x, y, z, w);
	}

	// A uniform's four values written.
	static function writeVector(place:UniformPlace, x:Float, y:Float, z:Float, w:Float):Void {
		var bytes = place.bytes, at = place.offset;
		bytes.setFloat(at, x);
		bytes.setFloat(at + 4, y);
		bytes.setFloat(at + 8, z);
		bytes.setFloat(at + 12, w);
	}

	// The pipeline of a blend state (0 opaque, 1 by alpha, 2 added), created at its first use: the quad's corner numbers, then the
	// particles' numbers as instances, depth tested, the depth written by opaque particles alone, both faces drawn.
	function pipelineOf(own:EmitterProgram, state:Int):Int {
		var handle = own.pipelines[state], p = own.program;
		if (handle != 0)
			return handle;
		var s = p.shader;
		handle = own.pipelines[state] = graphics.createPipeline({
			shader: p.handle,
			buffers: [
				{stride: 4, instanced: false, attributes: [{slot: s.getAttribute("particleCorner").slot, format: Float1, offset: 0}]},
				{stride: 4, instanced: true, attributes: [{slot: s.getAttribute("particleIndex").slot, format: Float1, offset: 0}]}
			],
			primitive: Triangles,
			indexed: true,
			blend: state == 0 ? Blend.OPAQUE : state == 1 ? Blend.ALPHA : SurfaceBlend.ADDED,
			depthTest: LessEqual,
			depthWrite: state == 0,
			cull: None,
			clockwise: false,
			depthOnly: false,
			flip: ViewProjection,
			flipBlockSlot: p.placeOf("viewProjection").blockSlot,
			flipOffset: p.placeOf("viewProjection").offset
		});
		return handle;
	}
}

/** A program of the particles: its uniforms' places, its textures' slots, and its pipelines by blend state (0 opaque, 1 by alpha, 2
	added), 0 until first used. A lost context creates them again under their handles. */
@:noCompletion
@:allow(helix.gyre)
private class EmitterProgram {
	final program:Program;
	final viewProjection:UniformPlace;
	final right:UniformPlace;
	final up:UniformPlace;
	final clock:UniformPlace;
	final endColor:UniformPlace;
	final change:UniformPlace;
	final sheet:UniformPlace;
	final pictured:UniformPlace;
	final kind:UniformPlace;
	final recordSlot:Int;
	final textureSlot:Int;
	final pipelines = [0, 0, 0];

	function new(p:Program) {
		program = p;
		p.findSlots();
		viewProjection = p.placeOf("viewProjection");
		right = p.placeOf("particleRight");
		up = p.placeOf("particleUp");
		clock = p.placeOf("particleClock");
		endColor = p.placeOf("particleEndColor");
		change = p.placeOf("particleChange");
		sheet = p.placeOf("particleSheet");
		pictured = p.placeOf("particlePictured");
		kind = p.placeOf("particleKind");
		recordSlot = p.slotOf("particleRecords");
		textureSlot = p.slotOf("particleTexture");
		p.samplings[recordSlot] = new Sampling(Nearest, Clamp, Clamp);
		p.samplings[textureSlot] = new Sampling(Linear, Clamp, Clamp, Linear);
	}
}
