package helix.gyre.renderer;

import helix.gyre.ParticleEmitter3d;

/** The particles' pictures: the texture of an emitter with an `imageHandle`, with its mipmaps, as the surfaces' are. Installed by the
	first `imageHandle` set, so an application whose particles are dots doesn't link the surfaces' textures. */
@:noCompletion
@:allow(helix.gyre)
class EmitterPictures {
	static function install():Void
		EmitterDraws.findPicture = find;

	// The GPU texture of an emitter's image, which is ready, set as the draws' picture.
	static function find(draws:EmitterDraws, e:ParticleEmitter3d):Void {
		var pass = draws.renderer.useModelPass();
		pass.useSurfaceTextures(EmitterDraws.layer.scene.owner);
		draws.picture = pass.surfaceTextures.texture(e.imageHandle);
	}
}
