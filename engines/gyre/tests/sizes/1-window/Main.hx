// Gyre's size ladder (tools/gen_sizes.py): each rung adds one thing to the one before; this one a scene cleared: the application, its loop and the renderer's frame.
import helix.gyre.Application;
import helix.gyre.Scene;

/** An application on Gyre: one scene, drawn as its background. */
@:adds("helix.gyre.Application", "helix.gyre.ApplicationOptions", "helix.gyre.ApplicationPlatform", "helix.gyre.Camera3d", "helix.gyre.FixedSteps",
	"helix.gyre.Node", "helix.gyre.Node3d", "helix.gyre.PlayClock", "helix.gyre.ResourceEntry", "helix.gyre.ResourceTable", "helix.gyre.Resources",
	"helix.gyre.Scene", "helix.gyre.UiNode", "helix.gyre.renderer.Renderer", "helix.log", "helix.math.Transform3d", "helix.math.Vector3", "helix.platform",
	"helix.platform.adapters.events.dom", "helix.platform.adapters.graphics.webgl2", "helix.platform.adapters.shared", "helix.platform.adapters.shared.dom",
	"helix.platform.adapters.system.dom", "helix.platform.adapters.window.dom", "helix.services.assets.AssetSource", "helix.services.time", "helix.tweens")
class Main {
	static function main():Void {
		new Application({title: "sizes", designWidth: 800, designHeight: 450}).run(new Scene());
	}
}
