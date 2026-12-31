import helix.gyre.Body3d;
import helix.gyre.BoxShape;
import helix.gyre.CapsuleShape3d;
import helix.gyre.Collider3d;
import helix.gyre.ColliderShape3d;
import helix.gyre.MeshShape3d;
import helix.gyre.NavigationAgent3d;
import helix.gyre.NavigationMesh3d;
import helix.gyre.Node3d;
import helix.gyre.ResourceTable;
import helix.gyre.SphereShape;
import helix.math.Matrix4;
import helix.math.Quaternion;
import helix.math.Vector3;
import helix.recast.NavigationPath3d;
import helix.recast.Recast;

/** Checks Gyre's navigation meshes (`NavigationMesh3d`) over the renderer tests' fakes, on Node and natively, as helix-recast doesn't
	execute on the interpreter: the triangles of each shape at its collider's place, turned, scaled and mirrored; what is built from and
	what is left out; a build that waits for a mesh, one again and one that fails; a body that follows its path around a wall and up
	stairs to the end; and agents (`NavigationAgent3d`): one around a wall, its arrival, its stop, one that stands avoided, a pack, and
	what ends them. */
@:access(helix.gyre)
@:access(SceneLayer2dTests)
@:access(Collision3dTests)
@:access(MeshCollisionTests)
class NavigationMeshTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static final path = new NavigationPath3d();

	static function start():Node3d {
		MeshCollisionTests.start();
		return Collision3dTests.scene.world.root.add(new Node3d());
	}

	static function solid(under:Node3d, shape:ColliderShape3d, x:Float, y:Float, z:Float):Collider3d {
		var collider = under.add(new Collider3d(shape));
		collider.transform.position.set(x, y, z);
		return collider;
	}

	static function frame():Void
		SceneLayer2dTests.frame(1 / 60);

	static function navigation(level:Node3d):NavigationMesh3d {
		var navigation = new NavigationMesh3d(level, {radius: .4, height: 1.8, stepHeight: .4});
		check(!navigation.ready, "it isn't built as it's created");
		frame();
		return navigation;
	}

	// Whether a path from x -5 leads to x 5, on a floor to 8 across x and 6 across z.
	static function crosses(navigation:NavigationMesh3d):Bool {
		check(navigation.findPath(new Vector3(-5, .9, 0), new Vector3(5, 0, 0), path), "a path is found");
		return !path.isPartial;
	}

	// The triangles' volume, which is above 0 when they face out, and their box.
	static function measure(collider:Collider3d):{volume:Float, low:Vector3, high:Vector3} {
		var positions:Array<Float> = [], indices:Array<Int> = [];
		collider.shape.addTriangles(collider.computeWorld(), positions, indices);
		var volume = 0., low = new Vector3(1e9, 1e9, 1e9), high = new Vector3(-1e9, -1e9, -1e9);
		var corner = (i:Int) -> new Vector3(positions[3 * i], positions[3 * i + 1], positions[3 * i + 2]);
		for (i in indices) {
			var c = corner(i);
			low.set(Math.min(low.x, c.x), Math.min(low.y, c.y), Math.min(low.z, c.z));
			high.set(Math.max(high.x, c.x), Math.max(high.y, c.y), Math.max(high.z, c.z));
		}
		for (t in 0...Std.int(indices.length / 3)) {
			var a = corner(indices[3 * t]),
				b = corner(indices[3 * t + 1]),
				c = corner(indices[3 * t + 2]);
			volume += (a.x * (b.y * c.z - b.z * c.y) + a.y * (b.z * c.x - b.x * c.z) + a.z * (b.x * c.y - b.y * c.x)) / 6;
		}
		return {volume: volume, low: low, high: high};
	}

	static function spans(m:{volume:Float, low:Vector3, high:Vector3}, x:Float, y:Float, z:Float, middleX:Float, tolerance = .02):Bool
		return Math.abs(m.high.x - m.low.x - x) < tolerance
			&& Math.abs(m.high.y - m.low.y - y) < tolerance
			&& Math.abs(m.high.z - m.low.z - z) < tolerance
			&& Math.abs((m.high.x + m.low.x) / 2 - middleX) < tolerance;

	static function shapes():Void {
		var level = start();
		level.transform.scale.set(2, 2, 2);
		var box = solid(level, new BoxShape(1, 2, 3), 4, 0, 0);
		var m = measure(box);
		check(spans(m, 2, 4, 6, 8) && Math.abs(m.volume - 48) < 1e-6, 'a scaled box, its triangles facing out: ${m.volume}');
		box.transform.scale.x = -1;
		check(measure(box).volume > 47, "a mirrored box's triangles still face out");
		Quaternion.fromAxisAngle(0, 0, 1, Math.PI / 2, box.transform.rotation);
		check(spans(measure(box), 4, 2, 6, 8), "a turned box");
		var ball = solid(level, new SphereShape(.5), 4, 0, 0);
		ball.transform.scale.y = 2;
		m = measure(ball);
		check(spans(m, 4, 4, 4, 8, .1) && m.volume > 0, "a sphere is scaled by its largest axis");
		var capsule = solid(level, new CapsuleShape3d(.5, 3), 4, 0, 0);
		m = measure(capsule);
		check(spans(m, 2, 6, 2, 8, .1) && m.volume > 0, "a capsule's height is from end to end");
		Quaternion.fromAxisAngle(0, 0, 1, Math.PI / 2, capsule.transform.rotation);
		check(spans(measure(capsule), 6, 2, 2, 8, .1), "a capsule on its side");
		var mesh = solid(level, new MeshShape3d(MeshCollisionTests.meshOf(MeshCollisionTests.grid(3, 2, MeshCollisionTests.flat))), 1, 0, 0);
		var up = () -> {
			var positions:Array<Float> = [], indices:Array<Int> = [];
			mesh.shape.addTriangles(mesh.computeWorld(), positions, indices);
			var a = 3 * indices[0], b = 3 * indices[1], c = 3 * indices[2];
			return (positions[b + 2]
				- positions[a + 2]) * (positions[c] - positions[a])
				- (positions[b] - positions[a]) * (positions[c + 2] - positions[a + 2]);
		};
		check(spans(measure(mesh), 12, 0, 12, 2) && up() > 0, "a mesh, facing up");
		mesh.transform.scale.x = -1;
		check(up() > 0, "a mirrored mesh still faces up");
	}

	static function sources():Void {
		var level = start();
		solid(level, new BoxShape(16, 1, 12), 0, -.5, 0);
		var wall = solid(level, new BoxShape(.5, 3, 12), 0, 1.5, 0);
		var mesh = navigation(level);
		check(mesh.ready && !mesh.failed && !crosses(mesh), "a wall across the floor stops the path");
		wall.enabled = false;
		frame();
		check(!crosses(mesh), "it isn't built again by itself");
		mesh.rebuild();
		check(mesh.ready && !crosses(mesh), "the earlier one is used until the frame's end");
		frame();
		check(crosses(mesh), "a disabled collider is left out");
		wall.enabled = true;
		wall.isTrigger = true;
		mesh.rebuild();
		frame();
		check(crosses(mesh), "a trigger is left out");
		wall.isTrigger = false;
		wall.oneWay = true;
		mesh.rebuild();
		frame();
		check(crosses(mesh), "a one-way collider is left out");
		wall.dispose();
		var body = level.add(new Body3d(new BoxShape(.5, 3, 12)));
		body.transform.position.set(0, 1.5, 0);
		body.add(new Collider3d(new BoxShape(.5, 3, 12)));
		mesh.rebuild();
		frame();
		check(crosses(mesh), "a body, and what is under it, is left out");

		var other = new NavigationMesh3d(level, {radius: 7, height: 1.8});
		frame();
		check(!other.ready && other.failed && !other.findPath(new Vector3(), new Vector3(), path) && path.cornerCount == 0,
			"a level without room for the body is reported");
		other.dispose();
		mesh.dispose();
		check(!mesh.ready && !mesh.findPath(new Vector3(-5, 0, 0), new Vector3(5, 0, 0), path), "a path isn't found on a disposed one");
		mesh.rebuild();
		frame();
		check(!mesh.ready, "a disposed one isn't built again");

		var again = navigation(level);
		check(again.ready && NavigationMesh3d.live.length == 1, "another is built");
		level.dispose();
		check(!again.ready, "it isn't ready once its node is disposed");
		frame();
		check(NavigationMesh3d.live.length == 0, "it is disposed with its node");
	}

	static function waiting():Void {
		var level = start();
		solid(level, new BoxShape(16, 1, 12), 0, -.5, 0);
		var late = new LateShape(.5, 3, 12);
		solid(level, late, 0, 1.5, 0);
		var mesh = navigation(level);
		frame();
		check(!mesh.ready
			&& !mesh.failed
			&& !mesh.findPath(new Vector3(-5, 0, 0), new Vector3(5, 0, 0), path), "a build waits for a shape that loads");
		late.loading = false;
		frame();
		check(mesh.ready && !crosses(mesh), "it is built once the shape is loaded");
	}

	// A body follows its path around a wall and up stairs of steps it climbs.
	static function followed():Void {
		var level = start();
		solid(level, new BoxShape(16, 1, 12), 0, -.5, 0);
		solid(level, new BoxShape(.5, 3, 9), -2, 1.5, -1.5);
		for (i in 0...5)
			solid(level, new BoxShape(.75, .35 * (i + 1), 4), 1 + .75 * i, .35 * (i + 1) / 2, 0);
		solid(level, new BoxShape(3.6, 1.75, 4), 6.2, .875, 0);
		var mesh = navigation(level);
		var body = Collision3dTests.scene.world.root.add(new Body3d(new CapsuleShape3d(.4, 1.8)));
		body.transform.position.set(-6, .95, 0);
		body.gravity = 20;
		body.stepHeight = .4;
		var end = new Vector3(6, 1.75, 0);
		check(mesh.findPath(body.transform.position, end, path)
			&& !path.isPartial
			&& path.cornerCount > 3, 'a path around the wall and up the stairs');
		var corner = new Vector3(), next = 1, steps = 0;
		while (next < path.cornerCount && steps++ < 600) {
			path.getCorner(next, corner);
			var dx = corner.x - body.transform.position.x,
				dz = corner.z - body.transform.position.z;
			var distance = Math.sqrt(dx * dx + dz * dz);
			if (distance < .08) {
				next++;
				continue;
			}
			body.velocity.x = 4 * dx / distance;
			body.velocity.z = 4 * dz / distance;
			Collision3dTests.step();
		}
		var p = body.transform.position;
		check(next == path.cornerCount && Math.abs(p.x - 6) < .2 && Math.abs(p.z) < .2, 'the body reaches the end in $steps steps: ${p.x} ${p.y} ${p.z}');
		check(Math.abs(p.y - 1.75 - .9) < .1, 'on top of the stairs: ${p.y}');
	}

	static function walker(x:Float, z:Float, navigation:NavigationMesh3d):NavigationAgent3d {
		var body = Collision3dTests.scene.world.root.add(new Body3d(new CapsuleShape3d(.4, 1.8)));
		body.transform.position.set(x, .95, z);
		body.gravity = 20;
		body.stepHeight = .4;
		return new NavigationAgent3d(navigation, body);
	}

	// A step: the agents', then the bodies'.
	static function step():Void {
		NavigationAgent3d.steps.step(Collision3dTests.scene, Collision3dTests.STEP, false);
		Collision3dTests.step();
	}

	static function apart(a:NavigationAgent3d, b:NavigationAgent3d):Float {
		var p = a.body.transform.position, q = b.body.transform.position;
		return Math.sqrt((p.x - q.x) * (p.x - q.x) + (p.z - q.z) * (p.z - q.z));
	}

	// Steps until an agent stops, or at most as many as requested; returns them.
	static function until(agent:NavigationAgent3d, most:Int):Int {
		var steps = 0;
		while (agent.moving && steps < most) {
			step();
			steps++;
		}
		return steps;
	}

	static function agents():Void {
		var level = start();
		solid(level, new BoxShape(24, 1, 16), 0, -.5, 0);
		solid(level, new BoxShape(.5, 3, 12), -2, 1.5, -2);
		var mesh = new NavigationMesh3d(level, {radius: .4, height: 1.8, stepHeight: .4});
		var agent = walker(-8, 0, mesh);
		check(!agent.goTo(new Vector3(4, 0, 0)) && !agent.moving, "an agent doesn't move before the mesh is built");
		frame();
		var arrivals = 0;
		agent.onArrive = () -> {
			arrivals++;
			check(!agent.moving && agent.body.velocity.x == 0, "it has stopped as it arrives");
		};
		check(agent.goTo(new Vector3(4, 0, 0)) && agent.moving && !agent.path.isPartial && agent.path.cornerCount > 2, "it sets out around the wall");
		var steps = until(agent, 600);
		var p = agent.body.transform.position;
		check(arrivals == 1 && Math.abs(p.x - 4) < .15 && Math.abs(p.z) < .15, 'it arrives once, in $steps steps: ${p.x} ${p.z}');
		step();
		check(arrivals == 1, "and not again");
		agent.body.velocity.x = 2;
		step();
		check(agent.body.velocity.x == 2, "the velocity is the application's while it doesn't move");
		agent.goTo(new Vector3(8, 0, 0));
		step();
		check(agent.body.velocity.x > .1 && agent.body.velocity.x < 3, "it eases into its speed");
		for (_ in 0...12)
			step();
		var v = agent.body.velocity;
		check(Math.abs(Math.sqrt(v.x * v.x + v.z * v.z) - 4) < 1e-5, "alone it moves at its speed");
		agent.stop();
		step();
		check(!agent.moving && arrivals == 1 && agent.body.velocity.x == 0, "stopped, it doesn't arrive");
		agent.arriveDistance = 3;
		agent.goTo(new Vector3(-1, 0, 0));
		until(agent, 600);
		check(arrivals == 2 && Math.abs(agent.body.transform.position.x - 2) < .1, "it arrives within its distance of the end");
		agent.goTo(new Vector3(1, 0, 0));
		check(arrivals == 2 && agent.moving, "within the distance already, it arrives in the next step");
		step();
		check(arrivals == 3, "it does");
		// The distance is along the path: across the wall isn't near.
		agent.body.transform.position.set(-1, .95, -4);
		agent.goTo(new Vector3(-3, 0, -4));
		step();
		check(agent.moving && arrivals == 3, "a place behind a wall isn't near");
		agent.stop();
		// The application's own fixed steps move it too.
		agent.goTo(new Vector3(-1, 0, 2));
		var before = agent.body.transform.position.z;
		for (_ in 0...5)
			SceneLayer2dTests.frame(.1);
		check(agent.body.transform.position.z > before + .5, "an application's frames move an agent");
		agent.stop();
		agent.speed = -1;
		agent.arriveDistance = Math.NaN;
		check(agent.speed == 0 && agent.arriveDistance == 0, "the speed and the distance are clamped");

		// One that stands is avoided, and one disabled isn't.
		var hero = walker(6, 4, mesh);
		agent.body.transform.position.set(2, .95, 4);
		agent.speed = 4;
		agent.arriveDistance = .1;
		agent.onArrive = null;
		var least = 1e9;
		agent.goTo(new Vector3(10, 0, 4));
		for (_ in 0...300) {
			step();
			least = Math.min(least, apart(agent, hero));
		}
		check(!agent.moving && least > .75, 'an agent steers around one that stands: $least');
		check(hero.body.velocity.x == 0 && Math.abs(hero.body.transform.position.x - 6) < 1e-6, "which isn't moved");
		hero.body.enabled = false;
		least = 1e9;
		agent.goTo(new Vector3(2, 0, 4));
		for (_ in 0...300) {
			step();
			least = Math.min(least, apart(agent, hero));
		}
		check(!agent.moving && least < .1, 'through a disabled one: $least');
		hero.body.enabled = true;
		agent.avoidsAgents = false;
		least = 1e9;
		agent.goTo(new Vector3(10, 0, 4));
		for (_ in 0...300) {
			step();
			least = Math.min(least, apart(agent, hero));
		}
		check(least < .1, "and through any when it doesn't avoid them");
		agent.body.dispose();
		step();
		check(NavigationAgent3d.live.length == 1 && !agent.goTo(new Vector3()), "it is disposed with its body");

		// A pack around the hero, each called again a few times a second.
		var pack = [for (i in 0...20) walker(-10 + (i % 5) * 1.2, 1 + Std.int(i / 5) * 1.2, mesh)];
		for (monster in pack) {
			monster.speed = 3;
			monster.arriveDistance = 1.6;
			monster.body.pushable = true;
		}
		least = 1e9;
		for (time in 0...900) {
			for (i => monster in pack)
				if ((time + i) % 30 == 0)
					monster.goTo(hero.body.transform.position);
			step();
			for (i in 0...pack.length)
				for (j in 0...i)
					least = Math.min(least, apart(pack[i], pack[j]));
		}
		var near = 0, furthest = 0.;
		for (monster in pack) {
			var away = apart(monster, hero);
			if (away < 1.8)
				near++;
			furthest = Math.max(furthest, away);
		}
		check(near >= 7 && furthest < 5 && least > .6, 'a pack surrounds the hero, $near near, the last at $furthest, the nearest two at $least');

		// The agents choose their ways by turns, each in every other step at 60 a second.
		var last = [for (monster in pack) monster.chosen.x + 100 * monster.chosen.z];
		var chose = [for (_ in pack) 0], most = 0;
		for (monster in pack)
			monster.goTo(new Vector3(-8, 0, 4));
		step();
		for (_ in 0...20) {
			var now = 0;
			for (i => monster in pack)
				last[i] = monster.chosen.x + 100 * monster.chosen.z;
			step();
			for (i => monster in pack)
				if (monster.chosen.x + 100 * monster.chosen.z != last[i]) {
					chose[i]++;
					now++;
				}
			most = now > most ? now : most;
		}
		var total = 0;
		for (count in chose)
			total += count;
		check(total > 100 && most <= 12, 'agents choose by turns, $total times in 20 steps, $most at most in one');

		// One without a way on stands, and continues once there is one.
		for (monster in pack)
			monster.stop();
		var closed = solid(level, new BoxShape(.5, 3, 16), 8, 1.5, 0);
		pack[1].avoidsAgents = false;
		pack[1].body.transform.position.set(6, .95, -6);
		pack[1].arriveDistance = .1;
		pack[1].goTo(new Vector3(11, 0, -6));
		for (_ in 0...120)
			step();
		var stood = pack[1].body.transform.position.x, still = 0;
		for (_ in 0...120) {
			step();
			if (Math.abs(pack[1].body.velocity.x) + Math.abs(pack[1].body.velocity.z) < .05)
				still++;
		}
		check(pack[1].moving && stood < 7.5 && still > 60, 'blocked, an agent stands most of the time ($still of 120 steps)');
		closed.dispose();
		until(pack[1], 400);
		check(Math.abs(pack[1].body.transform.position.x - 11) < .3, "and it continues once its way is open");

		// From the function called, it may set out again, or dispose of its body.
		var back = 0;
		pack[0].onArrive = () -> {
			back++;
			pack[0].goTo(new Vector3(-6, 0, 6));
		};
		for (monster in pack)
			if (monster != pack[0])
				monster.body.dispose();
		pack[0].goTo(new Vector3(0, 0, 6));
		for (_ in 0...600)
			step();
		check(back > 1, "it sets out again as it arrives");
		pack[0].onArrive = pack[0].body.dispose;
		until(pack[0], 600);
		for (_ in 0...3)
			step();
		check(pack[0].body.disposed, "its body may be disposed as it arrives");
		var last = walker(4, 0, mesh);
		var called = false;
		last.onArrive = () -> called = true;
		last.goTo(new Vector3(8, 0, 0));
		mesh.dispose();
		step();
		check(!last.moving && last.body.velocity.x == 0 && !called, "it stops, without arriving, once its mesh is disposed");
	}

	// Two agents that cross after a wait: their ways around each other are the same to the bit, however many steps passed before.
	static function repeats():Void {
		var wanted:Null<Array<Float>> = null;
		for (wait in 0...4) {
			var level = start();
			solid(level, new BoxShape(24, 1, 16), 0, -.5, 0);
			var mesh = navigation(level);
			var pair = [walker(-5, .1, mesh), walker(5, 0, mesh)];
			for (_ in 0...wait)
				NavigationAgent3d.steps.step(Collision3dTests.scene, Collision3dTests.STEP, wait == 3);
			pair[0].goTo(new Vector3(5, 0, 0));
			pair[1].goTo(new Vector3(-5, 0, 0));
			var places = [];
			for (_ in 0...120) {
				step();
				for (agent in pair) {
					places.push(agent.body.transform.position.x);
					places.push(agent.body.transform.position.z);
				}
			}
			if (wanted == null)
				wanted = places;
			for (i in 0...places.length)
				check(places[i] == wanted[i], 'after a wait of $wait steps, the agents go as they do without one');
		}
	}

	static function main():Void
		Recast.loadAsync(() -> {
			shapes();
			sources();
			waiting();
			followed();
			agents();
			repeats();
			var report = haxe.Json.stringify({passed: true, checks: checks});
			#if js
			js.Syntax.code("console.log({0})", report);
			#else
			Sys.println(report);
			#end
		}, null, "libs/recast/wasm/recast.wasm");
}

/** Represents a box whose triangles are still to come, as a mesh's while it loads. */
@:access(helix.gyre)
class LateShape extends BoxShape {
	/** Gets or sets a value indicating whether it is loading. */
	public var loading = true;

	override function isLoading():Bool
		return loading;
}
