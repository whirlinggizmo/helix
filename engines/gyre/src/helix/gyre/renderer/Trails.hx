package helix.gyre.renderer;

import haxe.io.Bytes;
import helix.gyre.Performance;
import helix.gyre.Trail3d;
import helix.gyre.renderer.Program.UniformPlace;
import helix.math.Matrix4;
import helix.math.Vector3;
import helix.platform.Blend;
import helix.platform.BlendFactor;
import helix.platform.BlendOperation;
import helix.platform.Sampling;
import helix.services.shaders.Shader;

/** The trails' ribbons and their draws. Each frame, after the scene's animations, every trail in the current scene's layers records where
	its edge is drawn, forgets what is older than its lifetime, and computes its ribbon's triangles: between two records, each end of the
	edge follows a cubic curve through them and those beside them, in steps of a few degrees, so a swing recorded a few times is an arc.
	Colors are blended by age. The blended pass (`BlendedPass`) draws each trail in the camera's frustum as one draw through `trail.vert`
	and `trail.frag`, its triangles appended to a stream buffer.

	Installed by the first `Trail3d`, so an application without a trail doesn't link it. */
@:noCompletion
@:allow(helix.gyre)
class Trails {
	// A record's floats: when, the base (3), the tip (3), and 1 when it is joined to the record before it.
	static inline final SAMPLE = 8;
	static inline final JOINED = 7;
	// A vertex's bytes: its place, and its color as four bytes.
	static inline final VERTEX_BYTES = 16;
	// The most a ribbon turns within a step, in radians, and the most steps between two records.
	static inline final TURN = .07;
	static inline final MOST_STEPS = 16;

	// Every trail created and not disposed.
	static final trails:Array<Trail3d> = [];
	// The trails the walk placed this frame.
	static final placed:Array<Trail3d> = [];
	static var placedCount = 0;
	static var viewProjection:Null<Matrix4> = null;
	static final matrix:Array<Float> = [for (_ in 0...16) 0.];
	// Scratch values, reused.
	static final world = new Matrix4();
	static final end = new Vector3();
	// The edge at the last two steps of a ribbon: its base and its tip.
	static final from:Array<Float> = [0, 0, 0, 0, 0, 0];
	static final to:Array<Float> = [0, 0, 0, 0, 0, 0];

	static function install():Void {
		if (SceneWalk.collectTrail == null) {
			BlendedPass.install();
			SceneWalk.collectTrail = collect;
			BlendedPass.addTrails = add;
			BlendedPass.drawTrails = draw;
			BlendedPass.endTrails = forget;
			SceneWalk.forgets.push(forget);
			var others = Application.advanceEmitters;
			Application.advanceEmitters = others == null ? advanceAll : scene -> {
				others(scene);
				advanceAll(scene);
			};
		}
	}

	// The trails of the current scene's layers advanced by the frame's game seconds, or its real seconds for one running Always. A
	// disposed one is forgotten.
	static function advanceAll(scene:Scene):Void {
		var application = scene.owner;
		if (application == null)
			return;
		var delta = application.gameDelta,
			realDelta = application.frameTime.realDelta;
		var kept = 0;
		for (i in 0...trails.length) {
			var t = trails[i];
			if (t.disposed)
				continue;
			trails[kept++] = t;
			if (!t.inScene(scene))
				continue;
			var seconds = t.effectiveProcessMode() == Always ? realDelta : delta;
			if (seconds > 0)
				advance(t, seconds, SceneWalk.drawnWorld(t, SceneWalk.fraction, world));
		}
		trails.resize(kept);
	}

	// A trail advanced by a time: its edge recorded at its world matrix while it emits, the records past its lifetime forgotten but for
	// the one its oldest part starts from, and its triangles computed.
	static function advance(t:Trail3d, seconds:Float, world:Matrix4):Void {
		t.clock += seconds;
		if (t.emitting)
			record(t, world);
		var s = t.samples, expiry = t.clock - t.lifetime, first = 0;
		while (first < t.sampleCount
			&& s[first * SAMPLE] <= expiry
			&& (first + 1 == t.sampleCount || s[(first + 1) * SAMPLE] <= expiry || s[(first + 1) * SAMPLE + JOINED] == 0))
			first++;
		if (first > 0) {
			// The last record is retained while it emits, as the next is joined to it.
			if (first == t.sampleCount && t.emitting)
				first--;
			for (i in first * SAMPLE...t.sampleCount * SAMPLE)
				s[i - first * SAMPLE] = s[i];
			t.sampleCount -= first;
		}
		build(t, expiry);
	}

