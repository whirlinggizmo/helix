package helix.gyre;

import helix.log.Log;
import helix.math.Vector3;
import helix.recast.NavigationCrowd;
import helix.recast.NavigationMesh3dOptions;
import helix.recast.NavigationMeshData;
import helix.recast.NavigationPath3d;
import helix.recast.Recast;

/** Represents where a body of one size may walk in a level, and the paths there, around walls and up stairs and ramps: a hero sent to
	a place clicked, a monster chasing it.

	It is built from the solid colliders at and under a node, so a path leads around whatever stops a body.

	```haxe
	var navigation = new NavigationMesh3d(level, {radius: 0.35, height: 1.8, stepHeight: 0.4});
	var path = new NavigationPath3d();

	// When a place is clicked:
	if (navigation.findPath(hero.transform.position, clicked, path))
		corner = 1;
	```

	A `NavigationAgent3d` moves a body along such a path, around the other agents.

	Triggers, one-way colliders, disabled colliders, and bodies with what is under them are left out. The colliders' groups aren't
	considered. It is built once the colliders' meshes are loaded, and it isn't built again when a collider moves or is added (`rebuild`).
	It is disposed with its node.

	The paths are found by Recast and Detour, through helix-recast. A page fetches its module, `recast.wasm`, which the build copies beside
	it with a line in its hxml: `--macro helix.recast.Recast.copyWasm("web")`. An application that doesn't create a navigation mesh doesn't
	include it. */
@:access(helix.gyre.ColliderShape3d)
class NavigationMesh3d {
	/** Creates a navigation mesh, which is built during the next frame, or once the module and the meshes under the node are loaded.

		@param level  The node whose colliders it is built from, its own included.
		@param options  The size of the body it is for. A radius or a height that isn't above 0 throws. */
	public function new(level:Node3d, options:NavigationMesh3dOptions) {
		if (!(options.radius > 0 && options.height > 0))
			throw 'navigation mesh: the radius and the height must be above 0, not ${options.radius} and ${options.height}';
		this.level = level;
		this.options = options;
		live.push(this);
		Application.buildNavigation = buildAll;
		load();
	}

	/** Gets a value indicating whether it is built, so paths are found. It stays true while it is built again: paths are found on the
		earlier one until then. */
	public var ready(get, never):Bool;

	/** Gets a value indicating whether the last build failed, such as for a level without any ground. The reason is logged. */
	public var failed(default, null):Bool = false;

	/** Builds it again from the colliders as they are then, during the next frame. A door that opened is walked through after it. */
	public function rebuild():Void {
		if (disposed)
			return;
		waits = true;
		if (failed)
			load();
	}

	/** Computes the shortest path between two places.

		Each is moved to the nearest ground: the start within the body's height above or below it and twice its radius across, so a body's
		own position is accepted, and the end from anywhere, so a place clicked on a wall leads to its foot. When the end can't be reached,
		the path leads to the reachable place nearest it (`NavigationPath3d.isPartial`).

		@param from  The start, in world units.
		@param to  The end, in world units.
		@param path  The path to write, its earlier corners replaced.
		@return  True when a path was found. False before it is built, or when the start isn't near the ground: the path is then empty. */
	public function findPath(from:Vector3, to:Vector3, path:NavigationPath3d):Bool {
		if (ready)
			return data.findPath(from, to, path);
		path.makeEmpty();
		return false;
	}

	/** Releases it. Paths already found stay valid. */
	public function dispose():Void {
		disposed = true;
		waits = false;
		live.remove(this);
		release();
	}

	// Those not disposed.
	@:allow(helix.gyre)
	static final live:Array<NavigationMesh3d> = [];

	final level:Node3d;
	@:allow(helix.gyre)
	final options:NavigationMesh3dOptions;
	var data:Null<NavigationMeshData> = null;
	// Whether a build is requested.
	var waits = true;
	var disposed = false;

	function get_ready():Bool
		return data != null && !level.disposed;

	// Loads the module, once for every navigation mesh.
	function load():Void {
		failed = false;
		Recast.loadAsync(() -> {}, reason -> if (!disposed) fail(reason));
	}

	function fail(reason:String):Void {
		waits = false;
		failed = true;
		Log.error('navigation mesh: $reason', "gyre");
	}

	// The agents' crowd on the mesh as it is built now, created by the first step with a moving agent; null before it is built.
	var crowd:Null<NavigationCrowd> = null;

	// The steps in which an agent of it moved, by which the agents' turns to choose come: a wait before the first one moves doesn't
	// change them, so the same play has the same ways.
	@:allow(helix.gyre)
	var movedCount = 0;

	@:allow(helix.gyre)
	function useCrowd():Null<NavigationCrowd> {
		if (crowd == null && data != null)
			crowd = new NavigationCrowd(data);
		return crowd;
	}

	function release():Void {
		if (crowd != null)
			crowd.dispose();
		crowd = null;
		if (data != null)
			data.dispose();
		data = null;
	}

	// After a frame's update: each one requested is built once it can be, and each whose node was disposed is disposed.
	static function buildAll():Void {
		var i = live.length;
		while (--i >= 0) {
			var mesh = live[i];
			if (mesh.level.disposed)
				mesh.dispose();
			else if (mesh.waits && Recast.loaded && !isLoading(mesh.level))
				mesh.build();
		}
	}

	function build():Void {
		waits = false;
		failed = false;
		var positions:Array<Float> = [], indices:Array<Int> = [];
		gather(level, positions, indices);
		release();
		data = NavigationMeshData.fromTriangles(positions, indices, options);
		if (data == null)
			fail("the level doesn't have any ground its body can walk on");
	}

	// The node as a collider that is built from, or null.
	static function solidOf(node:Node3d):Null<Collider3d> {
		var collider = Std.downcast(node, Collider3d);
		return collider != null
			&& collider.enabled
			&& !collider.isTrigger
			&& !collider.oneWay
			&& collider.shape != null ? collider : null;
	}

	static function isLoading(node:Node3d):Bool {
		if (Std.isOfType(node, Body3d))
			return false;
		var collider = solidOf(node);
		if (collider != null && collider.shape.isLoading())
			return true;
		for (child in node.children)
			if (isLoading(child))
				return true;
		return false;
	}

	static function gather(node:Node3d, positions:Array<Float>, indices:Array<Int>):Void {
		if (Std.isOfType(node, Body3d))
			return;
		var collider = solidOf(node);
		if (collider != null)
			collider.shape.addTriangles(collider.computeWorld(), positions, indices);
		for (child in node.children)
			gather(child, positions, indices);
	}
}
