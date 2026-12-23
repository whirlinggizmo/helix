package helix.gyre;

import helix.geometry.MeshData;
import helix.gyre.collision.WorldShape3d;
import helix.math.Matrix4;

/** Represents the geometry of a `Collider3d`, its middle at the collider's node: `SphereShape`, `BoxShape`, `CapsuleShape3d` or
	`MeshShape3d`. A `Body3d` accepts a `BodyShape3d`, which a mesh isn't.

	A shape is the geometry alone. A collider places it in the layer, with the rules of what it stops. One shape may be shared by many
	colliders, as a mesh is by many models, and a change of its size moves each of them. It is in the node's units, so the node's scale
	applies. */
abstract class ColliderShape3d {
	// Changed each time a size changes, so the colliders using the shape place it again.
	var changes = 0;

	function new() {}

	// The count of changes, read once a step by each collider using the shape.
	function revision():Int
		return changes;

	// The shape placed in the layer's units, from the collider's world matrix (Collider3d.xx to tz) and the lengths of its axes.
	abstract function place(collider:Collider3d, lx:Float, ly:Float, lz:Float):Void;

	// Writes the shapes of a collider whose box is its triangles' (WorldShape3d.MESH) that a box reaches to a list from an index, and
	// returns the list's count: the collider's own, retained from one gather to the next (MeshShape3d).
	function gather(collider:Collider3d, left:Float, bottom:Float, back:Float, right:Float, top:Float, front:Float, out:Array<WorldShape3d>, count:Int):Int
		return count;

	// Writes the shapes of such a collider that a segment from x, y, z by dx, dy, dz reaches, as gather.
	function gatherAlong(collider:Collider3d, x:Float, y:Float, z:Float, dx:Float, dy:Float, dz:Float, out:Array<WorldShape3d>, count:Int):Int
		return count;

	// Whether the shape's triangles are still to come: a mesh's while it loads (NavigationMesh3d).
	function isLoading():Bool
		return false;

	// Adds the shape's triangles, placed by a collider's world matrix, to a navigation mesh's corners, three numbers each, and indices,
	// three for each triangle, counterclockwise from outside.
	abstract function addTriangles(world:Matrix4, positions:Array<Float>, indices:Array<Int>):Void;

	// Adds a mesh's triangles placed by a matrix, turned over when the matrix mirrors them.
	static function addMesh(mesh:MeshData, m:Matrix4, positions:Array<Float>, indices:Array<Int>):Void {
		var first = Std.int(positions.length / 3), vertices = mesh.positions;
		for (i in 0...Std.int(vertices.length / 3)) {
			var x = vertices[3 * i],
				y = vertices[3 * i + 1],
				z = vertices[3 * i + 2];
			positions.push(m.m0 * x + m.m4 * y + m.m8 * z + m.m12);
			positions.push(m.m1 * x + m.m5 * y + m.m9 * z + m.m13);
			positions.push(m.m2 * x + m.m6 * y + m.m10 * z + m.m14);
		}
		var mirrored = m.determinant < 0;
		for (i in 0...Std.int(mesh.indices.length / 3)) {
			indices.push(first + mesh.indices[3 * i]);
			indices.push(first + mesh.indices[3 * i + (mirrored ? 2 : 1)]);
			indices.push(first + mesh.indices[3 * i + (mirrored ? 1 : 2)]);
		}
	}

	// The length of a matrix's axis: 0 for x, 1 for y and 2 for z.
	static function axisLength(m:Matrix4, axis:Int):Float
		return switch axis {
			case 0: Math.sqrt(m.m0 * m.m0 + m.m1 * m.m1 + m.m2 * m.m2);
			case 1: Math.sqrt(m.m4 * m.m4 + m.m5 * m.m5 + m.m6 * m.m6);
			default: Math.sqrt(m.m8 * m.m8 + m.m9 * m.m9 + m.m10 * m.m10);
		};
}
