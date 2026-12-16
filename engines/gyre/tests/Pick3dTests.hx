import haxe.io.Bytes;
import helix.geometry.MeshData;
import helix.geometry.Ray3d;
import helix.geometry.RayHit3d;
import helix.gyre.Application;
import helix.gyre.ApplicationPlatform;
import helix.gyre.DirectionalLight3d;
import helix.gyre.SceneLayer3d;
import helix.gyre.Material3d;
import helix.gyre.Model3d;
import helix.gyre.ModelSkeleton;
import helix.gyre.Node3d;
import helix.gyre.ParticleEmitter3d;
import helix.gyre.ResourceHandle;
import helix.gyre.Sprite3d;
import helix.math.Matrix4;
import helix.math.Quaternion;
import helix.math.Random;
import helix.math.Vector3;
import helix.services.assets.FileSystemSource;
import helix.services.images.ImageData;
import helix.services.models.ModelData;

/** A scene whose code is provided by the test: its enter, each fixed step and its update, each called with the scene. */
class Picked3dScene extends LayeredScene {
	/** Gets or sets the code called in enter, or null. */
	public var onEnter:Picked3dScene->Void = null;

	/** Gets or sets the code called at each fixed step, or null. */
	public var onStep:Picked3dScene->Void = null;

	/** Gets or sets the code called in update, or null. */
	public var onUpdate:Picked3dScene->Void = null;

	/** Creates a scene without code. */
	public function new() {
		super();
	}

	override public function preload(resources:helix.gyre.Resources):Void
		for (path in ["robot.glb", "warden.gltf", "outfit.gltf"])
			resources.loadModelData(path);

	override public function enter():Void
		if (onEnter != null)
			onEnter(this);

	override public function fixedUpdate(step:Float):Void
		if (onStep != null)
			onStep(this);

	override public function update(delta:Float):Void
		if (onUpdate != null)
			onUpdate(this);
}

