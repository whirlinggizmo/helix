package helix.gyre.renderer;

import helix.gyre.Performance;
import haxe.io.Bytes;
import helix.gyre.ParticleEmitter3d;
import helix.math.Matrix4;
import helix.platform.Blend;
import helix.platform.BlendFactor;
import helix.platform.BlendOperation;
import helix.gyre.renderer.Program.UniformPlace;
import helix.platform.Sampling;
import helix.services.shaders.Shader;

/** `ParticleEmitter3d`'s draws: the walk collects each visible emitter, and the blended pass (`BlendedPass`) draws each one with
	particles alive in the camera's frustum as one instanced draw of a quad, through `particle.vert` and `particle.frag`. The vertex
	stage reads each particle's record (three texels of the emitter's data texture, written at its birth by `Emitters`) and computes
	where it is from its age, its color between its color at birth and the emitter's end color, and the quad's corners facing the
	camera. The fragment stage draws a soft round dot.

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
	// The blend of opaque particles: the color covers what's behind, and the target's alpha is retained.
	static inline final COVER:Blend = new Blend(BlendFactor.One, BlendFactor.Zero, BlendOperation.Add, BlendFactor.Zero, BlendFactor.One);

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

	// An emitter placed by the walk.
	static function collect(node:helix.gyre.Node3d, world:Matrix4):Void
		placed[placedCount++] = cast node;

	// The emitters forgotten after the blended pass, or as a walk that isn't drawn is replaced.
	static function end():Void {
		for (i in 0...placedCount)
			placed[i] = null;
		placedCount = 0;
	}

	// The emitters placed this frame with particles alive in the camera's frustum added to the blended pass, by their blend. A run's
	// key is the emitter's index, so each emitter is a draw of its own.
	static function add(renderer:Renderer, layer:SceneLayer3d):Void {
		var frustum = layer.camera.drawnFrustum;
		viewProjection = layer.camera.drawnViewProjection;
		if (frustum == null)
			return;
		for (i in 0...placedCount) {
			var e = placed[i];
			if (e.particleCount == 0 || e.span == 0 || !frustum.intersectsBounds(e.reach))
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
	// The program, created at the first draw, its uniforms, and its pipelines by blend state (0 opaque, 1 by alpha, 2 added), 0 until
	// first used. A lost context creates them again under their handles.
	var program:Null<Program> = null;
	var placeViewProjection:Null<UniformPlace> = null;
	var placeRight:Null<UniformPlace> = null;
	var placeUp:Null<UniformPlace> = null;
	var placeClock:Null<UniformPlace> = null;
	var placeEndColor:Null<UniformPlace> = null;
	var placeEndScale:Null<UniformPlace> = null;
	final pipelines = [0, 0, 0];
	// The quad's four corner numbers and its six indices, and the particles' numbers from 0 (each instance's), as many as the largest
	// capacity drawn; 0 until the first draw and after a lost context. A smaller numbers' buffer a larger one replaced is disposed at
	// the next frame's start.
	var corners = 0;
	var quadIndices = 0;
	var numbers = 0;
	var numberCount = 0;
	final retired:Array<Int> = [];
	// A draw's buffers, textures and samplings.
	final buffers = [0, 0];
	final textures = [0];
	final samplings:Array<Sampling> = [new Sampling(Nearest, Clamp, Clamp)];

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
		var p = useProgram();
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
		var place = placeViewProjection;
		for (i in 0...16)
			place.bytes.setFloat(place.offset + i * 4, matrix[i]);
		var camera = CameraView.world;
		var oldest = (e.head - e.span + e.capacity) % e.capacity;
		writeAxis(placeRight, camera.m0, camera.m1, camera.m2, oldest);
		writeAxis(placeUp, camera.m4, camera.m5, camera.m6, e.capacity);
		writeVector(placeClock, e.clock - e.epoch, e.size, e.gravity, width / 3);
		var c = e.endColor;
		writeVector(placeEndColor, ((c >> 16) & 255) / 255, ((c >> 8) & 255) / 255, (c & 255) / 255, ((c >> 24) & 255) / 255);
		placeEndScale.bytes.setFloat(placeEndScale.offset, e.endScale);
		textures[0] = e.records;
		var state = switch e.blend {
			case Opaque: 0;
			case Alpha: 1;
			case Add: 2;
		};
		graphics.draw(pipelineOf(p, state), buffers, null, quadIndices, 0, 6, 0, e.span, textures, samplings, p.uniforms);
		Performance.countDraw(6, e.span);
	}

	// The program and its uniforms' places, created at the first draw.
	function useProgram():Program {
		var p = program;
		if (p == null) {
			p = program = new Program(graphics, shader());
			placeViewProjection = p.placeOf("viewProjection");
			placeRight = p.placeOf("particleRight");
			placeUp = p.placeOf("particleUp");
			placeClock = p.placeOf("particleClock");
			placeEndColor = p.placeOf("particleEndColor");
			placeEndScale = p.placeOf("particleEndScale");
		}
		return p;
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
	function pipelineOf(p:Program, state:Int):Int {
		var handle = pipelines[state];
		if (handle != 0)
			return handle;
		var s = p.shader;
		handle = pipelines[state] = graphics.createPipeline({
			shader: p.handle,
			buffers: [
				{stride: 4, instanced: false, attributes: [{slot: s.getAttribute("particleCorner").slot, format: Float1, offset: 0}]},
				{stride: 4, instanced: true, attributes: [{slot: s.getAttribute("particleIndex").slot, format: Float1, offset: 0}]}
			],
			primitive: Triangles,
			indexed: true,
			blend: state == 0 ? COVER : state == 1 ? Blend.ALPHA : Blend.ADDITIVE,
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
