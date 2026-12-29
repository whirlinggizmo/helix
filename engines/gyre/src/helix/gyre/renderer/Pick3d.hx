package helix.gyre.renderer;

import helix.geometry.Aabb3d;
import helix.geometry.Frustum;
import helix.geometry.MeshData;
import helix.geometry.Ray3d;
import helix.geometry.RayHit3d;
import helix.math.Matrix4;

/** A 3D layer's picking (`SceneLayer3d.pick` and `pickRay`): the layer's visible nodes walked as the frame's walk places them
	(`SceneWalk.drawn`), without changing what it retains, and the ray tested against each model and sprite (`Node3d.testRay`). The
	nearest hit is retained, and a hit at the same distance replaces it, so the later in the tree's order is returned.

	A model's parts are those the models' pass would draw, in the view or not: a visible part whose mesh, material and texture are ready.
	A posed model's are placed by the skinning's hook (`ModelPass.poseModel`), which computes its skins when the last frame didn't,
	through a frustum around the ray alone, so a model whose box the ray misses isn't placed further. Each part's box is tested, then
	its triangles, in the space of the matrix it is drawn with: a triangle is hit from the side its corners are counterclockwise from
	there, the side drawn of a mirrored part too. The vertices of a part blending its joints are skinned here, once its box is hit.

	Linked by the first `SceneLayer3d.pick` or `pickRay`, so an application without picking doesn't link it or the kinds' tests. */
@:noCompletion
@:allow(helix.gyre)
class Pick3d {
	// How far past a triangle's edge, in the triangle's size, a ray hits it, so a ray at the edge two triangles share doesn't pass
	// between them.
	static inline final EDGE = 1e-9;
	// The square of the sine of the least angle between a ray and a triangle it hits, and of a triangle's least corner.
	static inline final LEAST_ANGLE = 1e-24;
	// Whether a material's surfaces are drawn (drawnAs): not while its texture loads, or magenta after its load failed.
	static inline final NOT_DRAWN = 0;
	static inline final DRAWN = 1;
	static inline final FAILED = 2;

	// The ray in the world, and in the space of the part tested.
	static final ray = new Ray3d();
	static final local = new Ray3d();
	// The frustum around the ray alone, its last plane at the nearest hit so far.
	static final around = new Frustum();
	// The world matrix of the node at each depth of the walk, created as a depth is first reached.
	static final worlds:Array<Matrix4> = [];
	static final inverse = new Matrix4();
	// Where the ray meets a part's box, and a box placed in the world.
	static final boxHit = new RayHit3d();
	static final placedBox = new Aabb3d();
	// The positions of a part's vertices skinned or placed here, retained at their most.
	static final placed:Array<Float> = [];

	// The application of the layer tested, and the fraction of a step its nodes are drawn at.
	static var application:Null<Application> = null;
	static var fraction = 0.;
	// The distances a hit is accepted between, in the ray's direction's lengths: limit is the nearest hit's once one is found.
	static var least = 0.;
	static var limit = 0.;
	// The nearest node hit so far, and its surface's normal.
	static var found:Null<Node3d> = null;
	static var normalX = 0.;
	static var normalY = 0.;
	static var normalZ = 0.;

	// The nearest node drawn at a place in design pixels, or null.
	static function pick(layer:SceneLayer3d, x:Float, y:Float, out:Null<RayHit3d>):Null<Node3d> {
		if (!drawn(layer))
			return null;
		var camera = layer.camera;
		var lens = CameraView.prepare(camera);
		var left = CameraView.left, top = CameraView.top;
		if (x < left || x >= left + CameraView.width || y < top || y >= top + CameraView.height)
			return null;
		var forward = lens.computeRay(0, 0, CameraView.aspect, ray).direction;
		var forwardX = forward.x, forwardY = forward.y, forwardZ = forward.z;
		var direction = camera.computeRay(x, y, ray).direction;
		// The ray's distances at the near and the far planes.
		var along = direction.x * forwardX + direction.y * forwardY + direction.z * forwardZ;
		return find(layer, Math.max(0, camera.near / along), camera.far / along, out);
	}

	// The nearest node a ray hits, or null.
	static function pickRay(layer:SceneLayer3d, from:Ray3d, out:Null<RayHit3d>):Null<Node3d> {
		if (!drawn(layer))
			return null;
		ray.copyFrom(from);
		CameraView.prepare(layer.camera);
		return find(layer, 0, Math.POSITIVE_INFINITY, out);
	}

