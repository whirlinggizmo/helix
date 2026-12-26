import helix.gyre.Material3d;

/** An application compiling a surface shader with a cubemap declared, which doesn't build on any target: `helix.py test` builds it for JS and natively and
	checks that the build is refused at the call, naming the file. */
class CubeTextures {
	static function main():Void {
		Material3d.compileSurface("shaders/sky.glsl");
	}
}
