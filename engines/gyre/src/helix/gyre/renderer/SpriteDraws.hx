package helix.gyre.renderer;

import helix.geometry.Sphere;
import helix.math.Matrix4;
import helix.platform.Blend;
import helix.services.shaders.Shader;

/** `Sprite3d`'s draws: the walk collects each visible sprite at its drawn world matrix, and the blended pass (`BlendedPass`) draws them
	back to front with the surfaces blended by alpha. A sprite is culled by the sphere it can reach in any facing, and drawn as a record
	of the quad batch (`QuadBatch.addSprite`): its place in the world and its sides along the camera's right and up, its image's region
	and its color. `sprite.vert` places the corners facing the camera, over the quad batch's fragment stage (`quad.frag`), and the sprites
	of one image next to each other in the order are one draw. A sprite's size is its width and height times its world matrix's scale
	along x and y. A sprite without an image is drawn with a white texel, one whose image loads isn't drawn, and one whose image failed
	is drawn solid magenta. A sprite with a material is drawn by the models' pass instead (`SpriteMaterials`).

	Installed by the first `Sprite3d`, which installs the walk and the blended pass, so an application without sprites doesn't link it.
	Cribbed from helix-raylib's sprite runs (`Frame`, `sprite.vs`) and `DrawBillboardPro` (the corners along the camera's right and up). */
@:noCompletion
@:allow(helix.gyre)
class SpriteDraws {
	// The color a sprite is drawn with after its image failed to load.
	static inline final FAILED = 0xffff00ff;

	// The sprites the walk placed this frame, and each one's drawn world matrix.
	static final sprites:Array<helix.gyre.Sprite3d> = [];
	static final worlds:Array<Matrix4> = [];
	static var spriteCount = 0;
	// A sprite's sides along the camera's right and up, in world units, from its place, written by sides: the left, the bottom, the
	// right and the top.
	static final edges:Array<Float> = [0, 0, 0, 0];
	// The sphere a sprite is culled by.
	static var sphere:Null<Sphere> = null;
	// The camera's view and projection of the frame, read as the sprites are added, and its 16 values as the program's uniform reads
	// them.
	static var viewProjection:Null<Matrix4> = null;
	static final matrix:Array<Float> = [for (_ in 0...16) 0.];

	// Installs the sprites' collection in the walk and their draws in the blended pass, called by each sprite as it is created.
	static function install():Void {
		if (SceneWalk.collectSprite == null) {
			BlendedPass.install();
			SceneWalk.collectSprite = collect;
			BlendedPass.addSprites = add;
			BlendedPass.drawSprites = draw;
			BlendedPass.endSprites = end;
			SceneWalk.forgets.push(end);
		}
	}

	// A sprite placed by the walk, at its drawn world matrix.
	static function collect(node:helix.gyre.Node3d, world:Matrix4):Void {
		sprites[spriteCount] = cast node;
		worlds[spriteCount] = world;
		spriteCount++;
	}

	// The sprites forgotten after the blended pass, or as a walk that isn't drawn is replaced.
	static function end():Void {
		for (i in 0...spriteCount) {
			sprites[i] = null;
			worlds[i] = null;
		}
		spriteCount = 0;
	}

	// A sprite's sides written into edges, from its size, its anchor and its world matrix's scale; returns the radius of the sphere they
	// reach in any facing.
	static function sides(sprite:helix.gyre.Sprite3d, world:Matrix4):Float {
		var width = sprite.width * Math.sqrt(world.m0 * world.m0 + world.m1 * world.m1 + world.m2 * world.m2),
			height = sprite.height * Math.sqrt(world.m4 * world.m4 + world.m5 * world.m5 + world.m6 * world.m6);
		var left = -sprite.anchorX * width, bottom = -sprite.anchorY * height;
		edges[0] = left;
		edges[1] = bottom;
		edges[2] = left + width;
		edges[3] = bottom + height;
		var x = Math.max(Math.abs(left), Math.abs(left + width)),
			y = Math.max(Math.abs(bottom), Math.abs(bottom + height));
		return Math.sqrt(x * x + y * y);
	}

	// The sprites placed this frame added to the blended pass, those outside the camera's frustum and those whose image loads left
	// out; a run's key is the sprite's image.
	static function add(renderer:Renderer, layer:SceneLayer3d):Void {
		var frustum = layer.camera.drawnFrustum;
		viewProjection = layer.camera.drawnViewProjection;
		if (frustum == null)
			return;
		var reach = sphere;
		if (reach == null)
			reach = sphere = new Sphere();
		for (i in 0...spriteCount) {
			var sprite = sprites[i], world = worlds[i];
			var handle = sprite.imageHandle;
			if (handle != ResourceHandle.none && !handle.ready && !handle.failed || sprite.materialHandle != ResourceHandle.none)
				continue;
			reach.set(world.m12, world.m13, world.m14, sides(sprite, world));
			if (!frustum.intersectsSphere(reach))
				continue;
			BlendedPass.add(BlendedPass.SPRITE, i, world.m12, world.m13, world.m14, handle.toInt(), 0, false);
		}
	}

