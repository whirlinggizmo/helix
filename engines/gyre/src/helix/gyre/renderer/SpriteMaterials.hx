package helix.gyre.renderer;

import helix.geometry.Aabb3d;
import helix.geometry.MeshData;
import helix.gyre.renderer.GpuMeshes.MeshCopy;
import helix.math.Matrix4;

/** The sprites drawn with a material (`Sprite3d.materialHandle`): each one a part of the models' pass, a square facing the camera,
	so it is shaded as a model's surface is, by the material's values or its surface shader, lit by the scene's lights when the
	material is lit, and drawn in the material's blend: opaque with the opaque models, writing the depth, blended by alpha back to front,
	or added. The square's world matrix is the camera's right and up times the sprite's size, its normal toward the camera, placed at the
	sprite's anchor. The material's texture is drawn when it has one, and the sprite's image otherwise, its region a square of its own
	whose texture coordinates are that region's. Sprites of one material, one texture and one region next to each other in the order are
	one instanced draw, each tinted by its `color`. A sprite with a material doesn't cast shadows, as a sprite doesn't.

	The squares are each renderer's own, created at the first sprite drawn with a material and retained until its renderer's lost
	context. Installed by the first sprite's material, which installs the models' pass, so an application without one doesn't link it. */
@:noCompletion
@:allow(helix.gyre)
class SpriteMaterials {
	// The most squares retained: past it, the squares a frame didn't draw are disposed at the next frame's start, and the squares of a
	// frame that draws more are retained.
	static inline final MOST_SQUARES = 256;

	// The frame's runs: each one's square and texture, a sprite's mesh key its run's index, negated past the models' handles.
	static final runSquares:Array<MeshCopy> = [];
	static final runTextures:Array<Int> = [];
	static var runCount = 0;
	// The frame's sprites' world matrices, reused.
	static final worlds:Array<Matrix4> = [];

	// Installs the sprites with materials in the models' pass, called by each sprite as its material is set.
	static function install():Void {
		if (ModelPass.addSprites == null) {
			ModelPass.install();
			ModelPass.addSprites = add;
		}
	}

	// The sprites placed this frame with a material added to the models' pass as parts: those whose image or material's texture
	// loads, and those outside the camera's frustum, left out.
	static function add(pass:ModelPass, layer:SceneLayer3d):Void {
		var application = layer.scene.owner,
			frustum = layer.camera.drawnFrustum;
		var renderer = pass.renderer;
		var own = renderer.installedSpriteMaterials;
		if (own == null)
			own = renderer.installedSpriteMaterials = new SpriteMaterials(renderer);
		own.frame++;
		if (own.squares.length > MOST_SQUARES)
			own.evict();
		runCount = 0;
		var camera = CameraView.world;
		var rx = camera.m0, ry = camera.m1, rz = camera.m2;
		var ux = camera.m4, uy = camera.m5, uz = camera.m6;
		var fx = camera.m8, fy = camera.m9, fz = camera.m10;
		var r = Math.sqrt(rx * rx + ry * ry + rz * rz),
			u = Math.sqrt(ux * ux + uy * uy + uz * uz),
			f = Math.sqrt(fx * fx + fy * fy + fz * fz);
		if (r > 0) {
			rx /= r;
			ry /= r;
			rz /= r;
		}
		if (u > 0) {
			ux /= u;
			uy /= u;
			uz /= u;
		}
		if (f > 0) {
			fx /= f;
			fy /= f;
			fz /= f;
		}
		var n = 0;
		for (i in 0...SpriteDraws.spriteCount) {
			var sprite = SpriteDraws.sprites[i];
			var handle = sprite.materialHandle;
			if (handle == ResourceHandle.none)
				continue;
			var material = handle.resource;
			if (material == null)
				continue;
			var texture = 0, u0 = 0., v0 = 0., u1 = 1., v1 = 1.;
			if (material.textureHandle != ResourceHandle.none
				|| material.fileImageHandle != ResourceHandle.none
				|| material.fileImageFailed) {
				texture = pass.resolve(material, application);
			} else {
				var image = sprite.imageHandle;
				if (image == ResourceHandle.none)
					texture = pass.white();
				else if (image.failed)
					texture = pass.failed();
				else if (image.ready) {
					texture = renderer.useImages().texture(image);
					var data = image.resource;
					u0 = sprite.regionX / data.width;
					v0 = sprite.regionY / data.height;
					u1 = (sprite.regionX + sprite.regionWidth) / data.width;
					v1 = (sprite.regionY + sprite.regionHeight) / data.height;
				}
			}
			if (texture == 0
				|| material.mapped
				&& material.lit
				&& !pass.mapsReady(material, application)
				|| material.shaderTextures != null
				&& !material.shaderTextures.settled())
				continue;
			var world = SpriteDraws.worlds[i];
			SpriteDraws.sides(sprite, world);
			var edges = SpriteDraws.edges;
			var left = edges[0],
				bottom = edges[1],
				width = edges[2] - left,
				height = edges[3] - bottom;
			if (n == worlds.length)
				worlds.push(new Matrix4());
			var m = worlds[n];
			m.m0 = rx * width;
			m.m1 = ry * width;
			m.m2 = rz * width;
			m.m3 = 0;
			m.m4 = ux * height;
			m.m5 = uy * height;
			m.m6 = uz * height;
			m.m7 = 0;
			m.m8 = fx;
			m.m9 = fy;
			m.m10 = fz;
			m.m11 = 0;
			m.m12 = world.m12 + rx * left + ux * bottom;
			m.m13 = world.m13 + ry * left + uy * bottom;
			m.m14 = world.m14 + rz * left + uz * bottom;
			m.m15 = 1;
			var square = own.squareOf(u0, v0, u1, v1);
			var placed = pass.placeBox(square.bounds, m);
			if (!frustum.intersectsBounds(placed))
				continue;
			n++;
			pass.addPart(square, material, handle.toInt(), texture, null, m, -1, placed, runOf(square, texture), sprite.tint);
		}
	}

