// helix-recast's size ladder (tools/gen_sizes.py): each rung adds one thing to the one before; this one the whole library: a mesh built and a path found.
import helix.math.Vector3;
import helix.recast.NavigationMeshData;
import helix.recast.NavigationPath3d;
import helix.recast.Recast;

/** An application on helix-recast alone, constructing only what it uses. */
@:adds("helix.recast.NavigationMesh3dOptions", "helix.recast.NavigationMeshData", "helix.recast.NavigationPath3d", "helix.recast.Recast",
	"helix.recast.internal.Io", "helix.math.Vector3", "helix.math.Trig")
class Main {
	static function main():Void {
		Recast.loadAsync(() -> {
			var data = NavigationMeshData.fromTriangles([-8, 0, 6, 8, 0, 6, 8, 0, -6], [0, 1, 2], {radius: .4, height: 1.8});
			var path = new NavigationPath3d();
			if (data != null && data.findPath(new Vector3(2, 0, 4), new Vector3(6, 0, 0), path))
				trace(path.getCorner(path.cornerCount - 1));
		});
	}
}