	// Whether a layer is drawn: visible, in an entered scene.
	static function drawn(layer:SceneLayer3d):Bool {
		var scene = layer.scene;
		return scene != null && scene.owner != null && layer.visible;
	}

	// The nearest node the ray hits between two distances, the hit written into out.
	static function find(layer:SceneLayer3d, from:Float, to:Float, out:Null<RayHit3d>):Null<Node3d> {
		var root = layer.root;
		if (!root.visible || !surround())
			return null;
		application = layer.scene.owner;
		fraction = application.interpolation;
		least = from;
		limit = to;
		found = null;
		visit(root, null, 0);
		var node = found;
		found = null;
		application = null;
		if (node == null || out == null)
			return node;
		out.distance = limit;
		ray.computePoint(limit, out.point);
		out.normal.set(normalX, normalY, normalZ);
		out.triangleIndex = -1;
		return node;
	}

	// A node placed as drawn and tested, then its visible children.
	static function visit(node:Node3d, parent:Null<Matrix4>, depth:Int):Void {
		if (!node.pickable)
			return;
		if (depth >= worlds.length)
			worlds.push(new Matrix4());
		var world = SceneWalk.toMatrix(SceneWalk.drawn(node, fraction), worlds[depth]);
		if (parent != null)
			Matrix4.compose(world, parent, world);
		node.testRay(world);
		for (child in node.children)
			if (child.visible)
				visit(child, world, depth + 1);
	}

	// The frustum around the ray alone: two pairs of opposite planes through it, a plane at its origin and one facing it, infinitely far
	// until a posed model is tested. A slack past a float's rounding retains the boxes the ray touches. False for a ray without a
	// direction.
	static function surround():Bool {
		var d = ray.direction, length = d.length;
		if (!(length > 0))
			return false;
		var x = d.x / length, y = d.y / length, z = d.z / length;
		// A direction square to the ray's, from the axis least along it, then one square to both.
		var ux = 0., uy = 0., uz = 0.;
		if (Math.abs(x) <= Math.abs(y) && Math.abs(x) <= Math.abs(z)) {
			uy = -z;
			uz = y;
		} else if (Math.abs(y) <= Math.abs(z)) {
			ux = z;
			uz = -x;
		} else {
			ux = -y;
			uy = x;
		}
		var across = Math.sqrt(ux * ux + uy * uy + uz * uz);
		ux /= across;
		uy /= across;
		uz /= across;
		plane(0, ux, uy, uz);
		plane(1, -ux, -uy, -uz);
		var vx = y * uz - z * uy, vy = z * ux - x * uz, vz = x * uy - y * ux;
		plane(2, vx, vy, vz);
		plane(3, -vx, -vy, -vz);
		plane(4, x, y, z);
		plane(5, -x, -y, -z);
		return true;
	}

	// A plane of the frustum around the ray, through the ray's origin.
	static function plane(index:Int, x:Float, y:Float, z:Float):Void {
		var planes = around.planes, o = ray.origin, at = index * 4;
		planes[at] = x;
		planes[at + 1] = y;
		planes[at + 2] = z;
		planes[at + 3] = slack() - (x * o.x + y * o.y + z * o.z);
	}

	static function slack():Float {
		var o = ray.origin;
		return 1e-6 * (1 + Math.abs(o.x) + Math.abs(o.y) + Math.abs(o.z));
	}

