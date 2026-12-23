package helix.gyre;

import helix.geometry.MeshData;
import helix.gyre.collision.MeshTree3d;
import helix.gyre.collision.WorldShape3d;
import helix.gyre.collision.WorldTriangle3d;
import helix.math.Matrix4;

/** Represents the triangles of a mesh, the shape of a `Collider3d`: a level, a ramp, a building. They are in the collider node's own
	space, as a `Model3d` of the same mesh is drawn, so the node's move, turn and scale apply. A `Body3d` doesn't accept it.

	```haxe
	var level = world.root.add(new Collider3d(new MeshShape3d(levelMeshHandle)));
	```

	Both sides of each triangle stop bodies. Bodies slide along the triangles, walk up slopes to `Body3d.maxSlope`, climb steps to
	`Body3d.stepHeight`, and move with a moving or turning mesh collider, as with any solid. `SceneLayer3d.castRay` and
	`SceneLayer3d.findColliders` meet the triangles, and report the collider.

	The triangles are read once for each mesh, into a tree shared by every collider of the shape, and read again when the handle's mesh
	is replaced (a changed asset loaded again) or another handle is set. Moving the collider doesn't read them again. The shape doesn't
	retain the mesh: a model drawing it, or the scene that created it, does. While the mesh isn't ready, or once it is released, the
	colliders of the shape aren't tested. `Model3d.createMeshColliders` creates them for a model's parts. */
class MeshShape3d extends ColliderShape3d {
	/** Creates a mesh's shape.

		@param meshHandle  The mesh. */
	public function new(meshHandle:ResourceHandle<MeshData>) {
		super();
		this.meshHandle = meshHandle;
	}

	/** Gets or sets the mesh. The colliders using the shape follow a change, once the mesh is ready. */
	public var meshHandle(default, set):ResourceHandle<MeshData>;

	function set_meshHandle(value:ResourceHandle<MeshData>):ResourceHandle<MeshData> {
		changes++;
		return meshHandle = value;
	}

	// The tree of the mesh's triangles, or null while the mesh isn't ready, and the mesh it was read from.
	var tree:Null<MeshTree3d> = null;
	var treeMesh:Null<MeshData> = null;

	// The mesh the handle refers to now, or null while it loads or once it is released.
	function currentMesh():Null<MeshData> {
		var handle = meshHandle.toInt();
		return handle == 0 || ResourceTable.isReleased(handle) ? null : meshHandle.resource;
	}

	// The tree read again when the handle's mesh changed.
	override function revision():Int {
		var mesh = currentMesh();
		if (mesh != treeMesh) {
			treeMesh = mesh;
			tree = mesh != null ? new MeshTree3d(mesh) : null;
			changes++;
		}
		return changes;
	}

	// The collider placed as the box around its triangles in the layer, and the inverse of its matrix retained, to read a box in the mesh's
	// space.
	function place(collider:Collider3d, lx:Float, ly:Float, lz:Float):Void {
		var placed = collider.worldShape;
		placed.placing++;
		if (tree == null || tree.count == 0) {
			placed.valid = false;
			return;
		}
		var xx = collider.xx, xy = collider.xy, xz = collider.xz;
		var yx = collider.yx, yy = collider.yy, yz = collider.yz;
		var zx = collider.zx, zy = collider.zy, zz = collider.zz;
		// The rows of the inverse: the axes' crosses over the determinant.
		var r0x = yy * zz - yz * zy,
			r0y = yz * zx - yx * zz,
			r0z = yx * zy - yy * zx;
		var det = xx * r0x + xy * r0y + xz * r0z;
		if (!(det != 0) || !WorldShape3d.finite(det)) {
			placed.valid = false;
			return;
		}
		var inverse = collider.inverse;
		if (inverse == null)
			inverse = collider.inverse = [for (_ in 0...9) 0.];
		inverse[0] = r0x / det;
		inverse[1] = r0y / det;
		inverse[2] = r0z / det;
		inverse[3] = (zy * xz - zz * xy) / det;
		inverse[4] = (zz * xx - zx * xz) / det;
		inverse[5] = (zx * xy - zy * xx) / det;
		inverse[6] = (xy * yz - xz * yy) / det;
		inverse[7] = (xz * yx - xx * yz) / det;
		inverse[8] = (xx * yy - xy * yx) / det;
		var b = tree.boxes;
		var cx = (b[0] + b[3]) / 2,
			cy = (b[1] + b[4]) / 2,
			cz = (b[2] + b[5]) / 2;
		var hx = (b[3] - b[0]) / 2,
			hy = (b[4] - b[1]) / 2,
			hz = (b[5] - b[2]) / 2;
		placed.placeMesh(xx * cx
			+ yx * cy
			+ zx * cz
			+ collider.tx, xy * cx
			+ yy * cy
			+ zy * cz
			+ collider.ty, xz * cx
			+ yz * cy
			+ zz * cz
			+ collider.tz,
			Math.abs(xx) * hx
			+ Math.abs(yx) * hy
			+ Math.abs(zx) * hz, Math.abs(xy) * hx
			+ Math.abs(yy) * hy
			+ Math.abs(zy) * hz,
			Math.abs(xz) * hx
			+ Math.abs(yz) * hy
			+ Math.abs(zz) * hz);
	}

	// The triangles found by a query.
	static final found:Array<Int> = [];

