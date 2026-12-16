import helix.geometry.MeshData;
import helix.gyre.Application;
import helix.gyre.Body3d;
import helix.gyre.BoxShape;
import helix.gyre.CapsuleShape3d;
import helix.gyre.Collider3d;
import helix.gyre.DirectionalLight3d;
import helix.gyre.HemisphereLight;
import helix.gyre.SceneLayer3d;
import helix.gyre.MeshShape3d;
import helix.gyre.Model3d;
import helix.gyre.Node3d;
import helix.gyre.ResourceHandle;
import helix.gyre.Resources;
import helix.gyre.Scene;
import helix.services.models.ModelData;

/**
	An action RPG's crowd on Gyre, for tools/run_crowd.py: N monsters (count=N run option, 300 by default), each a `Body3d` capsule
	carrying a skinned robot.glb playing Robot_Walking at its own time, walk at a player circling the middle of a level of hills (a
	mesh collider of 20000 triangles, walled), pushing each other and pushed out of each other's way. Each frame the player's sword
	sweeps the colliders within 2.5 units (`SceneLayer3d.findColliders`). The level is lit by a sun with shadows, seen from above at 1280 by
	720. It draws 120 frames to warm up and times 600, then prints one JSON line: the frame-to-frame times' mean and 95th percentile,
	and the mean of each of `Application.performance`'s figures over the timed frames.
**/
class Main {
	static function main():Void {
		// Natively unpaced, as every contender is timed: presenting doesn't wait for the display.
		new Application({
			title: "gyre crowd",
			designWidth: 1280,
			designHeight: 720,
			resizable: false,
			vsync: false
		}).run(new CrowdScene());
	}
}

/** The scene: the level, the monsters walking at the player, and the frames timed. */
class CrowdScene extends Scene {
	// The level's side and its cells along each side: two triangles a cell.
	static inline final SIDE = 80.;
	static inline final CELLS = 100;

	final world = new SceneLayer3d();
	final monsters:Array<Body3d> = [];
	final swept:Array<Collider3d> = [];
	var robot:ResourceHandle<ModelData> = ResourceHandle.none;
	var player:Node3d;
	var count = 300;
	var seconds = 0.;
	var hits = 0;
	var frame = -1;
	var last = 0.;
	final deltas:Array<Float> = [];
	// The sums of the performance's figures over the timed frames, by name.
	final sums = new Map<String, Float>();
	var done = false;

	/** Creates the scene, cleared to a dark green. */
	public function new() {
		super();
		background = 0xff1b2a1f;
	}

	static function emit(line:String):Void {
		#if js
		js.Browser.console.log(line);
		#else
		Sys.println(line);
		#end
	}

	static function wallMs():Float {
		#if js
		return js.Browser.window.performance.now();
		#else
		return Sys.time() * 1000;
		#end
	}

	// The ground's height at a place: hills of a few units.
	static function height(x:Float, z:Float):Float
		return 1.2 * Math.sin(x * .21) * Math.cos(z * .17) + .6 * Math.sin((x + z) * .37);

	override public function preload(resources:Resources):Void {
		robot = resources.loadModelData("robot.glb");
	}