	static function record(t:Trail3d, world:Matrix4):Void {
		var s = t.samples, at = t.sampleCount * SAMPLE;
		world.transformPoint(t.base.x, t.base.y, t.base.z, end);
		var x = end.x, y = end.y, z = end.z;
		world.transformPoint(t.tip.x, t.tip.y, t.tip.z, end);
		if (t.joined && t.sampleCount > 0) {
			// An edge at rest is one record, its time the last at which it was there.
			var last = at - SAMPLE;
			if (s[last + 1] == x && s[last + 2] == y && s[last + 3] == z && s[last + 4] == end.x && s[last + 5] == end.y && s[last + 6] == end.z) {
				s[last] = t.clock;
				return;
			}
		}
		s[at] = t.clock;
		s[at + 1] = x;
		s[at + 2] = y;
		s[at + 3] = z;
		s[at + 4] = end.x;
		s[at + 5] = end.y;
		s[at + 6] = end.z;
		s[at + JOINED] = t.joined ? 1 : 0;
		t.sampleCount++;
		t.joined = true;
	}

	// A trail's triangles computed, from the part that reaches its lifetime now to the edge.
	static function build(t:Trail3d, expiry:Float):Void {
		t.vertexCount = 0;
		t.reach.makeEmpty();
		if (!(t.lifetime > 0))
			return;
		var s = t.samples;
		for (i in 1...t.sampleCount) {
			var b = i * SAMPLE, a = b - SAMPLE;
			if (s[b + JOINED] == 0 || s[b] <= expiry)
				continue;
			// The records beside the two, or -1 at the ribbon's ends.
			var before = s[a + JOINED] != 0 && i > 1 ? a - SAMPLE : -1;
			var after = i + 1 < t.sampleCount && s[b + SAMPLE + JOINED] != 0 ? b + SAMPLE : -1;
			var steps = stepsBetween(s, before, a, b);
			var span = s[b] - s[a];
			var start = s[a] < expiry ? (expiry - s[a]) / span : 0.;
			edgeAt(s, before, a, b, after, start, from);
			var fromAge = (t.clock - s[a] - start * span) / t.lifetime;
			for (k in 1...steps + 1) {
				var u = start + (1 - start) * k / steps;
				edgeAt(s, before, a, b, after, u, to);
				var age = (t.clock - s[a] - u * span) / t.lifetime;
				addQuad(t, colorAt(t, fromAge), colorAt(t, age));
				for (c in 0...6)
					from[c] = to[c];
				fromAge = age;
			}
		}
	}

	// How many steps the ribbon is drawn in between two records: by how far the edge turns between them, and its way since the record
	// before.
	static function stepsBetween(s:Array<Float>, before:Int, a:Int, b:Int):Int {
		var turn = angle(s[a + 4]
			- s[a + 1], s[a + 5]
			- s[a + 2], s[a + 6]
			- s[a + 3], s[b + 4]
			- s[b + 1], s[b + 5]
			- s[b + 2], s[b + 6]
			- s[b + 3]);
		if (before >= 0)
			turn = Math.max(turn,
				angle(s[a + 4]
					- s[before + 4], s[a + 5]
					- s[before + 5], s[a + 6]
					- s[before + 6], s[b + 4]
					- s[a + 4], s[b + 5]
					- s[a + 5],
					s[b + 6]
					- s[a + 6]));
		var steps = Math.ceil(turn / TURN);
		return steps < 1 ? 1 : steps > MOST_STEPS ? MOST_STEPS : steps;
	}

	static function angle(ax:Float, ay:Float, az:Float, bx:Float, by:Float, bz:Float):Float {
		var lengths = Math.sqrt((ax * ax + ay * ay + az * az) * (bx * bx + by * by + bz * bz));
		if (lengths == 0)
			return 0;
		var cosine = (ax * bx + ay * by + az * bz) / lengths;
		return cosine >= 1 ? 0 : Math.acos(cosine > -1 ? cosine : -1);
	}