	// A run of sprites of one image drawn, by their indices, BlendedPass.runLength of them, through the quad batch.
	static function draw(renderer:Renderer, indices:Array<Int>, additive:Bool):Void {
		var quads = renderer.useQuads();
		for (k in 0...BlendedPass.runLength) {
			var i = indices[k];
			var sprite = sprites[i], world = worlds[i];
			sides(sprite, world);
			var handle = sprite.imageHandle;
			var image = handle.resource;
			var texture = quads.white(), color = sprite.tint;
			var u0 = 0., v0 = 0., u1 = 1., v1 = 1.;
			if (handle != ResourceHandle.none) {
				if (image == null)
					color = FAILED;
				else {
					texture = renderer.useImages().texture(handle);
					var width = image.width, height = image.height;
					var x = sprite.regionX, y = sprite.regionY;
					u0 = x / width;
					v0 = y / height;
					u1 = (x + sprite.regionWidth) / width;
					v1 = (y + sprite.regionHeight) / height;
				}
			}
			quads.addSprite(texture, world.m12, world.m13, world.m14, edges[0], edges[1], edges[2], edges[3], u0, v0, u1, v1, color);
		}
		renderer.useSprites().flush(quads);
	}

	// The sprites' shader: sprite.vert over the quad batch's quad.frag, compiled as the application builds.
	static function shader():Shader
		return Shader.compile("shaders/sprite.vert", "shaders/quad.frag");

	final renderer:Renderer;
	// The program, created at the first draw, and its pipeline, 0 until then.
	var program:Null<Program> = null;
	var pipeline = 0;

	function new(renderer:Renderer) {
		this.renderer = renderer;
	}

	// The program, created at the first draw. Its pipeline, which waits for it, is created by flush.
	function useProgram():Program {
		if (program == null) {
			program = new Program(renderer.graphics, shader());
		}
		return program;
	}

	// The program a sprite is drawn through, visible or not, created: its material's, as a part of the models' pass, or the sprites' own.
	static function needSprite(renderer:Renderer, sprite:Sprite3d, need:LayerNeeds):Void {
		var material = sprite.materialHandle;
		if (material == ResourceHandle.none)
			renderer.useSprites().useProgram();
		else if (material.resource != null)
			renderer.useModelPass().needPart(material.resource, false, 0, false, need);
	}

	// The sprites added to the quad batch drawn: the camera's view and projection and its right and up written into the program.
	function flush(quads:QuadBatch):Void {
		var p = useProgram();
		if (pipeline == 0)
			pipeline = createPipeline(p);
		var camera = CameraView.world;
		viewProjection.toArray(matrix);
		var block = p.blockOf("viewProjection"),
			at = p.offsetOf("viewProjection");
		for (i in 0...16)
			block.setFloat(at + i * 4, matrix[i]);
		writeAxis(p, "spriteRight", camera.m0, camera.m1, camera.m2);
		writeAxis(p, "spriteUp", camera.m4, camera.m5, camera.m6);
		quads.flushThrough(p, pipeline);
	}

	// A camera's axis, normalized, written into a program's uniform.
	static function writeAxis(p:Program, name:String, x:Float, y:Float, z:Float):Void {
		var length = Math.sqrt(x * x + y * y + z * z);
		if (length > 0) {
			x /= length;
			y /= length;
			z /= length;
		}
		var block = p.blockOf(name), at = p.offsetOf(name);
		block.setFloat(at, x);
		block.setFloat(at + 4, y);
		block.setFloat(at + 8, z);
	}

	// The program's pipeline: the quad's corner numbers, then the records as instances, blended by alpha, depth tested and not written,
	// both faces drawn.
	function createPipeline(p:Program):Int {
		var s = p.shader;
		return renderer.graphics.createPipeline({
			shader: p.handle,
			buffers: [
				{stride: 4, instanced: false, attributes: [{slot: s.getAttribute("quadCorner").slot, format: Float1, offset: 0}]},
				{
					stride: QuadBatch.RECORD_BYTES,
					instanced: true,
					attributes: [
						{slot: s.getAttribute("spritePlace").slot, format: Float4, offset: 0},
						{slot: s.getAttribute("spriteSides").slot, format: Float4, offset: 16},
						{slot: s.getAttribute("quadRegion").slot, format: Float4, offset: 32},
						{slot: s.getAttribute("quadColor").slot, format: UByte4Norm, offset: 48}
					]
				}
			],
			primitive: Triangles,
			indexed: true,
			blend: Blend.ALPHA,
			depthTest: LessEqual,
			depthWrite: false,
			cull: None,
			clockwise: false,
			depthOnly: false,
			flip: ViewProjection,
			flipBlockSlot: p.placeOf("viewProjection").blockSlot,
			flipOffset: p.placeOf("viewProjection").offset
		});
	}
}