	// A model's drawn parts tested, at its drawn world matrix.
	static function testModel(model:Model3d, world:Matrix4):Void {
		var shared = model.materialHandle;
		var parts = model.meshes;
		var pass:Null<ModelPass> = null;
		if (model.posing != null && ModelPass.poseModel != null) {
			pass = application.renderer.useModelPass();
			// The last plane at the nearest hit so far.
			var d = ray.direction, o = ray.origin, length = d.length;
			around.planes[23] = slack() + (d.x * o.x + d.y * o.y + d.z * o.z) / length + limit * length;
			ModelPass.poseModel(pass, model, world, around);
		}
		// The matrix the local ray was computed for.
		var space:Null<Matrix4> = null;
		var flat = false;
		for (index in 0...parts.length) {
			var part = parts[index];
			if (!part.visible)
				continue;
			var mesh = part.meshHandle.resource;
			var material = (shared != ResourceHandle.none ? shared : part.materialHandle).resource;
			if (mesh == null || mesh.triangleCount == 0 || material == null)
				continue;
			var bounds = Model3d.boundsOf(part.meshHandle);
			var state = drawnAs(material);
			if (bounds == null || state == NOT_DRAWN)
				continue;
			var matrix = world, blended = false;
			if (model.placer != null) {
				matrix = model.placer.place(index, world, true);
				if (matrix == null)
					continue;
			}
			if (pass != null) {
				var kind = pass.poseKinds[index];
				var placing = kind & ModelPass.PLACING;
				// A skinned surface whose texture failed is drawn magenta in its bind pose.
				if (state != FAILED || placing < ModelPass.PLACED_RIGID) {
					if (kind & ModelPass.COVERED != 0 && pass.coarse == ModelPass.COARSE_OUTSIDE)
						continue;
					matrix = pass.poseWorlds[index];
					blended = placing == ModelPass.PLACED_BLENDED;
					if (blended && pass.coarse != ModelPass.COARSE_INSIDE) {
						pass.hookPart = index;
						bounds = ModelPass.boxPart(pass, model);
					}
				}
			}
			if (matrix != space) {
				space = matrix;
				// A matrix without an inverse flattens what it places, which is then tested in the world.
				flat = matrix.invert(inverse) == null;
				if (flat)
					local.copyFrom(ray);
				else
					ray.transform(inverse, local);
			}
			if (flat) {
				placedBox.makeEmpty();
				Model3d.addBox(bounds, matrix, placedBox);
				bounds = placedBox;
			}
			// A posed part's box isn't computed for a model smaller than the slack of the frustum around the ray.
			var boxed = !blended || pass.coarse != ModelPass.COARSE_INSIDE;
			if (boxed && !meets(bounds))
				continue;
			var positions = mesh.positions;
			if (blended) {
				skin(model, index, mesh);
				positions = placed;
			}
			if (flat) {
				place(positions, mesh.vertexCount, matrix);
				positions = placed;
			}
			testMesh(model, mesh, positions, flat ? null : matrix);
		}
	}

	// Whether a material's surfaces are drawn, as the models' pass resolves its textures (drawnAs), and by its base color's alone
	// (colorDrawnAs).
	static function drawnAs(material:Material3d):Int {
		var drawn = colorDrawnAs(material);
		return drawn == DRAWN
			&& material.mapped
			&& material.lit
			&& !(mapReady(material.metallicRoughnessImageHandle)
				&& mapReady(material.normalImageHandle)
				&& mapReady(material.occlusionImageHandle)
				&& mapReady(material.emissiveImageHandle)) ? NOT_DRAWN : drawn;
	}

	// Whether a texture besides the base color's doesn't delay the surface: without one, once it is loaded, or after its load failed.
	static function mapReady(texture:ResourceHandle<helix.services.images.ImageData>):Bool
		return texture == ResourceHandle.none || texture.ready || texture.failed;

	static function colorDrawnAs(material:Material3d):Int {
		var texture = material.imageHandle;
		if (texture != ResourceHandle.none)
			return texture.failed ? FAILED : texture.ready ? DRAWN : NOT_DRAWN;
		if (material.fileImageHandle != ResourceHandle.none)
			return material.fileImageHandle.resource != null ? DRAWN : NOT_DRAWN;
		return material.fileImageFailed ? FAILED : DRAWN;
	}

	// Whether the local ray meets a box at most as far as the nearest hit so far.
	static function meets(bounds:Aabb3d):Bool {
		if (local.intersectBounds(bounds, boxHit) == null)
			return false;
		var o = local.origin;
		return boxHit.distance <= limit || bounds.contains(o.x, o.y, o.z);
	}