	// The edge a share of the way between two records written into out: each of its ends on the cubic curve through them, whose slope at
	// each is the way between the records beside it over their time, and at an end of the ribbon the slope that bends it evenly.
	static function edgeAt(s:Array<Float>, before:Int, a:Int, b:Int, after:Int, u:Float, out:Array<Float>):Void {
		var span = s[b] - s[a];
		var u2 = u * u, u3 = u2 * u;
		var toB = 3 * u2 - 2 * u3, slopeA = u3 - 2 * u2 + u, slopeB = u3 - u2;
		for (c in 0...6) {
			var p = s[a + 1 + c], q = s[b + 1 + c], way = q - p;
			var m = before >= 0 ? (q - s[before + 1 + c]) / (s[b] - s[before]) * span : way;
			var n = after >= 0 ? (s[after + 1 + c] - p) / (s[after] - s[a]) * span : way;
			if (before < 0 && after >= 0)
				m = 2 * way - n;
			else if (after < 0 && before >= 0)
				n = 2 * way - m;
			out[c] = p + way * toB + m * slopeA + n * slopeB;
		}
	}

	// A trail's color at an age, 0 to 1, as the four bytes red, green, blue and alpha of a little-endian word.
	static function colorAt(t:Trail3d, age:Float):Int {
		var a = t.color, b = t.endColor;
		var u = age > 0 ? (age < 1 ? age : 1) : 0;
		return mix(a >>> 24, b >>> 24,
			u) << 24 | mix(a & 0xff, b & 0xff, u) << 16 | mix((a >> 8) & 0xff, (b >> 8) & 0xff, u) << 8 | mix((a >> 16) & 0xff, (b >> 16) & 0xff, u);
	}

	static inline function mix(a:Int, b:Int, u:Float):Int
		return Std.int(a + (b - a) * u + .5);

	// The two triangles between the last two edges added to a trail's.
	static function addQuad(t:Trail3d, fromColor:Int, toColor:Int):Void {
		var bytes = t.vertices, at = t.vertexCount * VERTEX_BYTES;
		if (bytes == null || at + 6 * VERTEX_BYTES > bytes.length) {
			var larger = Bytes.alloc(bytes == null ? 128 * 6 * VERTEX_BYTES : bytes.length * 2);
			if (bytes != null)
				larger.blit(0, bytes, 0, at);
			bytes = t.vertices = larger;
		}
		write(t, bytes, at, from, 0, fromColor);
		write(t, bytes, at + VERTEX_BYTES, from, 3, fromColor);
		write(t, bytes, at + 2 * VERTEX_BYTES, to, 3, toColor);
		write(t, bytes, at + 3 * VERTEX_BYTES, from, 0, fromColor);
		write(t, bytes, at + 4 * VERTEX_BYTES, to, 3, toColor);
		write(t, bytes, at + 5 * VERTEX_BYTES, to, 0, toColor);
		t.vertexCount += 6;
	}

	static function write(t:Trail3d, bytes:Bytes, at:Int, edge:Array<Float>, end:Int, color:Int):Void {
		var x = edge[end], y = edge[end + 1], z = edge[end + 2];
		bytes.setFloat(at, x);
		bytes.setFloat(at + 4, y);
		bytes.setFloat(at + 8, z);
		bytes.setInt32(at + 12, color);
		t.reach.expand(x, y, z);
	}

	// A trail placed by the walk.
	static function collect(node:helix.gyre.Node3d):Void
		placed[placedCount++] = cast node;

	// The trails forgotten after the blended pass, or as a walk that isn't drawn is replaced.
	static function forget():Void {
		for (i in 0...placedCount)
			placed[i] = null;
		placedCount = 0;
	}

