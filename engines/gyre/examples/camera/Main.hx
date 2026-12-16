import helix.gyre.Application;
import helix.gyre.SceneLayer3d;
import helix.gyre.Node3d;
import helix.gyre.Scene;
import helix.gyre.UiPanel;
import helix.math.Vector3;

/** Demonstrates Gyre's camera without the GPU: a node moved in fixed steps, followed by the camera, and UI markers placed over 3D points
	with `project`, in a design of 400 by 300 fitted to the window.

	A runner circles the origin in fixed steps, and the camera follows it from above and behind, facing it, so its orange marker stays
	at the centre of the view. Eight posts stand in a ring around the origin, each marked by a white square while it is in view
	(`isInView`), drawn at the place `project` computes. The runner's marker is placed at the runner's drawn position
	(`computeDrawnPosition`), between its last two steps. Gyre doesn't draw 3D nodes yet, so the markers are all the scene displays. The
	`quit_after_frame` option (`--quit_after_frame=60` natively, `?quit_after_frame=60` in a page) quits after that frame, for a check
	that executes it unattended. */
class Main {
	static function main():Void {
		new Application({title: "Gyre: camera", designWidth: 400, designHeight: 300}).run(new CameraScene());
	}
}

/** The scene: a runner circling the origin, followed by the camera, and the posts around it, each marked where it is drawn. */
class CameraScene extends Scene {
	// The scene's 3D layer: its nodes and its camera.
	final world = new SceneLayer3d();

	static inline final POSTS = 8;
	static inline final RING = 6.;
	static inline final RUN = 3.;
	static inline final MARKER = 12;

	var runner:Node3d;
	var runnerMarker:UiPanel;
	final posts:Array<Node3d> = [];
	final postMarkers:Array<UiPanel> = [];
	var angle = 0.;
	var frames = 0;
	// The vectors the places are computed into, each frame.
	final at = new Vector3();
	final seen = new Vector3();

	/** Creates the scene, its background blue. */
	public function new() {
		super();
		background = 0xff1d3557;
	}

	override public function enter():Void {
		addSceneLayer(world);
		runner = world.root.add(new Node3d());
		runner.transform.position.set(RUN, 0, 0);
		for (i in 0...POSTS) {
			var post = world.root.add(new Node3d());
			var turn = i * 2 * Math.PI / POSTS;
			post.transform.position.set(RING * Math.cos(turn), 0, RING * Math.sin(turn));
			posts.push(post);
			postMarkers.push(marker(0xfff1faee));
		}
		runnerMarker = marker(0xfff4a261);
		world.camera.follow(runner, 0, 6, 8);
		trace("the camera: a runner circles the origin in fixed steps, followed by the camera, and the posts are marked where they are drawn");
	}

	override public function fixedUpdate(step:Float):Void {
		angle += step;
		runner.transform.position.set(RUN * Math.cos(angle), 0, RUN * Math.sin(angle));
	}

	override public function update(delta:Float):Void {
		var last = application.config.getInt("quit_after_frame", -1);
		if (last > 0 && ++frames >= last)
			application.quit();
		runner.computeDrawnPosition(at);
		place(runnerMarker, at.x, at.y, at.z);
		for (i in 0...POSTS) {
			var post = posts[i].transform.position;
			var marker = postMarkers[i];
			marker.visible = world.camera.isInView(post.x, post.y, post.z);
			if (marker.visible)
				place(marker, post.x, post.y, post.z);
		}
	}

	// A square of a color in the UI, MARKER design pixels wide.
	function marker(color:Int):UiPanel {
		var panel = ui.add(new UiPanel());
		panel.setRectangle(0, 0, MARKER, MARKER);
		panel.color = color;
		return panel;
	}

	// A marker centred on where a point in the world is drawn.
	function place(marker:UiPanel, x:Float, y:Float, z:Float):Void {
		world.camera.project(x, y, z, seen);
		marker.x = seen.x - MARKER / 2;
		marker.y = seen.y - MARKER / 2;
	}
}
