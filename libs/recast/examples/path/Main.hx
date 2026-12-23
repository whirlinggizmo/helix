import helix.math.Vector3;
import helix.recast.NavigationMeshData;
import helix.recast.NavigationPath3d;
import helix.recast.Recast;

/** A path around a wall, its corners printed: a floor of 16 by 12 with a wall from its back edge, with helix-recast alone. */
class Main {
	static final positions:Array<Float> = [];
	static final indices:Array<Int> = [];

	static function main():Void {
		// The floor, then the wall's front, back, left and right, each counterclockwise as seen from outside.
		quad([-8, 0, 6, 8, 0, 6, 8, 0, -6, -8, 0, -6]);
		quad([-.25, 0, 3, .25, 0, 3, .25, 3, 3, -.25, 3, 3]);
		quad([.25, 0, -6, -.25, 0, -6, -.25, 3, -6, .25, 3, -6]);
		quad([-.25, 0, -6, -.25, 0, 3, -.25, 3, 3, -.25, 3, -6]);
		quad([.25, 0, 3, .25, 0, -6, .25, 3, -6, .25, 3, 3]);
		Recast.loadAsync(() -> {
			var data = NavigationMeshData.fromTriangles(positions, indices, {radius: .4, height: 1.8});
			var path = new NavigationPath3d();
			if (data.findPath(new Vector3(-5, 0, 0), new Vector3(5, 0, 0), path))
				for (i in 0...path.cornerCount) {
					var corner = path.getCorner(i);
					trace('${rounded(corner.x)}, ${rounded(corner.z)}');
				}
			data.dispose();
		});
	}

	static function quad(corners:Array<Float>):Void {
		var first = Std.int(positions.length / 3);
		for (value in corners)
			positions.push(value);
		for (i in [0, 1, 2, 0, 2, 3])
			indices.push(first + i);
	}

	static function rounded(value:Float):Float
		return Math.round(value * 100) / 100;
}
