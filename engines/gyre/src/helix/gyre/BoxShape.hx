package helix.gyre;

import helix.geometry.MeshData;
import helix.math.Matrix4;

/** Represents a box, the shape of a `Collider3d` or a `Body3d`.

	```haxe
	var floor = world.root.add(new Collider3d(new BoxShape(40, 1, 40)));
	```

	A collider's box turns with its node. A body's stays upright, each side scaled by its own axis. */
class BoxShape extends BodyShape3d {
	/** Creates a box.

		@param width  The width, along the node's x.
		@param height  The height, along the node's y.
		@param depth  The depth, along the node's z. */
	public function new(width:Float, height:Float, depth:Float) {
		super();
		this.width = width;
		this.height = height;
		this.depth = depth;
	}

	/** Gets or sets the width, along the node's x. The colliders using the shape follow a change. */
	public var width(default, set):Float;

	/** Gets or sets the height, along the node's y. The colliders using the shape follow a change. */
	public var height(default, set):Float;

	/** Gets or sets the depth, along the node's z. The colliders using the shape follow a change. */
	public var depth(default, set):Float;

	function set_width(value:Float):Float {
		changes++;
		return width = value;
	}

	function set_height(value:Float):Float {
		changes++;
		return height = value;
	}

	function set_depth(value:Float):Float {
		changes++;
		return depth = value;
	}

	function place(collider:Collider3d, lx:Float, ly:Float, lz:Float):Void {
		var placed = collider.worldShape;
		var x = collider.tx, y = collider.ty, z = collider.tz;
		if (!(width > 0 && height > 0 && depth > 0))
			placed.valid = false;
		else if (collider.isBody)
			placed.placeBox(x, y, z, width / 2 * lx, 0, 0, 0, height / 2 * ly, 0, 0, 0, depth / 2 * lz);
		else
			placed.placeBox(x, y, z, collider.xx * width / 2, collider.xy * width / 2, collider.xz * width / 2, collider.yx * height / 2,
				collider.yy * height / 2, collider.yz * height / 2, collider.zx * depth / 2, collider.zy * depth / 2, collider.zz * depth / 2);
	}

	function addTriangles(world:Matrix4, positions:Array<Float>, indices:Array<Int>):Void
		if (width > 0 && height > 0 && depth > 0)
			ColliderShape3d.addMesh(MeshData.fromBox(width, height, depth), world, positions, indices);
}