	// The placed trails with a ribbon in the camera's frustum added to the blended pass, by their blend, each a draw of its own.
	static function add(renderer:Renderer, layer:SceneLayer3d):Void {
		var frustum = layer.camera.drawnFrustum;
		viewProjection = layer.camera.drawnViewProjection;
		if (frustum == null)
			return;
		for (i in 0...placedCount) {
			var t = placed[i];
			if (t.vertexCount == 0 || !frustum.intersectsBounds(t.reach))
				continue;
			if (t.blend == Opaque)
				BlendedPass.addCovering(BlendedPass.TRAIL, i, i);
			else
				BlendedPass.add(BlendedPass.TRAIL, i, t.reach.centerX, t.reach.centerY, t.reach.centerZ, i, 0, t.blend == Add);
		}
	}

	// A run of trails drawn, by their indices, BlendedPass.runLength of them.
	static function draw(renderer:Renderer, indices:Array<Int>, additive:Bool):Void {
		if (renderer.installedTrails == null)
			renderer.installedTrails = new Trails(renderer);
		for (k in 0...BlendedPass.runLength)
			renderer.installedTrails.drawTrail(placed[indices[k]]);
	}

	final graphics:helix.platform.IGraphics;
	// The program, its uniform, and its pipelines by blend state (0 opaque, 1 by alpha, 2 added), 0 until first used. A lost context
	// creates them and the stream buffer again under their handles.
	final program:Program;
	final placeViewProjection:UniformPlace;
	final pipelines = [0, 0, 0];
	// The stream buffer the frame's triangles are appended to, its capacity and the bytes appended this frame, and the buffers a larger
	// one replaced, disposed at the next frame's start.
	var capacity = 0;
	var appended = 0;
	final retired:Array<Int> = [];
	final buffers = [0];
	final offsets = [0];
	final textures:Array<Int> = [];
	final samplings:Array<Sampling> = [];

	function new(renderer:Renderer) {
		graphics = renderer.graphics;
		program = new Program(graphics, Shader.compile("shaders/trail.vert", "shaders/trail.frag"));
		placeViewProjection = program.placeOf("viewProjection");
		renderer.starts.push(startFrame);
	}

	function startFrame():Void {
		for (b in retired)
			graphics.disposeBuffer(b);
		retired.resize(0);
		appended = 0;
	}

	function drawTrail(t:Trail3d):Void {
		var bytes = t.vertexCount * VERTEX_BYTES;
		if (appended + bytes > capacity) {
			if (buffers[0] != 0)
				retired.push(buffers[0]);
			capacity = Std.int(Math.max(t.vertices.length, capacity * 2));
			buffers[0] = graphics.createBuffer(capacity);
			appended = 0;
		}
		appended += bytes;
		offsets[0] = graphics.appendBuffer(buffers[0], t.vertices, bytes);
		viewProjection.toArray(matrix);
		for (i in 0...16)
			placeViewProjection.bytes.setFloat(placeViewProjection.offset + i * 4, matrix[i]);
		var state = switch t.blend {
			case Opaque: 0;
			case Alpha: 1;
			case Add: 2;
		};
		graphics.draw(pipelineOf(state), buffers, offsets, 0, 0, t.vertexCount, 0, 1, textures, samplings, program.uniforms);
		Performance.countDraw(t.vertexCount, 1);
	}

	// The pipeline of a blend state, created at its first use: depth tested, the depth written by an opaque trail alone, both faces drawn.
	function pipelineOf(state:Int):Int {
		if (pipelines[state] != 0)
			return pipelines[state];
		var s = program.shader;
		return pipelines[state] = graphics.createPipeline({
			shader: program.handle,
			buffers: [
				{
					stride: VERTEX_BYTES,
					instanced: false,
					attributes: [
						{slot: s.getAttribute("vertexPosition").slot, format: Float3, offset: 0},
						{slot: s.getAttribute("vertexColor").slot, format: UByte4Norm, offset: 12}
					]
				}
			],
			primitive: Triangles,
			indexed: false,
			blend: state == 0 ? new Blend(BlendFactor.One, BlendFactor.Zero, BlendOperation.Add, BlendFactor.Zero,
				BlendFactor.One) : state == 1 ? Blend.ALPHA : Blend.ADDITIVE,
			depthTest: LessEqual,
			depthWrite: state == 0,
			cull: None,
			clockwise: false,
			depthOnly: false,
			flip: ViewProjection,
			flipBlockSlot: program.placeOf("viewProjection").blockSlot,
			flipOffset: program.placeOf("viewProjection").offset
		});
	}
}
