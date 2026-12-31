package helix.gyre.renderer;

import helix.services.shaders.Shader;

/** The lit particles' program, each particle lit at its middle in the vertex stage from the layer's light table (`SceneLights`), or by the
	default sun in a layer without a light. Installed by the first emitter whose `lit` is set, so an application without lit particles
	doesn't link it. */
@:noCompletion
@:allow(helix.gyre)
class EmitterLight {
	static function install():Void {
		EmitterDraws.createLit = create;
		EmitterDraws.lightProgram = light;
		SceneLights.reachEmitters = reach;
	}

	// The heights the lit particles reach, added to those the layer's lights light.
	static function reach():Void
		for (i in 0...EmitterDraws.placedCount) {
			var e = EmitterDraws.placed[i];
			if (e.lit && e.particleCount > 0)
				SceneLights.reach(e.reach.minY, e.reach.maxY);
		}

	static function create():Shader
		return Shader.compile("shaders/lit_particle.vert", "shaders/particle.frag");

	// The layer's lights written into the program. The models' pass has the table's texture and reads the camera, which it doesn't have yet in
	// a layer without a model.
	static function light(draws:EmitterDraws, p:Program):Void {
		var pass = draws.renderer.useModelPass(),
			camera = EmitterDraws.layer.camera;
		pass.application = EmitterDraws.layer.scene.owner;
		pass.camera = camera;
		pass.viewProjection = camera.drawnViewProjection;
		pass.cameraWorld = CameraView.world;
		if (ModelPass.writeLights == null || !ModelPass.writeLights(pass, p))
			pass.writeSun(p, CameraView.world);
		var block = p.blockOf("lightLayers"), at = p.offsetOf("lightLayers");
		block.setFloat(at + 8, 1);
		block.setFloat(at + 12, 0);
	}
}
