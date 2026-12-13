import helix.gyre.Material3d;

/** An application compiling a surface shader whose instance uniforms contain five floats, which doesn't build on any target: `helix.py
	test` builds it for JS and natively and checks that the build is refused at the call, naming the file and the line of the
	declaration past four floats. */
class InstanceUniforms {
	static function main():Void {
		Material3d.compileSurface("shaders/crowded.glsl");
	}
}
