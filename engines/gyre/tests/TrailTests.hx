import haxe.io.Bytes;
import helix.gyre.Application;
import helix.gyre.ApplicationPlatform;
import helix.platform.Blend;
import helix.services.assets.FileSystemSource;
import helix.gyre.Trail3d;
import helix.gyre.renderer.BlendedPass;
import helix.gyre.renderer.SceneWalk;
import helix.gyre.renderer.Trails;
import helix.math.Vector3;

/** Checks Gyre's trails over the platform's fakes and a stand-in GPU that records its draws: installed by the first `Trail3d`; an edge
	recorded once a frame, joined into a ribbon that curves between the records, its color by age; its oldest part ending at its lifetime;
	emitting stopped and started again, `clear`, and the scene's pause; and one draw a trail in its blend, culled by its box. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
class TrailTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function near(a:Float, b:Float, tolerance = 1e-4):Bool
		return Math.abs(a - b) <= tolerance;

	static var system:FakeSystem;
	static var graphics:RecordingGraphics;
	static var app:Application;

	// The fakes an application is constructed over: a window 100 by 75.
	static function fakes(?options:helix.gyre.ApplicationOptions):ApplicationPlatform {
		system = new FakeSystem();
		graphics = new RecordingGraphics();
		var files = new FakeFileSystem();
		var window = new FakeWindow();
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
			imageDecoder: new PaintedDecoder(),
			saveFiles: saves,
			sources: [new FileSystemSource(files)],
			polled: [files, saves]
		};
	}

	// One frame of a sixtieth of a second.
	static function frame():Void {
		system.now += 1 / 60;
		app.frame();
	}

	// An application at a design of 100 by 75, its scene entered, its camera at the origin facing -z.
	static function started():LayeredScene {
		var scene = new LayeredScene();
		Application.createPlatform = fakes;
		app = new Application({title: "Trails", designWidth: 100, designHeight: 75});
		app.start(scene);
		for (_ in 0...4)
			frame();
		check(app.scene == scene, "the scene is entered");
		scene.world.camera.transform.position.set(0, 0, 0);
		return scene;
	}

	// A trail in the scene's layer's root at the middle of a circle, its edge along x from 1 to 2.
	static function trail(scene:LayeredScene):Trail3d {
		var t = scene.world.root.add(new Trail3d(new Vector3(1, 0, 0), new Vector3(2, 0, 0)));
		t.transform.position.set(0, 0, -8);
		return t;
	}

	// The trail turned about z by an angle.
	static function turn(t:Trail3d, angle:Float):Void
		t.transform.rotation.set(0, 0, Math.sin(angle / 2), Math.cos(angle / 2));

	// The next frame's draws of trails: one buffer of 16 bytes a vertex.
	static function drawn():Array<Dynamic> {
		graphics.forget();
		frame();
		return [
			for (d in graphics.draws)
				if (d.pipeline.buffers.length == 1 && d.pipeline.buffers[0].stride == Trails.VERTEX_BYTES) d
		];
	}

	static function component(t:Trail3d, vertex:Int, index:Int):Float
		return t.vertices.getFloat(vertex * Trails.VERTEX_BYTES + index * 4);

	static function alpha(t:Trail3d, vertex:Int):Int
		return t.vertices.getInt32(vertex * Trails.VERTEX_BYTES + 12) >>> 24;

	static function ribbon():Void {
		var scene = started();
		frame();
		check(SceneWalk.collectTrail == null && BlendedPass.addTrails == null, "the trails aren't installed before one is created");
		var base = new Vector3(1, 0, 0);
		var t = scene.world.root.add(new Trail3d(base, new Vector3(2, 0, 0)));
		base.x = 5;
		check(SceneWalk.collectTrail != null && t.base.x == 1, "the first trail installs them, its ends copied");
		check(t.emitting && t.lifetime == .2 && t.color == 0xffffffff && t.endColor == 0x00ffffff && t.blend == Add,
			"its defaults: emitting, 0.2 seconds, white to clear, added");
		t.lifetime = -1;
		check(t.lifetime == 0, "the lifetime is clamped");
		t.dispose();

		t = trail(scene);
		t.lifetime = .1;
		check(drawn().length == 0 && t.vertexCount == 0, "an edge that hasn't moved doesn't leave a ribbon");
		for (_ in 0...3)
			frame();
		check(t.sampleCount == 1, "an edge at rest is one record");
		// A quarter of a turn a second is a few degrees a frame, and this is 20.
		var angle = 0.;
		for (_ in 0...3) {
			angle += Math.PI / 9;
			turn(t, angle);
			frame();
		}
		check(t.sampleCount == 4 && t.vertexCount > 3 * 6 * 3, 'three moves are a ribbon of many steps (${t.vertexCount} vertices)');
		var least = 3., most = 0.;
		for (v in 0...t.vertexCount) {
			var x = component(t, v, 0), y = component(t, v, 1);
			var radius = Math.sqrt(x * x + y * y);
			var end = radius < 1.5 ? 1 : 2;
			least = Math.min(least, radius / end);
			most = Math.max(most, radius / end);
		}
		check(least > .99 && most < 1.01, 'it stays on the circle the edge follows, between the records too ($least to $most)');
		var last = t.vertexCount - 1;
		check(near(component(t, last, 0), Math.cos(angle)) && near(component(t, last, 1), Math.sin(angle)), "it reaches the edge");
		check(alpha(t, last) == 255 && alpha(t, 0) < 140 && alpha(t, 0) > 100, 'its color is blended by age (${alpha(t, 0)} at half its lifetime)');
		var draws = drawn();
		check(draws.length == 1
			&& draws[0].count == t.vertexCount
			&& draws[0].pipeline.blend == (helix.gyre.renderer.SurfaceBlend.ADDED : Int)
			&& !draws[0].pipeline.depthWrite
			&& draws[0].pipeline.cull == helix.platform.CullFace.None,
			"one draw, added, its depth not written, both sides");
		t.blend = Alpha;
		check(drawn()[0].pipeline.blend == (Blend.ALPHA : Int), "blended by alpha");
	}

	static function ending():Void {
		var scene = started();
		var t = trail(scene);
		t.lifetime = .1;
		var angle = 0.;
		for (_ in 0...30) {
			angle += .1;
			turn(t, angle);
			frame();
		}
		check(t.sampleCount <= 8, 'records past the lifetime are forgotten (${t.sampleCount})');
		check(alpha(t, 0) == 0, "the oldest part ends at the lifetime, at the end color");
		var x = component(t, 0, 0), y = component(t, 0, 1);
		check(near(Math.atan2(y, x), Math.atan2(Math.sin(angle - .6), Math.cos(angle - .6)), .01), "where the edge was then");
		scene.paused = true;
		var count = t.vertexCount;
		turn(t, angle + 1);
		frame();
		check(t.vertexCount == count && near(component(t, 0, 0), x), "paused, it stops as it is");
		scene.paused = false;
		turn(t, angle);
		frame();
		t.emitting = false;
		frame();
		check(t.vertexCount > 0, "what it left still fades out");
		t.emitting = true;
		turn(t, angle + 2);
		frame();
		check(t.samples[(t.sampleCount - 1) * Trails.SAMPLE + Trails.JOINED] == 0, "a new ribbon isn't joined to the last");
		t.emitting = false;
		for (_ in 0...8)
			frame();
		check(t.vertexCount == 0 && t.sampleCount == 0, "and it ends after the lifetime");
		check(t.computeBounds() == null, "without a ribbon it doesn't have bounds");

		t.emitting = true;
		for (_ in 0...3) {
			angle += .2;
			turn(t, angle);
			frame();
		}
		check(t.computeBounds() != null && drawn().length == 1, "it is drawn");
		t.visible = false;
		check(drawn().length == 0, "one that isn't visible isn't drawn");
		t.visible = true;
		t.clear();
		check(t.vertexCount == 0 && t.sampleCount == 0, "clear removes the ribbon at once");
		t.transform.position.set(0, 0, 8);
		frame();
		turn(t, angle + .2);
		check(drawn().length == 0 && t.vertexCount > 0, "a ribbon behind the camera isn't drawn");
		var live = Trails.trails.length;
		t.dispose();
		frame();
		check(Trails.trails.length == live - 1, "a disposed trail is forgotten");
	}

	static function main():Void {
		ribbon();
		ending();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
