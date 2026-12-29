import haxe.io.Bytes;
import haxe.io.BytesOutput;
import helix.geometry.Aabb3d;
import helix.geometry.Ray3d;
import helix.gyre.DirectionalLight3d;
import helix.gyre.Model3d;
import helix.gyre.Node3d;
import helix.gyre.ResourceHandle;
import helix.math.Vector3;

/** Checks `Model3d.findFileNode` over the platform's fakes and a stand-in GPU: a file's node found by its name, once, with those above
	it; a lid moved with its meshes and the file's nodes under it, for one model alone, in what is drawn, casts a shadow, is hit by a ray and is
	bounded; a node found under one moved before; a lid turned about a hinge of its own; a node hidden, disposed and removed; a socket and a mesh under a bone, which follow it; a bone and a skinned mesh's node; and the
	model's data replaced. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
@:access(SkinningTests)
class ModelNodesTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function near(a:Float, b:Float, tolerance = 1e-4):Bool
		return Math.abs(a - b) <= tolerance;

	static final HALF = Math.PI / 2;

	// A chest: chest at 1, 0, 0, its mesh a triangle; under it lid at 0, 1, 0, of two triangles of two materials; under the lid knob, without
	// a mesh, at 0, .5, 0, and under that gem, a triangle at 0, 0, .25. Beside it flap, a triangle at the origin, and hinge at 0, 0, -1. A
	// triangle's corners are 0, 0, 0 and 1, 0, 0 and 0, 1, 0 from its node.
	static function chest(lid = "lid"):String {
		var b = new BytesOutput();
		for (v in [0., 0, 0, 1, 0, 0, 0, 1, 0])
			b.writeFloat(v);
		var data = b.getBytes();
		var part = (material:Int) -> ({attributes: {POSITION: 0}, material: material} : Dynamic);
		return haxe.Json.stringify({
			asset: {version: "2.0"},
			scene: 0,
			scenes: [{nodes: [0, 4, 5]}],
			nodes: ([
				{
					name: "chest",
					mesh: 0,
					translation: [1, 0, 0],
					children: [1]
				},
				{
					name: lid,
					mesh: 1,
					translation: [0, 1, 0],
					children: [2]
				},
				{name: "knob", translation: [0, .5, 0], children: [3]},
				{name: "gem", mesh: 0, translation: [0, 0, .25]},
				{name: "flap", mesh: 0},
				{name: "hinge", translation: [0, 0, -1]}
			] : Array<Dynamic>),
			materials: ([{name: "wood"}, {name: "iron"}] : Array<Dynamic>),
			meshes: [{primitives: [part(0)]}, {primitives: [part(0), part(1)]}],
			buffers: [
				{byteLength: data.length, uri: "data:application/octet-stream;base64," + haxe.crypto.Base64.encode(data)}
			],
			bufferViews: [{buffer: 0, byteOffset: 0, byteLength: data.length}],
			accessors: [
				{
					bufferView: 0,
					componentType: 5126,
					count: 3,
					type: "VEC3"
				}
			]
		});
	}

	// The skinned warden with a socket, grip, at .5, 0, 0 under a node, strap, under its bone Arm.
	static function held():String {
		var document:Dynamic = haxe.Json.parse(SkinnedFiles.model());
		var nodes:Array<Dynamic> = document.nodes;
		for (node in nodes)
			if (node.name == "Arm")
				node.children.push(nodes.length);
		nodes.push({name: "strap", translation: [.25, 0, 0], children: [nodes.length + 1]});
		nodes.push({name: "grip", translation: [.25, 0, 0]});
		return haxe.Json.stringify(document);
	}

	static function started():LayeredScene {
		var scene = SkinningTests.started();
		var files = SkinningTests.files.files;
		files.set("chest.gltf", Bytes.ofString(chest()));
		files.set("bare.gltf", Bytes.ofString(chest("cover")));
		files.set("held.gltf", Bytes.ofString(held()));
		return scene;
	}

	static function model(scene:LayeredScene, path:String, z = -5.):Model3d {
		var made = scene.world.root.add(new Model3d(SkinningTests.data(path)));
		made.transform.position.set(0, 0, z);
		for (_ in 0...4)
			SkinningTests.frame();
		return made;
	}

	// Where each mesh of a model is drawn in the next frame, by its index: its first corner, then its third, or null for one that isn't.
	static function corners(of:Model3d):Array<Null<Array<Float>>> {
		SkinningTests.graphics.forget();
		SkinningTests.frame(0);
		var pass = SkinningTests.app.renderer.installedModelPass;
		var out:Array<Null<Array<Float>>> = [for (_ in of.meshes) null];
		for (i in 0...pass.partCount)
			if (pass.partModels[i] == of)
				for (index => mesh in of.meshes)
					if (out[index] == null && pass.meshKeys[i] == mesh.meshHandle.toInt()) {
						var p = mesh.meshHandle.resource.positions,
							w = pass.meshWorlds[i];
						var at = (v:Int) -> w.transformPoint(p[v * 3], p[v * 3 + 1], p[v * 3 + 2]);
						var a = at(0), c = at(2);
						out[index] = [a.x, a.y, a.z, c.x, c.y, c.z];
						break;
					}
		return out;
	}

	static function isAt(corner:Null<Array<Float>>, values:Array<Float>):Bool {
		if (corner == null)
			return false;
		for (i in 0...values.length)
			if (!near(corner[i], values[i]))
				return false;
		return true;
	}

	static function pickAt(scene:LayeredScene, x:Float, y:Float):Null<Node3d> {
		var ray = new Ray3d();
		ray.origin.set(x, y, 5);
		ray.direction.set(0, 0, -1);
		return scene.world.pickRay(ray);
	}

	static function locating():Void {
		var scene = started();
		var waiting = scene.world.root.add(new Model3d(SkinningTests.data("chest.gltf")));
		check(waiting.findFileNode("lid") == null, "a node isn't found before the data is ready");
		waiting.dispose();
		var one = model(scene, "chest.gltf");
		var before = corners(one);
		check(isAt(before[1], [1, 1, -5, 1, 2, -5]) && isAt(before[3], [1, 1.5, -4.75]), "the lid and the gem as the file places them");
		check(one.findFileNode("nope") == null && one.findFileNode("") == null, "a name the file doesn't have");
		var lid = one.findFileNode("lid");
		check(lid != null && lid.name == "lid" && one.findFileNode("lid") == lid, "a node is found by its name, the same one each time");
		check(lid.parent == one.findFileNode("chest") && lid.parent.parent == one, "under the node above it in the file, under the model");
		check(near(lid.transform.position.y, 1) && near(lid.computeWorldPosition().x, 1), "at its place in the file");
		var after = corners(one);
		for (i in 0...before.length)
			check(isAt(after[i], before[i]), "looking a node up doesn't move a mesh");
		check(new Model3d().findFileNode("lid") == null, "a model without data");
	}

	static function moving():Void {
		var scene = started();
		var one = model(scene, "chest.gltf"),
			other = model(scene, "chest.gltf", -6);
		var lid = one.findFileNode("lid");
		// Turned a quarter about z: up becomes -x.
		lid.transform.roll(-HALF);
		var turned = corners(one);
		var side = turned[1][3] > 1 ? 1 : -1;
		check(isAt(turned[1], [1, 1, -5, 1 + side, 1, -5]) && isAt(turned[2], [1, 1, -5, 1 + side, 1, -5]),
			'both of the lid\'s meshes turn about its own place (${turned[1]})');
		check(isAt(turned[3], [1 + side * .5, 1, -4.75]), "and the gem under it, whose node wasn't found");
		check(isAt(turned[0], [1, 0, -5, 1, 1, -5]) && isAt(turned[4], [0, 0, -5]), "the chest and the flap stay");
		check(isAt(corners(other)[1], [1, 1, -6, 1, 2, -6]), "another model of the file isn't moved");
		var box = one.computeBounds(new Aabb3d());
		check(near(box.maxY, side > 0 ? 1 : 2) && near(side > 0 ? box.maxX : box.minX, side > 0 ? 2.5 : -.5),
			'the bounds are where it is (${box.maxX}, ${box.maxY})');
		// A node below one that moved.
		var gem = one.findFileNode("gem");
		check(isAt(corners(one)[3], [1 + side * .5, 1, -4.75]), "a node found under a moved one is where its mesh was");
		gem.transform.position.z += 1;
		var parted = corners(one);
		check(isAt(parted[3], [1 + side * .5, 1, -3.75]) && isAt(parted[1], turned[1]), "it moves alone");
		one.findFileNode("chest").transform.position.x += 1;
		var carried = corners(one);
		check(isAt(carried[0], [2, 0, -5]) && isAt(carried[1], [2, 1, -5]) && isAt(carried[3], [2 + side * .5, 1, -3.75]),
			'a node moves all under it ($carried)');
		one.transform.position.x = -1;
		check(isAt(corners(one)[1], [1, 1, -5]), "the model moves its nodes");
	}

	static function turning():Void {
		var scene = started();
		var one = model(scene, "chest.gltf");
		var flap = one.findFileNode("flap"),
			hinge = one.findFileNode("hinge").transform.position;
		check(near(hinge.z, -1), "a node without a mesh is found");
		flap.transform.orbit(hinge.x, hinge.y, hinge.z, 0, HALF);
		// The flap's corner a unit in front of the hinge is a unit above it.
		check(isAt(corners(one)[4], [0, 1, -6]), 'a front on +z is raised about the hinge (${corners(one)[4]})');
		var lid = one.findFileNode("lid");
		lid.transform.pitch(-HALF);
		check(isAt(corners(one)[3], [1, 1.25, -5.5]), 'pitched below 0 about its own place, a front on +z is raised (${corners(one)[3]})');
	}

	static function hiding():Void {
		var scene = started();
		var one = model(scene, "chest.gltf");
		var lid = one.findFileNode("lid");
		check(pickAt(scene, 1.2, 1.2) == one, "a ray hits the lid");
		lid.transform.position.x += 1;
		check(pickAt(scene, 1.1, 1.7) == null && pickAt(scene, 2.2, 1.2) == one, "where it moved");
		lid.visible = false;
		var hidden = corners(one);
		check(hidden[1] == null && hidden[2] == null && hidden[3] == null && hidden[0] != null, "a hidden node's meshes, and those under it, aren't drawn");
		check(pickAt(scene, 2.2, 1.2) == null && near(one.computeBounds().maxX, 2), "or hit, or in the bounds");
		lid.visible = true;
		check(isAt(corners(one)[1], [2, 1, -5]), "shown again, where it was");
		var body = lid.parent;
		body.remove(lid);
		check(corners(one)[1] == null, "a node removed from the scene hides its meshes");
		one.findFileNode("hinge").add(lid);
		check(isAt(corners(one)[1], [1, 1, -6]), "added under another node, it is moved by that one");
		lid.dispose();
		check(isAt(corners(one)[1], [1, 1, -5]), "disposed, its meshes are at rest");
		var next = one.findFileNode("lid");
		check(next != lid && !next.disposed && next.parent == body, "and it is found anew");
	}

	static function shadows():Void {
		var scene = started();
		var one = model(scene, "chest.gltf");
		var sun = scene.world.root.add(new DirectionalLight3d());
		sun.castsShadows = true;
		one.findFileNode("lid").transform.position.y += 1;
		SkinningTests.frame();
		var casters = SkinningTests.app.renderer.installedShadows;
		var highest = Math.NEGATIVE_INFINITY;
		for (i in 0...casters.count)
			highest = Math.max(highest, casters.boxes[i * 6 + 4]);
		check(casters.count == 5 && near(highest, 3.5), 'the lid casts from where it is (${casters.count}, $highest)');
		one.findFileNode("lid").visible = false;
		SkinningTests.frame();
		check(casters.count == 2, "hidden, it doesn't cast");
	}

	static function sockets():Void {
		var scene = started();
		var hero = model(scene, "held.gltf");
		var grip = hero.findFileNode("grip");
		check(grip != null && grip.parent.name == "strap" && grip.parent.parent.name == "Arm", "a socket is under the nodes above it, and its bone's");
		check(hero.findFileNode("Arm") == null && hero.findFileNode("Armature") == null, "a bone isn't a file node");
		var sword = grip.add(new Node3d());
		SkinningTests.frame(0);
		var place = sword.computeWorldPosition();
		check(near(place.x, .5) && near(place.y, 1) && near(place.z, -5), "at rest, where the file places it");
		hero.animator.play("Wave", 0);
		SkinningTests.frame(.5);
		place = sword.computeWorldPosition();
		check(near(place.x, .5 * Math.sqrt(.5), 1e-3)
			&& near(place.y, 1 + .5 * Math.sqrt(.5), 1e-3), 'it follows the bone (${place.x}, ${place.y})');
		// Sword is a mesh under Arm: its first corner at .5, 1 at rest.
		var index = -1;
		for (i => mesh in hero.meshes)
			if (mesh.name == "Sword")
				index = i;
		var held = corners(hero)[index].copy();
		var node = hero.findFileNode("Sword");
		check(isAt(corners(hero)[index], held), "a mesh under a bone stays at it as its node is found");
		var tip = held[0], up = held[1];
		node.transform.position.x += 1;
		check(isAt(corners(hero)[index], [tip + Math.sqrt(.5), up + Math.sqrt(.5)]), "and moves from there");
		node.visible = false;
		check(corners(hero)[index] == null, "and is hidden");
		var body = hero.findFileNode("Body");
		var other = hero.meshes[index == 0 ? 1 : 0];
		SkinningTests.frame(0);
		var before = hero.computeBounds(new Aabb3d());
		body.transform.position.x += 10;
		SkinningTests.frame(0);
		check(other.name == "Body" && near(hero.computeBounds().maxX, before.maxX), "a skinned mesh is moved by its bones alone");
		hero.dispose();
		check(grip.disposed && sword.disposed, "disposed with the model");
	}

	static function replacing():Void {
		var scene = started();
		model(scene, "bare.gltf").dispose();
		var one = model(scene, "chest.gltf");
		var lid = one.findFileNode("lid");
		lid.transform.position.y += 1;
		one.modelHandle = SkinningTests.data("bare.gltf");
		for (_ in 0...4)
			SkinningTests.frame();
		check(isAt(corners(one)[1], [1, 1, -5]) && one.findFileNode("lid") == null, "in data without the node, its meshes are at rest");
		one.modelHandle = SkinningTests.data("chest.gltf");
		for (_ in 0...4)
			SkinningTests.frame();
		check(isAt(corners(one)[1], [1, 2, -5]) && one.findFileNode("lid") == lid, "in data with it, the node moves them again");
		one.modelHandle = ResourceHandle.none;
		SkinningTests.frame();
		check(one.findFileNode("lid") == null, "without data, a node isn't found");
	}

	static function main():Void {
		for (test in [locating, moving, turning, hiding, shadows, sockets, replacing])
			test();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