	// A part's vertices skinned into placed, in the model's space: each moved by its joints' skin matrices by its weights over their sum.
	static function skin(model:Model3d, index:Int, mesh:MeshData):Void {
		var skeleton:ModelSkeleton = cast model.posing;
		var matrices = skeleton.skinnings[skeleton.data.meshSkinIndices[index]];
		var positions = mesh.positions,
			joints = mesh.jointIndices,
			weights = mesh.weights;
		for (v in 0...mesh.vertexCount) {
			var x = positions[v * 3],
				y = positions[v * 3 + 1],
				z = positions[v * 3 + 2];
			var sum = 0., px = 0., py = 0., pz = 0.;
			for (k in 0...4) {
				var weight = weights[v * 4 + k], joint = joints[v * 4 + k];
				if (!(weight > 0) || joint >= matrices.length)
					continue;
				var m = matrices[joint];
				sum += weight;
				px += weight * (m.m0 * x + m.m4 * y + m.m8 * z + m.m12);
				py += weight * (m.m1 * x + m.m5 * y + m.m9 * z + m.m13);
				pz += weight * (m.m2 * x + m.m6 * y + m.m10 * z + m.m14);
			}
			if (sum > 0) {
				px /= sum;
				py /= sum;
				pz /= sum;
			}
			placed[v * 3] = px;
			placed[v * 3 + 1] = py;
			placed[v * 3 + 2] = pz;
		}
	}

	// Vertices placed in the world by a matrix, into placed, which they may be read from.
	static function place(positions:Array<Float>, count:Int, m:Matrix4):Void
		for (v in 0...count) {
			var x = positions[v * 3],
				y = positions[v * 3 + 1],
				z = positions[v * 3 + 2];
			placed[v * 3] = m.m0 * x + m.m4 * y + m.m8 * z + m.m12;
			placed[v * 3 + 1] = m.m1 * x + m.m5 * y + m.m9 * z + m.m13;
			placed[v * 3 + 2] = m.m2 * x + m.m6 * y + m.m10 * z + m.m14;
		}

	// A part's triangles tested against the local ray: Möller and Trumbore's test, from a triangle's front alone. The matrix places the
	// positions in the world, null for positions already there.
	static function testMesh(model:Model3d, mesh:MeshData, p:Array<Float>, matrix:Null<Matrix4>):Void {
		var indices = mesh.indices;
		var origin = local.origin, direction = local.direction;
		var ox = origin.x, oy = origin.y, oz = origin.z;
		var dx = direction.x, dy = direction.y, dz = direction.z;
		var dd = dx * dx + dy * dy + dz * dz;
		var nearest = limit, hit = -1;
		for (k in 0...mesh.triangleCount) {
			var a = k * 3, b = a + 1, c = a + 2;
			if (indices != null) {
				a = indices[a];
				b = indices[b];
				c = indices[c];
			}
			a *= 3;
			b *= 3;
			c *= 3;
			var ax = p[a], ay = p[a + 1], az = p[a + 2];
			var e1x = p[b] - ax, e1y = p[b + 1] - ay, e1z = p[b + 2] - az;
			var e2x = p[c] - ax, e2y = p[c + 1] - ay, e2z = p[c + 2] - az;
			var px = dy * e2z - dz * e2y,
				py = dz * e2x - dx * e2z,
				pz = dx * e2y - dy * e2x;
			var det = e1x * px + e1y * py + e1z * pz;
			// Below 0 from the back, and not a number for positions that aren't there.
			if (!(det > 0))
				continue;
			var edge = det * EDGE;
			var tx = ox - ax, ty = oy - ay, tz = oz - az;
			var u = tx * px + ty * py + tz * pz;
			if (u < -edge || u > det + edge)
				continue;
			var qx = ty * e1z - tz * e1y,
				qy = tz * e1x - tx * e1z,
				qz = tx * e1y - ty * e1x;
			var v = dx * qx + dy * qy + dz * qz;
			if (v < -edge || u + v > det + edge)
				continue;
			var t = (e2x * qx + e2y * qy + e2z * qz) / det;
			if (!(t >= least && t <= nearest))
				continue;
			// Along the triangle, or a triangle without an area, to a float's precision.
			if (det * det <= LEAST_ANGLE * dd * (e1x * e1x + e1y * e1y + e1z * e1z) * (e2x * e2x + e2y * e2y + e2z * e2z))
				continue;
			nearest = t;
			hit = k;
		}
		if (hit < 0)
			return;
		found = model;
		limit = nearest;
		var a = hit * 3, b = a + 1, c = a + 2;
		if (indices != null) {
			a = indices[a];
			b = indices[b];
			c = indices[c];
		}
		a *= 3;
		b *= 3;
		c *= 3;
		var e1x = p[b] - p[a],
			e1y = p[b + 1] - p[a + 1],
			e1z = p[b + 2] - p[a + 2];
		var e2x = p[c] - p[a],
			e2y = p[c + 1] - p[a + 1],
			e2z = p[c + 2] - p[a + 2];
		var m = matrix;
		if (m == null)
			face(e1x, e1y, e1z, e2x, e2y, e2z);
		else
			face(m.m0 * e1x
				+ m.m4 * e1y
				+ m.m8 * e1z, m.m1 * e1x
				+ m.m5 * e1y
				+ m.m9 * e1z, m.m2 * e1x
				+ m.m6 * e1y
				+ m.m10 * e1z,
				m.m0 * e2x
				+ m.m4 * e2y
				+ m.m8 * e2z, m.m1 * e2x
				+ m.m5 * e2y
				+ m.m9 * e2z, m.m2 * e2x
				+ m.m6 * e2y
				+ m.m10 * e2z);
	}