	override public function enter():Void {
		addSceneLayer(world);
		count = application.config.getInt("count", 300);
		var resources = application.resources;
		var root = world.root;

		// The level: a grid of hills, a mesh collider, drawn with its own mesh.
		var positions:Array<Float> = [], indices:Array<Int> = [];
		for (row in 0...CELLS + 1)
			for (column in 0...CELLS + 1) {
				var x = (column / CELLS - .5) * SIDE, z = (row / CELLS - .5) * SIDE;
				positions.push(x);
				positions.push(height(x, z));
				positions.push(z);
			}
		for (row in 0...CELLS)
			for (column in 0...CELLS) {
				var a = row * (CELLS + 1) + column, b = a + 1, c = a + CELLS + 1, d = c + 1;
				for (i in [a, c, b, b, c, d])
					indices.push(i);
			}
		var ground = new MeshData();
		ground.positions = positions;
		ground.indices = indices;
		ground.normals = ground.computeNormals();
		var groundMesh = resources.createMeshData(ground);
		var level = root.add(new Collider3d(new MeshShape3d(groundMesh)));
		var groundMaterial = resources.createMaterial3d();
		groundMaterial.resource.color = 0xff587a4a;
		level.add(Model3d.fromMesh(groundMesh, groundMaterial));
		for (side in [-1, 1]) {
			root.add(new Collider3d(new BoxShape(1, 8, SIDE))).transform.position.set(side * SIDE / 2, 2, 0);
			root.add(new Collider3d(new BoxShape(SIDE, 8, 1))).transform.position.set(0, 2, side * SIDE / 2);
		}

		// The monsters, in rings around the middle, each walking at its own time.
		var shape = new CapsuleShape3d(.5, 1.8);
		for (i in 0...count) {
			var ring = 12 + (i % 5) * 5, angle = i * 2.399963;
			var monster = root.add(new Body3d(shape));
			var x = ring * Math.cos(angle), z = ring * Math.sin(angle);
			monster.transform.position.set(x, height(x, z) + 1.5, z);
			monster.gravity = 20;
			monster.stepHeight = .4;
			monster.pushable = true;
			var model = monster.add(new Model3d(robot));
			model.transform.position.set(0, -.9, 0);
			model.transform.scale.set(.35, .35, .35);
			model.animator.base.play("Robot_Walking", 0);
			model.animator.base.time = (i * 7 % 60) / 60;
			monsters.push(monster);
		}
		player = root.add(new Node3d());

		var sun = root.add(new DirectionalLight3d());
		sun.transform.lookAt(1, -2, -1);
		sun.castsShadows = true;
		root.add(new HemisphereLight());
		world.camera.transform.position.set(0, 45, 40);
		world.camera.transform.lookAt(0, 0, 0);
		world.camera.far = 200;
	}

	override public function fixedUpdate(step:Float):Void {
		seconds += step;
		var px = 6 * Math.cos(seconds * .3), pz = 6 * Math.sin(seconds * .3);
		player.transform.position.set(px, height(px, pz) + 1, pz);
		for (monster in monsters) {
			var p = monster.transform.position;
			var dx = px - p.x, dz = pz - p.z;
			var length = Math.sqrt(dx * dx + dz * dz);
			var speed = length > 1.5 ? 3 / length : 0;
			monster.velocity.x = dx * speed;
			monster.velocity.z = dz * speed;
			// Facing where it walks.
			if (length > 1e-6)
				helix.math.Quaternion.fromAxisAngle(0, 1, 0, Math.atan2(dx, dz), monster.transform.rotation);
		}
	}

	override public function update(delta:Float):Void {
		if (done)
			return;
		var p = player.transform.position;
		hits += world.findColliders(p.x, p.y, p.z, 2.5, -1, swept).length;
		var target = #if js "page" #else "native-gl" #end;
		var now = wallMs();
		if (frame >= 0)
			deltas.push(now - last);
		last = now;
		frame++;
		if (deltas.length > 120)
			add(application.performance);
		if (deltas.length == 120 + 600) {
			var timed = deltas.slice(120);
			var sorted = timed.copy();
			sorted.sort((a, b) -> a < b ? -1 : a > b ? 1 : 0);
			var sum = 0.;
			for (d in timed)
				sum += d;
			var mean = sum / timed.length;
			var figures = [for (name => value in sums) '"$name":${Math.round(value / 600 * 1000) / 1000}'].join(",");
			emit('{"contender":"gyre","application":"crowd","target":"$target","count":$count,"mean_ms":$mean,"p95_ms":${sorted[570]},'
				+ '"fps":${1000 / mean},"hits":$hits,"performance":{$figures}}');
			done = true;
			application.quit();
		}
	}

	// A frame's figures added to the sums.
	function add(p:helix.gyre.Performance):Void {
		inline function sum(name:String, value:Float)
			sums.set(name, (sums.exists(name) ? sums.get(name) : 0) + value);
		sum("frameTime", p.frameTime);
		sum("updateTime", p.updateTime);
		sum("physicsTime", p.physicsTime);
		sum("animationTime", p.animationTime);
		sum("skinningTime", p.skinningTime);
		sum("drawTime", p.drawTime);
		sum("presentTime", p.presentTime);
		sum("physicsStepCount", p.physicsStepCount);
		sum("drawCount", p.drawCount);
		sum("shadowDrawCount", p.shadowDrawCount);
		sum("instanceCount", p.instanceCount);
		sum("triangleCount", p.triangleCount);
		sum("bodyCount", p.bodyCount);
		sum("colliderTestCount", p.colliderTestCount);
		sum("triangleTestCount", p.triangleTestCount);
		sum("skinnedModelCount", p.skinnedModelCount);
		sum("boneCount", p.boneCount);
	}
}
