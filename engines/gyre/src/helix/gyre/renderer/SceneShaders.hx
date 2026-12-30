package helix.gyre.renderer;

import helix.platform.IGraphics;

/** The shaders of a scene compiled before they are drawn with (`Scene.compileShaders`).

	Each kind of node creates the programs it is drawn through (`Node3d.needShaders`). Every node of the scene's layers is
	visited, visible or not, and each program it requires is created, which a browser builds beside the page, several at once. The
	programs are then polled each frame until all of them are ready. The scene's 3D layers aren't drawn meanwhile, as a draw waits for its
	program.

	Linked by `Scene.compileShaders` alone. */
@:noCompletion
@:allow(helix.gyre)
@:access(helix.gyre.Application)
class SceneShaders {
	// The seconds of a frame spent on programs that are ready, or that a browser doesn't report and waits for.
	static inline final BUDGET = .008;

	// The scene's shaders being compiled, one scene's at a time, as the played scene is the only one drawn.
	static var current:Null<SceneShaders> = null;
	#if debug
	// The scene whose shaders were compiled last.
	static var compiledScene:Null<Scene> = null;
	#end
	// The applications whose frames compile.
	static final polled:Array<Application> = [];

	final scene:Scene;
	final application:Application;
	final completed:Array<Void->Void> = [];
	final programs:Array<Program> = [];
	var readyCount = 0;
	// Whether the scene has been the one played since the call.
	var begun = false;
	// Whether what the scene's nodes need is known, as all of it has loaded.
	var gathered = false;
	// The 3D layers hidden for the frame being drawn.
	final held:Array<SceneLayer> = [];

	static function compile(scene:Scene, completed:Null<Void->Void>):Void {
		var application = scene.owner;
		if (application == null)
			throw 'gyre: compileShaders requires a scene that is played: call it in enter or later';
		#if debug
		Program.compiled = false;
		#end
		if (current == null || current.scene != scene) {
			current = new SceneShaders(scene, application);
			Program.ahead = current.programs;
			Renderer.holdLayers = hold;
		} else
			current.gathered = false;
		scene.shaderProgress = 0;
		if (completed != null)
			current.completed.push(completed);
		if (!polled.contains(application)) {
			polled.push(application);
			application.polls.push(() -> poll(application));
			application.disposals.push(() -> {
				polled.remove(application);
				if (current != null && current.application == application)
					end();
			});
		}
	}

	static function poll(application:Application):Void {
		#if debug
		// Another scene is played, which may not compile its own.
		if (Program.compiled && application.scene != compiledScene)
			Program.compiled = false;
		#end
		if (current == null || current.application != application)
			return;
		if (application.scene == current.scene) {
			current.begun = true;
			current.advance();
		} else if (current.begun)
			// The scene was left. One whose enter called it is played from the next frame on.
			end();
	}

	static function end():Void {
		current = null;
		Program.ahead = null;
		Renderer.holdLayers = null;
	}

	function new(scene:Scene, application:Application) {
		this.scene = scene;
		this.application = application;
	}

	// A frame's part of the work: what loaded since is gathered, and the programs that are ready are counted.
	function advance():Void {
		if (!gathered) {
			gathered = application.resources.pendingCount == 0;
			gather();
		}
		var graphics = application.renderer.graphics,
			until = haxe.Timer.stamp() + BUDGET;
		while (readyCount < programs.length && graphics.isShaderReady(programs[readyCount].handle)) {
			readyCount++;
			if (haxe.Timer.stamp() >= until)
				break;
		}
		if (!gathered || readyCount < programs.length) {
			var share = programs.length == 0 ? 0. : readyCount / programs.length;
			// A shader added later decreases the share, and a loading bar doesn't go back.
			if (share > scene.shaderProgress && gathered)
				scene.shaderProgress = share;
			return;
		}
		end();
		#if debug
		Program.compiled = true;
		compiledScene = scene;
		#end
		scene.shaderProgress = 1;
		application.running(scene);
		for (call in completed)
			call();
		application.running(null);
	}

	// What every node of the scene is drawn with created: the layers', then the UI's and its models'.
	function gather():Void {
		var renderer = application.renderer;
		for (layer in scene.sceneLayers)
			if (layer.drawnScaled())
				gatherLayer(renderer, cast layer);
		if (scene.ui.children.length > 0) {
			renderer.useQuads().useProgram();
			gatherUi(renderer, scene.ui);
		}
	}

	function gatherUi(renderer:Renderer, node:UiNode):Void
		for (child in node.children) {
			if (child.shownModel != null)
				gatherLayer(renderer, child.shownModel.layer);
			gatherUi(renderer, child);
		}

	function gatherLayer(renderer:Renderer, layer:SceneLayer3d):Void {
		var need = new LayerNeeds(application);
		count(layer.root, true, need);
		need.settle();
		if (need.addDecals != null)
			need.laysDecals = need.addDecals(renderer, need);
		visit(renderer, layer.root, need);
	}

	// The casting lights, the decals and the light volumes under a node.
	static function count(node:Node3d, shown:Bool, need:LayerNeeds):Void {
		shown = shown && node.visible;
		node.countNeeds(need, shown);
		for (child in node.children)
			count(child, shown, need);
	}

	static function visit(renderer:Renderer, node:Node3d, need:LayerNeeds):Void {
		node.needShaders(renderer, need);
		for (child in node.children)
			visit(renderer, child, need);
	}

	// The scene's 3D layers hidden as a frame begins, and shown again as it ends.
	static function hold(scene:Scene, drawing:Bool):Void {
		if (current == null || current.scene != scene)
			return;
		var held = current.held;
		if (!drawing) {
			for (layer in held)
				layer.visible = true;
			held.resize(0);
			return;
		}
		for (layer in scene.sceneLayers)
			if (layer.visible && layer.drawnScaled()) {
				layer.visible = false;
				held.push(layer);
			}
	}
}