	// The hit's normal, from two edges of the surface in the world: square to both, toward the ray's origin.
	static function face(e1x:Float, e1y:Float, e1z:Float, e2x:Float, e2y:Float, e2z:Float):Void {
		var x = e1y * e2z - e1z * e2y,
			y = e1z * e2x - e1x * e2z,
			z = e1x * e2y - e1y * e2x;
		var length = Math.sqrt(x * x + y * y + z * z);
		var d = ray.direction;
		var scale = length > 0 ? (x * d.x + y * d.y + z * d.z > 0 ? -1 : 1) / length : 0;
		normalX = x * scale;
		normalY = y * scale;
		normalZ = z * scale;
	}

	// A sprite's rectangle tested from both sides, at its drawn world matrix: its sides along the drawn camera's right and up.
	static function testSprite(sprite:Sprite3d, world:Matrix4):Void {
		if (!isSpriteDrawn(sprite))
			return;
		SpriteDraws.sides(sprite, world);
		var edges = SpriteDraws.edges;
		var left = edges[0], bottom = edges[1];
		var width = edges[2] - left, height = edges[3] - bottom;
		var camera = CameraView.world;
		var rx = camera.m0, ry = camera.m1, rz = camera.m2;
		var ux = camera.m4, uy = camera.m5, uz = camera.m6;
		var r = Math.sqrt(rx * rx + ry * ry + rz * rz),
			u = Math.sqrt(ux * ux + uy * uy + uz * uz);
		rx /= r;
		ry /= r;
		rz /= r;
		ux /= u;
		uy /= u;
		uz /= u;
		var o = ray.origin, d = ray.direction;
		var dx = d.x, dy = d.y, dz = d.z;
		// The rectangle's bottom left corner from the ray's origin, and its two sides.
		var tx = o.x - world.m12 - rx * left - ux * bottom,
			ty = o.y - world.m13 - ry * left - uy * bottom,
			tz = o.z - world.m14 - rz * left - uz * bottom;
		rx *= width;
		ry *= width;
		rz *= width;
		ux *= height;
		uy *= height;
		uz *= height;
		var px = dy * uz - dz * uy,
			py = dz * ux - dx * uz,
			pz = dx * uy - dy * ux;
		var det = rx * px + ry * py + rz * pz;
		if (det * det <= LEAST_ANGLE * (dx * dx + dy * dy + dz * dz) * width * width * height * height)
			return;
		var across = (tx * px + ty * py + tz * pz) / det;
		var qx = ty * rz - tz * ry,
			qy = tz * rx - tx * rz,
			qz = tx * ry - ty * rx;
		var up = (dx * qx + dy * qy + dz * qz) / det;
		var t = (ux * qx + uy * qy + uz * qz) / det;
		if (!(across >= 0 && across <= 1 && up >= 0 && up <= 1 && t >= least && t <= limit))
			return;
		found = sprite;
		limit = t;
		face(rx, ry, rz, ux, uy, uz);
	}

	// Whether a sprite is drawn, as its image's or its material's loads are.
	static function isSpriteDrawn(sprite:Sprite3d):Bool {
		if (sprite.materialHandle != ResourceHandle.none) {
			var material = sprite.materialHandle.resource;
			if (material == null)
				return false;
			if (material.imageHandle != ResourceHandle.none || material.fileImageHandle != ResourceHandle.none || material.fileImageFailed)
				return drawnAs(material) != NOT_DRAWN;
		}
		var image = sprite.imageHandle;
		return image == ResourceHandle.none || image.ready || image.failed;
	}
}