	// A sprite's run's key, by its square and its texture: its index in the frame's runs, negated past the models' meshes' handles.
	static function runOf(square:MeshCopy, texture:Int):Int {
		for (k in 0...runCount)
			if (runSquares[k] == square && runTextures[k] == texture)
				return -1 - k;
		runSquares[runCount] = square;
		runTextures[runCount] = texture;
		return -1 - runCount++;
	}

	final graphics:helix.platform.IGraphics;
	// The renderer's squares, each one's region's texture coordinates (4 values: the left, the top, the right and the bottom) and the
	// frame it was last drawn in; and the frame's number.
	final squares:Array<MeshCopy> = [];
	final regions:Array<Float> = [];
	final drawnFrames:Array<Int> = [];
	var frame = 0;

	// A renderer's squares, created by its first sprite drawn with a material, and forgotten after its lost context.
	function new(renderer:Renderer) {
		graphics = renderer.graphics;
		renderer.restores.push(restored);
	}

	// The square of a region, created at its first use: its corners 0 to 1 along x and y, facing +z, its texture coordinates the
	// region's, the top's at the top.
	function squareOf(u0:Float, v0:Float, u1:Float, v1:Float):MeshCopy {
		for (k in 0...squares.length) {
			var at = k * 4;
			if (regions[at] == u0 && regions[at + 1] == v0 && regions[at + 2] == u1 && regions[at + 3] == v1) {
				drawnFrames[k] = frame;
				return squares[k];
			}
		}
		var mesh = new MeshData();
		mesh.positions = [0, 0, 0, 1, 0, 0, 1, 1, 0, 0, 1, 0];
		mesh.normals = [0, 0, 1, 0, 0, 1, 0, 0, 1, 0, 0, 1];
		mesh.texCoords = [u0, v1, u1, v1, u1, v0, u0, v0];
		mesh.indices = [0, 1, 2, 0, 2, 3];
		var square = new MeshCopy(mesh, new Aabb3d().set(0, 0, 0, 1, 1, 0));
		squares.push(square);
		drawnFrames.push(frame);
		regions.push(u0);
		regions.push(v0);
		regions.push(u1);
		regions.push(v1);
		return square;
	}

	// The squares the last frame didn't draw disposed, created again if they are drawn; those it drew are retained, however many.
	function evict():Void {
		var kept = 0;
		for (k in 0...squares.length) {
			var square = squares[k];
			if (drawnFrames[k] < frame - 1) {
				if (square.vertexBuffer != 0) {
					graphics.disposeBuffer(square.vertexBuffer);
					graphics.disposeBuffer(square.indexBuffer);
				}
				continue;
			}
			squares[kept] = square;
			drawnFrames[kept] = drawnFrames[k];
			for (c in 0...4)
				regions[kept * 4 + c] = regions[k * 4 + c];
			kept++;
		}
		for (k in kept...squares.length)
			squares[k] = null;
		squares.resize(kept);
		drawnFrames.resize(kept);
		regions.resize(kept * 4);
	}

	// After a lost context: the platform has disposed every static buffer, and each square's are created again at its next draw.
	function restored():Void
		for (square in squares)
			square.vertexBuffer = square.indexBuffer = 0;
}
