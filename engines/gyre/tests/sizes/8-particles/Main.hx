// Gyre's size ladder (tools/gen_sizes.py): each rung adds one thing to the one before; this one particles: an emitter of sparks over the model, its births on the CPU and its particles drawn from their records by one instanced draw with the blended surfaces.
import helix.gyre.Application;
import helix.gyre.DirectionalLight3d;
import helix.gyre.HemisphereLight;
import helix.gyre.SceneLayer3d;
import helix.gyre.Model3d;
import helix.gyre.ParticleEmitter3d;
import helix.gyre.PointLight3d;
import helix.gyre.Scene;
import helix.gyre.SpotLight3d;
import helix.gyre.UiImage;
import helix.gyre.UiLabel;
import helix.gyre.UiPanel;

/** An application on Gyre: one scene with a panel, an image and a label in its UI, and a model in front of its camera lit by four
	lights casting shadows, playing one of its animations, under an emitter of sparks. Its image is docs/trials/templates/assets/player.png, its model
	engines/raylib/parity/assets/robot.glb. */
@:adds("helix.gyre.BlendMode", "helix.gyre.ParticleEmitter3d", "helix.gyre.ParticleFrameOrder", "helix.gyre.renderer.BlendedPass",
	"helix.gyre.renderer.EmitterDraws", "helix.gyre.renderer.Emitters", "helix.gyre.renderer.StateOrder", "helix.math.Random")
class Main {
	static function main():Void {
		new Application({title: "sizes", designWidth: 800, designHeight: 450}).run(new ParticlesScene());
	}
}

/** The scene: its image and its model requested in its preload, then a panel, the image and a label placed in its UI, the model in
	front of the camera playing its dance, and the lights casting its shadows. */
class ParticlesScene extends Scene {
	// The scene's 3D layer: its nodes and its camera.
	final world = new SceneLayer3d();

	public function new() {
		super();
	}

	override public function preload(resources:helix.gyre.Resources):Void {
		resources.loadImageData("player.png");
		resources.loadModelData("robot.glb");
	}

	override public function enter():Void {
		addSceneLayer(world);
		var panel = ui.add(new UiPanel());
		panel.setRectangle(20, 20, 120, 60);
		panel.color = 0xff800000;
		var image = ui.add(new UiImage(application.resources.loadImageData("player.png")));
		image.setRectangle(20, 160, 64, 64);
		var label = ui.add(new UiLabel("Wardens"));
		label.setRectangle(20, 260, 0, 0);
		var robot = world.root.add(new Model3d(application.resources.loadModelData("robot.glb")));
		robot.transform.position.set(0, 0, -5);
		robot.animator.base.play("Robot_Dance");
		var sun = world.root.add(new DirectionalLight3d());
		sun.transform.lookAt(1, -2, -1);
		sun.castsShadows = true;
		var lamp = world.root.add(new PointLight3d());
		lamp.transform.position.set(2, 3, -3);
		lamp.castsShadows = true;
		var spot = world.root.add(new SpotLight3d());
		spot.transform.position.set(0, 4, -5);
		spot.transform.lookAt(0, 0, -5);
		spot.castsShadows = true;
		world.root.add(new HemisphereLight());
		var sparks = world.root.add(new ParticleEmitter3d(200));
		sparks.transform.position.set(0, 3, -5);
		sparks.color = 0xffffc040;
	}
}
