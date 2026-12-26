package helix.gyre.renderer;

import helix.gyre.ParticleEmitter3d;

/** The particles' pictures: the texture of an emitter with a `textureHandle`, with its mipmaps, as the surfaces' are. Installed by the
	first `textureHandle` set, so an application whose particles are dots doesn't link the surfaces' textures. */
@:noCompletion
@:allow(helix.gyre)
class EmitterPictures {
	static function install():Void
		EmitterDraws.pictureOf = texture;

	// The GPU texture of an emitter's image, which is ready.
	static function texture(draws:EmitterDraws, e:ParticleEmitter3d):Int {
		var pass = draws.renderer.useModelPass();
		pass.useSurfaceTextures(EmitterDraws.layer.scene.owner);
		return pass.surfaceTextures.texture(e.textureHandle);
	}
}