/** Checks `SceneLayer3d.pick`, `SceneLayer3d.pickRay` and `Node3d.pickable` over the platform's fakes: the hit's point, distance and normal in
	the world, under turned, scaled, mirrored and flattened parents; a surface's back not hit, as it isn't drawn; the near and the far
	planes; the window's visible area; ties; hidden nodes, parts and layers, `pickable`, and a layer outside a scene; a ray of any length,
	behind the camera, and one without a direction; textures, files and images that load and that fail, a mesh released or emptied;
	blended, transparent and shaded surfaces; sprites facing the camera, anchored, with a material; a node between its fixed steps, in
	`enter`, `fixedUpdate` and `update`; a skinned model in its bind pose, posed, culled, before its first frame, bound to another, a mesh
	under its bone and a node on it; picking leaving the frame's draws as they are; and every place and ray in random scenes of these
	compared with every triangle placed on the CPU. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
@:access(SamplingTests)
class Pick3dTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function near(a:Float, b:Float, tolerance = 1e-9):Bool
		return Math.abs(a - b) <= tolerance;

	static function isAt(v:Vector3, x:Float, y:Float, z:Float, tolerance = 1e-9):Bool
		return near(v.x, x, tolerance) && near(v.y, y, tolerance) && near(v.z, z, tolerance);

	static var system:FakeSystem;
	static var graphics:RecordingGraphics;
	static var decoder:PaintedDecoder;
	static var window:FakeWindow;
	static var app:Application;

	static function fakes(?options:helix.gyre.ApplicationOptions):ApplicationPlatform {
		system = new FakeSystem();
		graphics = new RecordingGraphics();
		decoder = new PaintedDecoder();
		var files = new FakeFileSystem();
		files.files.set("robot.glb", SamplingTests.robotFile());
		files.files.set("warden.gltf", Bytes.ofString(SkinnedFiles.model()));
		files.files.set("outfit.gltf", Bytes.ofString(SkinnedFiles.model(false, false, false)));
		files.files.set("image.png", Bytes.ofString("4x2 ff00ff00"));
		files.files.set("bad.png", Bytes.ofString("junk"));
		window = new FakeWindow();
		window.logicalWidth = 100;
		window.logicalHeight = 75;
		var devices = new FakeDevices();
		var saves = new FakeFileSystem();
		return {
			window: window,
			events: new FakeEvents(),
			graphics: graphics,
			system: system,
			keyboard: devices,
			mouse: devices,
			gamepads: devices,
			touch: devices,
			imageDecoder: decoder,
			saveFiles: saves,
			sources: [new FileSystemSource(files)],
			polled: [files, saves]
		};
	}

	static function frame(seconds = 1 / 60):Void {
		system.now += seconds;
		app.frame();
	}

	// An application at a design of 100 by 75, the scene entered with its camera at the origin facing -z, then its enter's code.
	static function started(?build:Picked3dScene->Void, ?scene:Picked3dScene):Picked3dScene {
		if (scene == null)
			scene = new Picked3dScene();
		scene.onEnter = s -> {
			s.world.camera.transform.position.set(0, 0, 0);
			if (build != null)
				build(s);
		};
		Application.createPlatform = fakes;
		app = new Application({title: "Picking", designWidth: 100, designHeight: 75});
		app.start(scene);
		for (_ in 0...6)
			frame();
		check(app.scene == scene, "the scene is entered");
		return scene;
	}

	static function model(parent:Node3d, mesh:MeshData, x:Float, y:Float, z:Float, ?material:ResourceHandle<Material3d>):Model3d {
		var node = parent.add(Model3d.fromMesh(app.resources.createMeshData(mesh), material));
		node.transform.position.set(x, y, z);
		return node;
	}

	static function box(parent:Node3d, x:Float, y:Float, z:Float, size = 2.):Model3d
		return model(parent, MeshData.fromBox(size, size, size), x, y, z);

	static function ray(x:Float, y:Float, z:Float, dx:Float, dy:Float, dz:Float):Ray3d
		return new Ray3d().set(x, y, z, dx, dy, dz);

	static final hit = new RayHit3d();

	static function places():Void {
		var target:Model3d = null;
		var scene = started(s -> target = box(s.world.root, 0, 0, -6));
		var world = scene.world;
		check(world.pick(50, 37.5, hit) == target, "the model at the view's middle is hit");
		check(near(hit.distance, 5) && isAt(hit.point, 0, 0, -5) && isAt(hit.normal, 0, 0, 1) && hit.triangleIndex == -1,
			'the hit is its front face\'s (${hit.distance}, ${hit.point.x}, ${hit.point.y}, ${hit.point.z})');
		check(world.pick(50, 37.5) == target, "without an out");
		// A corner of the front face, projected, then a little inside and outside it.
		var corner = world.camera.project(1, 1, -5);
		check(world.pick(corner.x - .01, corner.y + .01) == target
			&& world.pick(corner.x + .01, corner.y + .01) == null
			&& world.pick(corner.x - .01, corner.y - .01) == null,
			"it is hit to its edges as drawn");
		hit.distance = 123;
		hit.point.set(1, 2, 3);
		hit.normal.set(4, 5, 6);
		hit.triangleIndex = 7;
		check(world.pick(1, 1, hit) == null && hit.distance == 123 && isAt(hit.point, 1, 2, 3) && isAt(hit.normal, 4, 5, 6) && hit.triangleIndex == 7,
			"a place without a node leaves the out as it was");
		check(world.pick(50, 37.5, hit) == target && hit.triangleIndex == -1, "a hit's triangle isn't stated");
		// A place off the middle: the distance is along the place's ray, not the depth.
		var place = world.camera.project(.8, .6, -5);
		check(world.pick(place.x, place.y, hit) == target
			&& near(hit.distance, Math.sqrt(.64 + .36 + 25), 1e-6)
			&& isAt(hit.point, .8, .6, -5, 1e-6),
			"the distance is the camera's to the point");
		var front = box(world.root, 0, 0, -3, .5),
			back = box(world.root, 0, 0, -220, 400);
		check(world.pick(50, 37.5) == front, "the nearest is hit, not the last in the tree");
		check(world.pick(corner.x + .01, corner.y + .01) == back, "and the one behind beside it");
		check(world.pick(.1, 37) == back && world.pick(99.9, 37) == back && world.pick(50, .1) == back && world.pick(50, 74.9) == back,
			"a place at the visible area's edge has the node there");
		check(world.pick(-.1, 37) == null && world.pick(100, 37) == null && world.pick(50, -.1) == null && world.pick(50, 75) == null,
			"a place outside the visible area doesn't return a node");
		check(world.pick(Math.NaN, 37) == null
			&& world.pick(50, Math.POSITIVE_INFINITY) == null, "and one that isn't a number doesn't either");
		// Every face's middle, on the edge two triangles share, under turned and scaled parents, through a turned camera.
		var random = new Random(7);
		front.visible = back.visible = false;
		for (i in 0...40) {
			random.nextRotation(target.transform.rotation);
			target.transform.scale.set(random.nextRange(.2, 2), random.nextRange(.2, 2), random.nextRange(.2, 2));
			target.transform.position.set(random.nextRange(-20, 20), random.nextRange(-20, 20), random.nextRange(-20, 20));
			world.camera.transform.position.set(random.nextRange(-30, 30), random.nextRange(-30, 30), random.nextRange(-30, 30));
			var center = target.transform.position;
			world.camera.transform.lookAt(center.x, center.y, center.z);
			check(world.pick(50, 37.5, hit) == target, 'the model the camera faces is hit at the middle ($i)');
			var matrix = target.computeWorld();
			var eye = world.camera.transform.position;
			for (side in [[1, 0, 0], [-1, 0, 0], [0, 1, 0], [0, -1, 0], [0, 0, 1], [0, 0, -1]]) {
				var at = matrix.transformPoint(side[0], side[1], side[2]);
				var normal = [at.x - center.x, at.y - center.y, at.z - center.z];
				var dx = at.x - eye.x, dy = at.y - eye.y, dz = at.z - eye.z;
				if (dx * normal[0] + dy * normal[1] + dz * normal[2] > -.1)
					continue;
				check(world.pickRay(ray(eye.x, eye.y, eye.z, dx, dy, dz), hit) == target
					&& near(hit.distance, 1, 1e-9)
					&& isAt(hit.point, at.x, at.y, at.z, 1e-9),
					'a ray at the middle of a face doesn\'t pass between its triangles ($i)');
			}
		}
	}

	static function faces():Void {
		var floor:Model3d = null, room:Model3d = null;
		var scene = started(s -> {
			floor = model(s.world.root, MeshData.fromPlane(4, 4, 1, 1), 0, 0, -6);
			room = box(s.world.root, 0, 20, -6, 6);
		});
		var world = scene.world;
		var down = ray(0, 5, -6, 0, -1, 0), up = ray(0, -5, -6, 0, 1, 0);
		check(world.pickRay(down, hit) == floor && near(hit.distance, 5) && isAt(hit.normal, 0, 1, 0), "a plane is hit from its front");
		check(world.pickRay(up) == room, "and not from its back, which isn't drawn");
		floor.transform.scale.set(-1, 1, 1);
		check(world.pickRay(down, hit) == floor && isAt(hit.normal, 0, 1, 0) && world.pickRay(up) == room, "mirrored across, the same side is drawn and hit");
		floor.transform.scale.set(1, -1, 1);
		check(world.pickRay(up, hit) == floor && near(hit.distance, 5) && isAt(hit.normal, 0, -1, 0) && world.pickRay(down) == null,
			"mirrored up and down, it is drawn and hit from below");
		floor.transform.scale.set(-1, -1, -1);
		check(world.pickRay(up) == floor && world.pickRay(down) == null, "mirrored on every axis, from below");
		floor.transform.scale.set(1, 1, 1);
		var parent = world.root.add(new Node3d());
		parent.transform.scale.set(1, -1, 1);
		parent.add(floor);
		check(world.pickRay(up) == floor && world.pickRay(down) == null, "and so under a mirrored parent");
		check(world.pickRay(ray(0, 20, -6, 1, .2, .3)) == null, "a closed model isn't hit from inside it");
		// Scaled unevenly: the point, the distance and the normal are the world's.
		var tall = model(world.root, MeshData.fromBox(2, 2, 2), 10, 0, 0);
		tall.transform.scale.set(3, .5, 2);
		check(world.pickRay(ray(10, 5, 1, 0, -1, 0), hit) == tall
			&& near(hit.distance, 4.5)
			&& isAt(hit.point, 10, .5, 1)
			&& isAt(hit.normal, 0, 1, 0),
			"a model scaled unevenly is hit in the world's units");
		Quaternion.fromAxisAngle(0, 0, 1, Math.PI / 4, parent.transform.rotation);
		parent.transform.scale.set(4, 1, 1);
		parent.transform.position.set(40, 0, 0);
		var slanted = parent.add(model(world.root, MeshData.fromBox(2, 2, 2), 0, 0, 0));
		Quaternion.fromAxisAngle(0, 0, 1, .6, slanted.transform.rotation);
		check(world.pickRay(ray(40, 30, 0, 0, -1, 0), hit) == slanted, "a model skewed by its parents' scales is hit");
		var matrix = slanted.computeWorld();
		// Its normal is square to two edges of the face hit, as placed.
		var squares = 0;
		for (axis in [[1, 0, 0], [0, 1, 0], [0, 0, 1]]) {
			var edge = matrix.transformDirection(axis[0], axis[1], axis[2]);
			if (Math.abs(edge.x * hit.normal.x + edge.y * hit.normal.y + edge.z * hit.normal.z) < 1e-9)
				squares++;
		}
		check(squares == 2 && near(hit.normal.length, 1) && hit.normal.y > 0, "its normal is square to the face as skewed, of length 1");
		// Flattened to a thickness of 0, the box's top and bottom are in one plane and drawn; to a point, it isn't.
		tall.transform.scale.set(1, 0, 1);
		check(world.pickRay(ray(10.3, 5, .4, 0, -2, 0), hit) == tall && near(hit.distance, 2.5) && isAt(hit.normal, 0, 1, 0),
			"a model flattened to a plane is hit on it");
		tall.transform.scale.set(0, 0, 0);
		check(world.pickRay(ray(10, 5, 0, 0, -1, 0)) == null, "and a model scaled to 0 isn't hit");
	}

	static function planes():Void {
		var nearer:Model3d = null, farther:Model3d = null;
		var scene = started(s -> {
			nearer = box(s.world.root, 0, 0, -3);
			farther = box(s.world.root, 0, 0, -30, 10);
		});
		var world = scene.world, camera = world.camera;
		check(world.pick(50, 37.5) == nearer, "the nearer box is hit");
		camera.near = 3;
		check(world.pick(50, 37.5, hit) == farther
			&& near(hit.distance, 25), "cut by the near plane, the box behind its drawn part is hit");
		camera.near = .1;
		nearer.visible = false;
		camera.far = 24.9;
		check(world.pick(50, 37.5) == null, "past the far plane, the box isn't hit");
		camera.far = 25.1;
		check(world.pick(50, 37.5) == farther, "before it, it is");
		// Off the middle, the plane is flat: 25 deep, though farther along the ray.
		var place = camera.project(4, 4, -25);
		check(world.pick(place.x, place.y, hit) == farther && hit.distance > 25.1, "the planes are flat, not round");
		camera.far = 24.9;
		check(world.pickRay(ray(0, 0, 0, 0, 0, -1)) == farther, "a ray isn't cut by the camera's planes");
	}

	static function hiding():Void {
		var front:Model3d = null, parent:Node3d = null, back:Model3d = null;
		var scene = started(s -> {
			back = box(s.world.root, 0, 0, -10);
			parent = s.world.root.add(new Node3d());
			front = box(parent, 0, 0, -5);
		});
		var world = scene.world;
		var picked = () -> {
			var node = world.pick(50, 37.5);
			check(node == world.pickRay(ray(0, 0, 0, 0, 0, -1)), "the ray hits what the place does");
			return node;
		};
		check(picked() == front && front.pickable, "a node is pickable by default");
		front.pickable = false;
		check(picked() == back, "a node with pickable false isn't hit, and the one behind it is");
		graphics.forget();
		frame();
		check([for (d in graphics.draws) if (d.pipeline.depthTest == LessEqual) d].length == 2, "but it is drawn");
		front.pickable = true;
		parent.pickable = false;
		check(picked() == back, "and one under a node with pickable false isn't either");
		parent.pickable = true;
		front.visible = false;
		check(picked() == back, "a hidden node isn't hit");
		front.visible = true;
		parent.visible = false;
		check(picked() == back, "and one under a hidden node isn't either");
		parent.visible = true;
		front.meshes[0].visible = false;
		check(picked() == back, "a model whose part is hidden isn't hit");
		front.meshes[0].visible = true;
		world.root.pickable = false;
		check(picked() == null, "the root's pickable false excludes the layer");
		world.root.pickable = true;
		world.root.visible = false;
		check(picked() == null, "and so does a hidden root");
		world.root.visible = true;
		world.visible = false;
		check(picked() == null, "a hidden layer's nodes aren't hit");
		world.visible = true;
		front.tint = 0x00ffffff;
		check(picked() == front, "a color's alpha isn't read");
		// Particles and lights aren't hit.
		var emitter = world.root.add(new ParticleEmitter3d(10));
		emitter.transform.position.set(0, 0, -2);
		emitter.burst(10, 0, 0, -2);
		world.root.add(new DirectionalLight3d());
		frame();
		check(picked() == front, "particles and lights aren't hit");
		var child = box(front, 0, 0, 3, .5);
		check(picked() == child, "a model under a model is hit itself");
		child.dispose();
		check(picked() == front, "and not once disposed");
		parent.remove(front);
		check(picked() == back, "a node removed isn't hit");
		var unentered = new Picked3dScene();
		box(unentered.world.root, 0, 0, 0);
		check(unentered.world.pick(50, 37.5) == null && unentered.world.pickRay(ray(0, 0, 5, 0, 0, -1)) == null,
			"a scene that isn't entered doesn't return a node");
		var loose = new SceneLayer3d();
		loose.camera.transform.position.set(0, 0, 0);
		loose.root.add(front);
		check(loose.pick(50, 37.5) == null
			&& loose.pickRay(ray(0, 0, 0, 0, 0, -1)) == null, "a layer outside a scene doesn't return a node");
		scene.addSceneLayer(loose);
		check(loose.pick(50, 37.5) == front && world.pick(50, 37.5) == back, "and in a scene, each layer returns its own node");
		scene.removeSceneLayer(loose);
		check(loose.pick(50, 37.5) == null, "once removed, it isn't");
	}

	static function rays():Void {
		var target:Model3d = null;
		var scene = started(s -> target = box(s.world.root, 0, 0, 12));
		var world = scene.world;
		check(world.pickRay(ray(0, 0, 0, 0, 0, 1), hit) == target && near(hit.distance, 11) && isAt(hit.normal, 0, 0, -1),
			"a ray hits a model behind the camera, which hasn't been drawn in view");
		check(world.pickRay(ray(0, 0, 0, 0, 0, 22), hit) == target
			&& near(hit.distance, .5)
			&& isAt(hit.point, 0, 0, 11)
			&& near(hit.normal.length, 1),
			"a direction of any length: the distance is in its lengths, the point where it is");
		check(world.pickRay(ray(0, 0, 0, 0, 0, 1e-6), hit) == target && near(hit.distance, 11e6, 1), "a short one too");
		check(world.pickRay(ray(0, 0, 20, 0, 0, 1)) == null, "a model behind a ray's origin isn't hit");
		check(world.pickRay(ray(0, 0, 0, 0, 0, 0)) == null
			&& world.pickRay(ray(0, 0, 0, Math.NaN, 0, 0)) == null
			&& world.pickRay(ray(Math.NaN, 0, 0, 0, 0, 1)) == null,
			"a ray without a direction doesn't hit anything");
		var shot = ray(0, 0, 0, 0, 0, 3);
		world.pickRay(shot, hit);
		check(isAt(shot.origin, 0, 0, 0) && isAt(shot.direction, 0, 0, 3), "the ray is unchanged");
		check(world.pickRay(ray(1.5, 0, 0, 0, 0, 1)) == null, "a ray beside the model doesn't hit it");
		// From within a model's box, beside the model, with a model found before it inside it.
		box(world.root, -30, 0, 0, .2);
		var ball = model(world.root, MeshData.fromSphere(1, 16, 12), -30, 0, 0);
		check(world.pickRay(ray(-29.1, .9, .9, -1, -.9, -.95)) == ball, "a ray from within a model's box hits the model");
		// A ray along a face doesn't hit the face, and hits the edge it meets.
		var floor = model(world.root, MeshData.fromPlane(4, 4, 1, 1), 30, 0, 0);
		check(world.pickRay(ray(20, 0, 0, 1, 0, 0)) == null, "a ray along a plane doesn't hit it");
		check(world.pickRay(ray(20, 1e-3, 0, 1, -1e-4, 0), hit) == floor && near(hit.distance, 10, 1e-6), "one almost along it does");
	}

	static function ties():Void {
		var first:Model3d = null, second:Model3d = null;
		var scene = started(s -> {
			first = box(s.world.root, 0, 0, -5);
			second = box(s.world.root, 0, 0, -5);
		});
		var world = scene.world;
		check(world.pick(50, 37.5) == second, "of two at the same distance, the later in the tree's order is hit");
		world.root.add(first);
		check(world.pick(50, 37.5) == first, "added again, the other is later");
	}

	static function resources():Void {
		var scene = started();
		var world = scene.world, resources = app.resources;
		var picked = () -> world.pick(50, 37.5);
		decoder.hold = true;
		var textured = resources.createMaterial3d();
		textured.resource.textureHandle = resources.loadImageData("image.png");
		var target = model(world.root, MeshData.fromBox(2, 2, 2), 0, 0, -5, textured);
		frame();
		check(picked() == null, "a model whose texture loads isn't drawn or hit");
		decoder.hold = false;
		for (_ in 0...3)
			frame();
		check(picked() == target, "and is once it is ready");
		var failing = resources.createMaterial3d();
		failing.resource.textureHandle = resources.loadImageData("bad.png");
		for (_ in 0...3)
			frame();
		check(failing.resource.textureHandle.failed, "the texture failed");
		target.materialHandle = failing;
		check(picked() == target, "a model drawn magenta is hit");
		target.materialHandle = ResourceHandle.none;
		for (blend in [helix.gyre.BlendMode.Alpha, helix.gyre.BlendMode.Add]) {
			textured.resource.blend = blend;
			textured.resource.color = 0x00ffffff;
			check(picked() == target, 'a transparent surface is hit ($blend)');
		}
		textured.resource.blend = Opaque;
		var sway = resources.createMaterial3d(resources.createShader(Material3d.compileSurface("shaders/sway.glsl")));
		sway.resource.setShaderValue("lift", 100);
		target.materialHandle = sway;
		frame();
		check(picked() == target, "a surface shader's moved vertices are hit where they were before it");
		target.materialHandle = ResourceHandle.none;
		// A file that doesn't load, and one whose loading hasn't ended.
		var gone = world.root.add(new Model3d(resources.loadModelData("gone.glb")));
		gone.transform.position.set(0, 0, -2);
		check(picked() == target, "a model whose file loads isn't hit");
		for (_ in 0...4)
			frame();
		check(gone.modelHandle.failed && picked() == target, "and one whose file failed isn't either");
		check(world.root.add(new Model3d()).meshes.length == 0 && picked() == target, "and one without data isn't either");
		// A mesh without its positions, and one released.
		target.meshes[0].meshHandle.resource.positions = [];
		check(picked() == null, "a model whose mesh's positions were discarded isn't hit");
		var mesh = resources.createMeshData(MeshData.fromBox(2, 2, 2));
		target.meshes[0].meshHandle = mesh;
		check(picked() == target, "a part's new mesh is hit");
		mesh.resource.indices = null;
		mesh.resource.positions = [-1., -1, 0, 1, -1, 0, 0, 1, 0];
		check(picked() == target, "a mesh without indices is hit in its vertices' order");
		mesh.resource.positions = [1., -1, 0, -1, -1, 0, 0, 1, 0];
		check(picked() == null, "its back isn't");
		mesh.resource.positions = [];
		frame();
		check(picked() == null, "a mesh without a vertex isn't");
	}

	static function sprites():Void {
		var sprite:Sprite3d = null;
		var scene = started(s -> {
			sprite = s.world.root.add(new Sprite3d(null, 2, 1));
			sprite.transform.position.set(0, 0, -5);
		});
		var world = scene.world, camera = world.camera;
		var at = (x:Float, y:Float, ?out:RayHit3d) -> {
			var place = camera.project(x, y, -5);
			return world.pick(place.x, place.y, out);
		};
		check(at(.99, .49) == sprite && at(-.99, -.49, hit) == sprite && at(1.01, 0) == null && at(0, .51) == null, "a sprite is hit within its rectangle");
		check(isAt(hit.point, -.99, -.49, -5, 1e-6) && isAt(hit.normal, 0, 0, 1, 1e-9), "at a point on it, its normal toward the camera");
		sprite.anchorX = 0;
		sprite.anchorY = 1;
		check(at(.01, -.01) == sprite && at(1.99, -.99) == sprite && at(-.01, -.01) == null && at(.5, .01) == null, "about its anchor");
		sprite.anchorX = sprite.anchorY = .5;
		var parent = world.root.add(new Node3d());
		parent.transform.scale.set(2, 3, 1);
		Quaternion.fromAxisAngle(0, 0, 1, 1, sprite.transform.rotation);
		parent.add(sprite);
		check(at(0, 0) == sprite, "under a scaled parent");
		sprite.transform.rotation.set(0, 0, 0, 1);
		check(at(1.99, 1.49) == sprite && at(2.01, 0) == null && at(0, 1.51) == null, "it is as large as its scale, unturned");
		sprite.tint = 0x00ffffff;
		check(at(0, 0) == sprite, "its color's alpha isn't read");
		// The camera turned: the sprite faces it, wherever it is.
		world.root.add(sprite);
		camera.transform.position.set(5, 0, -5);
		camera.transform.lookAt(0, 0, -5);
		check(world.pick(50, 37.5, hit) == sprite && isAt(hit.normal, 1, 0, 0, 1e-9) && near(hit.distance, 5, 1e-9), "it faces the camera from its side");
		check(world.pickRay(ray(5, 0, -5.9, -1, 0, 0)) == sprite, "a ray from the camera's side hits its whole width");
		check(world.pickRay(ray(-5, 0, -5.9, 1, 0, 0), hit) == sprite && isAt(hit.normal, -1, 0, 0, 1e-9),
			"and so does one from behind it, its normal toward the ray");
		check(world.pickRay(ray(0, 0, 0, 0, 0, -1)) == null, "one along it doesn't hit it");
		camera.transform.position.set(0, 0, 0);
		camera.transform.rotation.set(0, 0, 0, 1);
		check(world.pickRay(ray(.9, 0, 5, 0, 0, -1)) == sprite, "the camera turned back, a ray hits the sprite facing where it is now");
		// A sprite as large as it is, behind and before a model.
		var target = box(world.root, 0, 0, -7);
		check(world.pick(50, 37.5) == sprite, "a sprite before a model is hit");
		sprite.transform.position.set(0, 0, -9);
		check(world.pick(50, 37.5) == target, "and one behind it isn't");
		target.visible = false;
		sprite.width = 0;
		check(world.pick(50, 37.5) == null, "a sprite of 0 width isn't hit");
		sprite.width = -2;
		check(world.pick(50, 37.5) == sprite, "one of a negative width is, about its anchor");
		sprite.width = 2;
		// Its image and its material's loads.
		decoder.hold = true;
		sprite.imageHandle = app.resources.loadImageData("image.png");
		frame();
		check(world.pick(50, 37.5) == null, "a sprite whose image loads isn't hit");
		var shade = app.resources.createMaterial3d();
		sprite.materialHandle = shade;
		check(world.pick(50, 37.5) == null, "and one whose material doesn't have a texture isn't either");
		var painted = app.resources.createMaterial3d();
		painted.resource.textureHandle = app.resources.createImageData(ImageData.checked(2, 2, 1, 1, 0xffffffff, 0xffffffff));
		sprite.materialHandle = painted;
		check(world.pick(50, 37.5) == sprite, "with a material's own texture, its image isn't drawn, and it is hit");
		decoder.hold = false;
		for (_ in 0...3)
			frame();
		sprite.materialHandle = shade;
		check(world.pick(50, 37.5) == sprite, "and once its image is ready");
		shade.resource.textureHandle = app.resources.loadImageData("late.png");
		check(world.pick(50, 37.5) == null, "a sprite whose material's texture loads isn't");
		for (_ in 0...3)
			frame();
		check(shade.resource.textureHandle.failed && world.pick(50, 37.5) == sprite, "one whose material's texture failed is, magenta");
		sprite.materialHandle = ResourceHandle.none;
		sprite.imageHandle = app.resources.loadImageData("bad.png");
		for (_ in 0...3)
			frame();
		check(sprite.imageHandle.failed && world.pick(50, 37.5) == sprite, "one whose image failed is, magenta");
	}

	static function steps():Void {
		var moved:Model3d = null;
		var inEnter:Node3d = null,
			inStep:Node3d = null,
			inUpdate:Node3d = null,
			besideUpdate:Node3d = null,
			rayUpdate:Node3d = null;
		var scene = new Picked3dScene();
		var pickAt = (x:Float) -> {
			var place = scene.world.camera.project(x, 0, -9);
			return scene.world.pick(place.x, place.y);
		};
		scene.onStep = s -> {
			moved.transform.position.x += 1;
			inStep = pickAt(moved.transform.position.x);
		};
		scene.onUpdate = s -> {
			var drawn = moved.computeDrawnPosition().x;
			inUpdate = pickAt(drawn);
			besideUpdate = pickAt(drawn + .3);
			rayUpdate = s.world.pickRay(ray(drawn, 0, 0, 0, 0, -1));
		};
		started(s -> {
			moved = box(s.world.root, -3, 0, -9, .4);
			inEnter = pickAt(-3);
		}, scene);
		check(inEnter == moved, "a model added in enter is hit there, before the first frame is drawn");
		moved.transform.position.x = -3;
		frame(.02);
		var between = moved.computeDrawnPosition().x;
		check(Math.abs(between - moved.transform.position.x) > .1, 'the model is drawn between its steps ($between, ${moved.transform.position.x})');
		check(inStep == moved, "in a fixed step, it is hit where the step placed it");
		check(inUpdate == moved && besideUpdate == null && rayUpdate == moved, "in update, where it is drawn");
		check(pickAt(between) == moved && pickAt(between + .3) == null, "and after the frame, where it was drawn");
	}

	// A model of a file's data, playing an animation paused at a time when one is named.
	static function posed(parent:Node3d, path:String, ?animation:String, time = 0.):Model3d {
		var node = parent.add(new Model3d(app.resources.loadModelData(path)));
		if (animation != null) {
			node.animator.base.play(animation, 0);
			node.animator.base.time = time;
			node.animator.base.pause();
		}
		return node;
	}

	static function poses():Void {
		var warden:Model3d = null;
		var scene = started(s -> warden = posed(s.world.root, "warden.gltf"));
		var world = scene.world;
		warden.transform.position.set(0, 0, -5);
		// Body is a quad from 0, 0 to 1, 2, its upper half's corners on Arm, at 0, 1; Sword a triangle from .5, 1 to .6, 1.1.
		var at = (x:Float, y:Float) -> world.pickRay(ray(x, y, 5, 0, 0, -1), hit);
		check(at(.9, 1.9) == warden && at(.1, .1) == warden && at(-.2, 1) == null, "a skinned model whose skeleton isn't read is hit in its bind pose");
		check(warden.animator.base != null, "its skeleton is read");
		frame();
		warden.animator.base.play("Wave", 0);
		warden.animator.base.time = 1;
		warden.animator.base.pause();
		// Arm turned a quarter about z: its corners 0, 2 and 1, 2 are at -1, 1 and -1, 2.
		check(at(.9, 1.9) == warden, "before the next pose is computed, the last one drawn is hit");
		for (_ in 0...4)
			frame();
		check(at(.9, 1.9) == null && at(-.9, 1.5) == warden && isAt(hit.normal, 0, 0, 1) && near(hit.distance, 10), "posed, where its pose draws it");
		check(at(-.2, 1.2) == warden, "its blended triangles between its bones");
		// The sword's corner .5, 1 turned about 0, 1: at 0, 1.5. The body doesn't cover it once hidden.
		warden.meshes[1].visible = false;
		check(at(-.03, 1.53) == warden && at(.53, 1.03) == null, "a mesh under a bone is hit at the bone's place");
		warden.meshes[1].visible = true;
		// Behind the camera, the pose is as current.
		warden.transform.position.set(0, 0, 25);
		frame();
		check(world.pickRay(ray(-.9, 1.5, 50, 0, 0, -1), hit) == warden
			&& near(hit.distance, 25), "a posed model out of view is hit in its pose");
		// Not drawn for frames: hidden with its animation advanced, then shown.
		warden.transform.position.set(0, 0, -5);
		warden.visible = false;
		warden.animator.base.time = 0;
		frame();
		warden.visible = true;
		check(at(.9, 1.9) == warden && at(-.9, 1.5) == null, "shown again, it is hit in the pose it has now");
		// One just added, posed before its first frame.
		var fresh = posed(world.root, "warden.gltf", "Wave", 1);
		fresh.transform.position.set(5, 0, -5);
		check(at(4.1, 1.5) == fresh && at(5.9, 1.9) == null, "a model added and posed is hit before its first frame");
		frame();
		check(at(4.1, 1.5) == fresh && at(5.9, 1.9) == null, "and after it");
		// Bound to another: the outfit in its owner's pose.
		var outfit = posed(world.root, "outfit.gltf");
		outfit.transform.position.set(10, 0, -5);
		outfit.bindSkeleton(fresh);
		frame();
		check(at(9.1, 1.5) == outfit && at(10.9, 1.9) == null, "a bound model is hit in the other's pose");
		// A node on a bone, its model turned with it.
		var hand = fresh.createBoneNode("Arm");
		var held = box(hand, 1, 0, 0, .2);
		frame();
		check(at(5.05, 2.05) == held, "a model on a bone's node is hit at the bone");
		fresh.animator.base.time = 0;
		frame();
		check(at(6.05, 1.05) == held && at(5.05, 2.05) != held, "and follows its pose");
		// Mirrored and posed, the quad's front is the other way, as it is drawn.
		fresh.transform.scale.set(1, 1, -1);
		check(at(5.5, .5) == null
			&& world.pickRay(ray(5.5, .5, -20, 0, 0, 1)) == fresh, "a mirrored posed model is hit from the side drawn");
		fresh.transform.scale.set(1, 1, 1);
		// A surface shader draws its rigid parts through the palette, and a failed texture draws its bind pose.
		fresh.animator.base.time = 1;
		frame();
		var failing = app.resources.createMaterial3d();
		failing.resource.textureHandle = app.resources.loadImageData("bad.png");
		fresh.materialHandle = failing;
		check(at(4.1, 1.5) == null, "while its texture loads, a posed model isn't hit");
		for (_ in 0...3)
			frame();
		check(at(5.9, 1.9) == fresh && at(4.1, 1.5) == null, "once it failed, the model is drawn and hit in its bind pose");
		// The meshes' bones unknown while the file is read again: the sword isn't drawn until then.
		var late = posed(world.root, "warden.gltf", "Wave", 0);
		late.transform.position.set(20, 0, -5);
		late.meshes[1].visible = false;
		check(at(20.53, 1.03) == null, "a mesh under a bone isn't hit until its file is read for the bone");
		for (_ in 0...4)
			frame();
		check(at(20.53, 1.03) == late, "and is once it is");
		// Smaller than the slack of the frustum around a ray far from the origin.
		var tiny = posed(world.root, "warden.gltf", "Lift", 1);
		tiny.transform.position.set(1e6, 0, 0);
		tiny.transform.scale.set(.001, .001, .001);
		frame();
		frame();
		check(world.pickRay(ray(1e6 + .0005, .0035, 1, 0, 0, -1)) == tiny, "a tiny posed model far from the origin is hit");
	}

	// Picking between frames leaves the frame's draws as they are: the draws and their records of a frame of 0 seconds, with and
	// without picking before it.
	static function undisturbed():Void {
		var scene = started(s -> {
			for (i in 0...4) {
				var robot = posed(s.world.root, "robot.glb", null);
				robot.animator.base.play(robot.animations.animationNames[i], 0);
				robot.transform.position.set(i * 3 - 4.5, -2, -10);
			}
			var sprite = s.world.root.add(new Sprite3d());
			sprite.transform.position.set(0, 0, -4);
			box(s.world.root, 0, 3, -8);
			var sun = s.world.root.add(new DirectionalLight3d());
			sun.castsShadows = true;
		});
		var recorded = () -> {
			graphics.forget();
			frame(0);
			return [
				for (d in graphics.draws)
					'${d.buffers} ${d.bufferOffsets} ${d.count} ${d.firstInstance} ${d.instanceCount} ${d.textures} ' +
					(d.instances != null ? d.instances.toHex() : "") + [for (u in d.uniforms) u != null ? u.toHex() : ""].join(",")
			].join("\n");
		};
		for (_ in 0...10)
			frame();
		frame(0);
		var before = recorded();
		var hits = 0;
		scene.onUpdate = s -> {
			for (i in 0...30)
				if (s.world.pick(i * 3.3, 30 + i % 7 * 3) != null)
					hits++;
			s.world.pickRay(ray(0, 0, 5, 0, 0, -1));
		};
		var after = recorded();
		check(hits > 3 && before == after, 'picking doesn\'t change what a frame draws ($hits hits)');
	}

	// A reference's triangle: its node, its corners in the world, and whether its front is the side its corners are clockwise from, or
	// either side is hit (a sprite's).
	static final triangles:Array<{
		node:Node3d,
		p:Array<Float>,
		mirrored:Bool,
		both:Bool
	}> = [];

	// Every triangle a scene draws, placed in the world from the nodes' transforms and the skeletons' bones.
	static function placeTriangles(node:Node3d, camera:Node3d):Void {
		if (!node.visible || !node.pickable)
			return;
		var world = node.computeWorld();
		var mirrored = world.determinant < 0;
		if (node is Model3d) {
			var model:Model3d = cast node;
			var skeleton:Null<ModelSkeleton> = cast model.posing;
			for (index in 0...model.meshes.length) {
				var part = model.meshes[index];
				if (!part.visible)
					continue;
				var mesh = part.meshHandle.resource;
				var places = [];
				var skin = skeleton != null && skeleton.skeleton != null ? skeleton.skinOf(index) : -1;
				var matrix = world;
				if (skin < 0 && skeleton != null && skeleton.skeleton != null)
					// The warden's sword: under Arm, 1 up at rest.
					matrix = Matrix4.compose(Matrix4.compose(Matrix4.fromTranslation(0, -1, 0), skeleton.boneWorld(skeleton.findBone("Arm"))), world);
				for (v in 0...mesh.vertexCount) {
					var p = new Vector3(mesh.positions[v * 3], mesh.positions[v * 3 + 1], mesh.positions[v * 3 + 2]);
					if (skin >= 0) {
						var data = skeleton.data.skins[skin];
						var sum = 0., moved = new Vector3();
						for (k in 0...4) {
							var weight = mesh.weights[v * 4 + k],
								joint = mesh.jointIndices[v * 4 + k];
							if (weight == 0)
								continue;
							var at = data.inverseBinds[joint].transformPoint(p.x, p.y, p.z);
							skeleton.boneWorld(data.boneIndices[joint]).transformPoint(at.x, at.y, at.z, at);
							moved.set(moved.x + at.x * weight, moved.y + at.y * weight, moved.z + at.z * weight);
							sum += weight;
						}
						p.set(moved.x / sum, moved.y / sum, moved.z / sum);
					}
					matrix.transformPoint(p.x, p.y, p.z, p);
					places.push(p);
				}
				for (k in 0...mesh.triangleCount) {
					var p = [];
					for (c in 0...3) {
						var corner = places[mesh.indices != null ? mesh.indices[k * 3 + c] : k * 3 + c];
						p.push(corner.x);
						p.push(corner.y);
						p.push(corner.z);
					}
					triangles.push({
						node: node,
						p: p,
						mirrored: mirrored,
						both: false
					});
				}
			}
		}
		if (node is Sprite3d) {
			var sprite:Sprite3d = cast node;
			var scale = world.getScale();
			var right = camera.computeWorldDirection(1, 0, 0),
				up = camera.computeWorldDirection(0, 1, 0);
			var corner = (a:Float, b:Float) -> {
				var x = (a - sprite.anchorX) * sprite.width * Math.abs(scale.x), y = (b - sprite.anchorY) * sprite.height * Math.abs(scale.y);
				return [
					world.m12 + right.x * x + up.x * y,
					world.m13 + right.y * x + up.y * y,
					world.m14 + right.z * x + up.z * y
				];
			};
			for (corners in [[[0., 0.], [1., 0.], [1., 1.]], [[0., 0.], [1., 1.], [0., 1.]]]) {
				var p = [];
				for (c in corners)
					p = p.concat(corner(c[0], c[1]));
				triangles.push({
					node: node,
					p: p,
					mirrored: false,
					both: true
				});
			}
		}
		for (child in node.children)
			placeTriangles(child, camera);
	}

	// The nearest of the reference's triangles a ray hits: its node, its distance, the normal toward the ray's origin, and the
	// distance of the nearest triangle of another node (within the same limits), and whether the ray hits an edge of two faces.
	static function nearest(from:Ray3d, least:Float, most:Float):{
		node:Null<Node3d>,
		distance:Float,
		normal:Vector3,
		next:Float,
		edge:Bool
	} {
		var hits = [];
		var at = new RayHit3d();
		var d = from.direction;
		for (t in triangles) {
			var p = t.p;
			if (from.intersectTriangle(p[0], p[1], p[2], p[3], p[4], p[5], p[6], p[7], p[8], at) == null)
				continue;
			var facing = at.normal.x * d.x + at.normal.y * d.y + at.normal.z * d.z;
			if (!t.both && (facing < 0) == t.mirrored)
				continue;
			if (at.distance < least || at.distance > most)
				continue;
			var sign = facing < 0 ? 1 : -1;
			hits.push({node: t.node, distance: at.distance, normal: new Vector3(at.normal.x, at.normal.y, at.normal.z)});
			var normal = hits[hits.length - 1].normal;
			normal.set(normal.x * sign, normal.y * sign, normal.z * sign);
		}
		var node:Null<Node3d> = null,
			distance = Math.POSITIVE_INFINITY,
			normal:Vector3 = null;
		for (h in hits)
			if (h.distance < distance) {
				node = h.node;
				distance = h.distance;
				normal = h.normal;
			}
		var next = Math.POSITIVE_INFINITY, edge = false;
		for (h in hits) {
			if (h.node != node && h.distance < next)
				next = h.distance;
			if (h.distance - distance < 1e-6 && h.normal.x * normal.x + h.normal.y * normal.y + h.normal.z * normal.z < 1 - 1e-6)
				edge = true;
		}
		return {
			node: node,
			distance: distance,
			normal: normal,
			next: next,
			edge: edge
		};
	}

	// The area of a triangle's corners, twice.
	static function areaOf(p:Array<Float>):Float {
		var a = new Vector3(p[3] - p[0], p[4] - p[1], p[5] - p[2]),
			b = new Vector3(p[6] - p[0], p[7] - p[1], p[8] - p[2]);
		return a.cross(b).length;
	}

	// The scenes compared, the rays in each pose and the poses: fewer in the interpreter.
	static inline final SCENES = #if eval 2 #else 12 #end;
	static inline final POSES = #if eval 2 #else 4 #end;
	static inline final RAYS = #if eval 12 #else 100 #end;

	static function agreement():Void {
		var random = new Random(2026);
		var hitCount = 0, kinds = [0, 0, 0, 0], compared = 0;
		for (s in 0...SCENES) {
			var all:Array<Node3d> = [], robots:Array<Model3d> = [];
			var scene = started(scene -> {
				var meshes = [
					for (mesh in [
						MeshData.fromBox(2, 1, 3),
						MeshData.fromSphere(1.2, 8, 6),
						MeshData.fromPlane(4, 3, 2, 2),
						MeshData.fromCylinder(1, .3, 3, 7, 1, false)
					])
						app.resources.createMeshData(mesh)
				];
				var parents = [scene.world.root, scene.world.root.add(new Node3d())];
				parents.push(parents[1].add(new Node3d()));
				for (parent in parents.slice(1))
					all.push(parent);
				for (i in 0...10)
					all.push(random.pick(parents).add(Model3d.fromMesh(meshes[i % 4])));
				for (i in 0...5) {
					var robot = random.pick(parents).add(new Model3d(app.resources.loadModelData(i < 3 ? "robot.glb" : "warden.gltf")));
					all.push(robot);
					// The first is left in its bind pose.
					if (i > 0)
						robots.push(robot);
				}
				for (i in 0...3)
					all.push(random.pick(parents).add(new Sprite3d(null, random.nextRange(1, 4), random.nextRange(1, 4))));
				var posing = scene.world.root.add(new Model3d(app.resources.loadModelData("warden.gltf")));
				posing.visible = false;
				posing.animator.base;
			});
			for (robot in robots)
				robot.animations.animationNames;
			for (_ in 0...4)
				frame();
			var world = scene.world, camera = world.camera;
			for (pose in 0...POSES) {
				for (node in all) {
					var t = node.transform;
					t.position.set(random.nextRange(-8, 8), random.nextRange(-6, 6), random.nextRange(-8, 8));
					if (node.children.length > 0 && !(node is Model3d))
						t.position.scale(.3, t.position);
					random.nextRotation(t.rotation);
					var sign = () -> random.nextBool(.3) ? -1 : 1;
					if (random.nextBool(.6))
						t.scale.set(random.nextRange(.3, 1.8) * sign(), random.nextRange(.3, 1.8) * sign(), random.nextRange(.3, 1.8) * sign());
					else
						t.scale.set(1, 1, 1);
					// The larger robots are as large as the others.
					if (node is Model3d && (cast node : Model3d).modelHandle == app.resources.loadModelData("robot.glb"))
						t.scale.scale(.5, t.scale);
					node.visible = !random.nextBool(.08);
					node.pickable = !random.nextBool(.08);
				}
				for (robot in robots) {
					var names = robot.animations.animationNames;
					robot.animator.base.play(names[random.nextInt(names.length)], 0);
					robot.animator.base.time = random.nextRange(0, .6);
				}
				camera.transform.position.set(random.nextRange(-14, 14), random.nextRange(-10, 10), random.nextRange(8, 18));
				camera.transform.lookAt(random.nextRange(-4, 4), random.nextRange(-4, 4), 0);
				camera.near = random.nextBool() ? .1 : 9;
				camera.far = random.nextBool() ? 1000 : 20;
				frame();
				triangles.resize(0);
				placeTriangles(world.root, camera);
				var forward = camera.transform.computeForward();
				var target = new Vector3();
				for (i in 0...RAYS) {
					var t = triangles[random.nextInt(triangles.length)].p;
					// A triangle without an area is another's edge, where either face is hit.
					while (areaOf(t) < 1e-6)
						t = triangles[random.nextInt(triangles.length)].p;
					// A place within a triangle, off its middle: a ray at a symmetrical part's middle is along its faces' diagonals, where
					// the reference's triangles are tested without a tolerance.
					var b = random.nextRange(.1, .4), c = random.nextRange(.1, .4), a = 1 - b - c;
					target.set(a * t[0] + b * t[3] + c * t[6], a * t[1] + b * t[4] + c * t[7], a * t[2] + b * t[5] + c * t[8]);
					var line:Ray3d;
					var least = 0., most = Math.POSITIVE_INFINITY;
					var node:Node3d;
					if (i % 2 == 0) {
						var place = camera.project(target.x, target.y, target.z);
						if (!(place.x >= 0 && place.x < 100 && place.y >= 0 && place.y < 75 && place.z > 0 && place.z < 1))
							place.set(random.nextRange(0, 100), random.nextRange(0, 75), 0);
						line = camera.computeRay(place.x, place.y);
						var along = line.direction.x * forward.x + line.direction.y * forward.y + line.direction.z * forward.z;
						least = camera.near / along;
						most = camera.far / along;
						node = world.pick(place.x, place.y, hit);
					} else {
						var origin = random.nextInSphere(20);
						var stretch = random.nextRange(.2, 2);
						line = ray(origin.x, origin.y, origin.z, (target.x - origin.x) * stretch, (target.y - origin.y) * stretch,
							(target.z - origin.z) * stretch);
						node = world.pickRay(line, hit);
					}
					var expected = nearest(line, least, most);
					if (expected.node != null && Math.abs(expected.next - expected.distance) < 1e-6)
						continue;
					compared++;
					var where = 'scene $s, pose $pose, ray $i';
					var of = (n:Null<Node3d>) -> n == null ? "nothing" : '${Type.getClassName(Type.getClass(n))} ${all.indexOf(n)}';
					check(node == expected.node,
						'$where: ${of(node)} at ${hit.distance}, not ${of(expected.node)} at ${expected.distance} (from $least to $most)');
					if (node == null)
						continue;
					hitCount++;
					var index = all.indexOf(node);
					kinds[node is Sprite3d ? 3 : robots.indexOf(cast node) >= 0 ? 2 : index >= 12 ? 1 : 0]++;
					check(near(hit.distance, expected.distance, 1e-6 * (1 + expected.distance)), '$where: ${hit.distance} away, not ${expected.distance}');
					var at = line.computePoint(hit.distance);
					check(isAt(hit.point, at.x, at.y, at.z, 1e-9), '$where: the point is on the ray');
					var n = hit.normal, e = expected.normal;
					check((expected.edge || n.x * e.x + n.y * e.y + n.z * e.z > 1 - 1e-6)
						&& near(n.length, 1, 1e-9),
						'$where: the normal is the triangle\'s, toward the ray\'s origin');
				}
			}
		}
		check(hitCount > compared * .5 && kinds[0] > 0 && kinds[1] > 0 && kinds[2] > 0 && kinds[3] > 0,
			'the rays hit static models, robots in their bind pose, posed ones and sprites ($hitCount of $compared, $kinds)');
		summary = '$hitCount of $compared, $kinds';
	}

	static var summary = "";

	static function main():Void {
		// The poses first, before a light or a blended surface has the boxes of every posed part computed.
		poses();
		places();
		faces();
		planes();
		hiding();
		rays();
		ties();
		resources();
		sprites();
		steps();
		undisturbed();
		agreement();
		var report = haxe.Json.stringify({passed: true, checks: checks, hits: summary});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