	// Writes the collider's triangles whose boxes a box in the layer reaches to a list from an index, and returns the list's count.
	override function gather(collider:Collider3d, left:Float, bottom:Float, back:Float, right:Float, top:Float, front:Float, out:Array<WorldShape3d>,
			count:Int):Int {
		var inverse = collider.inverse;
		if (tree == null || inverse == null)
			return count;
		// The box in the mesh's space: the box around the box turned back.
		var wx = (left + right) / 2 - collider.tx,
			wy = (bottom + top) / 2 - collider.ty,
			wz = (back + front) / 2 - collider.tz;
		var hx = (right - left) / 2,
			hy = (top - bottom) / 2,
			hz = (front - back) / 2;
		var cx = inverse[0] * wx + inverse[1] * wy + inverse[2] * wz,
			cy = inverse[3] * wx + inverse[4] * wy + inverse[5] * wz,
			cz = inverse[6] * wx + inverse[7] * wy + inverse[8] * wz;
		var ex = Math.abs(inverse[0]) * hx + Math.abs(inverse[1]) * hy + Math.abs(inverse[2]) * hz,
			ey = Math.abs(inverse[3]) * hx + Math.abs(inverse[4]) * hy + Math.abs(inverse[5]) * hz,
			ez = Math.abs(inverse[6]) * hx + Math.abs(inverse[7]) * hy + Math.abs(inverse[8]) * hz;
		var n = tree.find(cx - ex, cy - ey, cz - ez, cx + ex, cy + ey, cz + ez, found);
		return add(collider, n, out, count);
	}

	// Writes the collider's triangles whose boxes a segment in the layer from x, y, z by dx, dy, dz reaches, as gather.
	override function gatherAlong(collider:Collider3d, x:Float, y:Float, z:Float, dx:Float, dy:Float, dz:Float, out:Array<WorldShape3d>, count:Int):Int {
		var inverse = collider.inverse;
		if (tree == null || inverse == null)
			return count;
		var wx = x - collider.tx, wy = y - collider.ty, wz = z - collider.tz;
		var n = tree.findAlong(inverse[0] * wx + inverse[1] * wy + inverse[2] * wz, inverse[3] * wx + inverse[4] * wy + inverse[5] * wz,
			inverse[6] * wx + inverse[7] * wy + inverse[8] * wz, inverse[0] * dx + inverse[1] * dy + inverse[2] * dz,
			inverse[3] * dx + inverse[4] * dy + inverse[5] * dz, inverse[6] * dx + inverse[7] * dy + inverse[8] * dz, found);
		return add(collider, n, out, count);
	}

	// The triangles found written to the list, each placed in the layer when it wasn't at the collider's placing.
	function add(collider:Collider3d, n:Int, out:Array<WorldShape3d>, count:Int):Int {
		Performance.counting.triangleTestCount += n;
		var placed = collider.worldShape, corners = tree.corners;
		var shapes = placed.triangles, placing = placed.placing;
		if (shapes == null || shapes.length != tree.count)
			shapes = placed.triangles = [for (_ in 0...tree.count) null];
		var xx = collider.xx, xy = collider.xy, xz = collider.xz;
		var yx = collider.yx, yy = collider.yy, yz = collider.yz;
		var zx = collider.zx, zy = collider.zy, zz = collider.zz;
		var tx = collider.tx, ty = collider.ty, tz = collider.tz;
		for (i in 0...n) {
			var t = found[i];
			var shape = shapes[t];
			if (shape == null)
				shape = shapes[t] = new WorldTriangle3d();
			if (shape.placing != placing) {
				shape.placing = placing;
				var c = t * 9;
				var ax = corners[c], ay = corners[c + 1], az = corners[c + 2];
				var bx = corners[c + 3],
					by = corners[c + 4],
					bz = corners[c + 5];
				var dx = corners[c + 6],
					dy = corners[c + 7],
					dz = corners[c + 8];
				shape.placeTriangle(xx * ax
					+ yx * ay
					+ zx * az
					+ tx, xy * ax
					+ yy * ay
					+ zy * az
					+ ty, xz * ax
					+ yz * ay
					+ zz * az
					+ tz,
					xx * bx
					+ yx * by
					+ zx * bz
					+ tx, xy * bx
					+ yy * by
					+ zy * bz
					+ ty, xz * bx
					+ yz * by
					+ zz * bz
					+ tz, xx * dx
					+ yx * dy
					+ zx * dz
					+ tx,
					xy * dx
					+ yy * dy
					+ zy * dz
					+ ty, xz * dx
					+ yz * dy
					+ zz * dz
					+ tz);
			}
			if (!shape.valid)
				continue;
			shape.owner = collider;
			shape.oneWay = collider.oneWay;
			shape.stuck = false;
			if (count < out.length)
				out[count] = shape;
			else
				out.push(shape);
			count++;
		}
		return count;
	}

	override function isLoading():Bool {
		var handle = meshHandle.toInt();
		return handle != 0 && !ResourceTable.isReleased(handle) && !meshHandle.failed && meshHandle.resource == null;
	}

	function addTriangles(world:Matrix4, positions:Array<Float>, indices:Array<Int>):Void {
		revision();
		if (tree == null)
			return;
		var corners = tree.corners, mirrored = world.determinant < 0;
		var first = Std.int(positions.length / 3);
		for (i in 0...3 * tree.count) {
			var x = corners[3 * i],
				y = corners[3 * i + 1],
				z = corners[3 * i + 2];
			positions.push(world.m0 * x + world.m4 * y + world.m8 * z + world.m12);
			positions.push(world.m1 * x + world.m5 * y + world.m9 * z + world.m13);
			positions.push(world.m2 * x + world.m6 * y + world.m10 * z + world.m14);
			// The second and third corners exchanged turn a triangle over.
			indices.push(first + (mirrored && i % 3 != 0 ? i - i % 3 + 3 - i % 3 : i));
		}
	}
}
