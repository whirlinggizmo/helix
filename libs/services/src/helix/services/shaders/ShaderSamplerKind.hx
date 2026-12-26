package helix.services.shaders;

/** Specifies what kind of texture a sampler reads, from its GLSL type, as `IGraphics` creates them. */
#if !macro
@:build(helix.platform.macros.EnumNames.build())
#end
enum abstract ShaderSamplerKind(Int) to Int {
	/** A `sampler2D`: an image or a render target (`IGraphics.createTexture`, `createRenderTarget`). */
	var Texture2d = 0;

	/** A `samplerCube`: a cubemap (`IGraphics.createCubeTexture`). */
	var Cube = 1;

	/** A `sampler2DArray`: a texture array (`IGraphics.createTexture2dArray`). */
	var Texture2dArray = 2;

	/** A `sampler2DArrayShadow`: a shadow map read through a comparison sampler (`IGraphics.createShadowMap`). */
	var Shadow = 3;

	/** A `sampler2D` the code reads only with `texelFetch`: a data texture, never filtered (`IGraphics.createDataTexture`).
		`textureSize` is a query, not a read, so a sampler using it remains `Data`; any `texture` call classifies it as `Texture2d`. */
	var Data = 4;
}
