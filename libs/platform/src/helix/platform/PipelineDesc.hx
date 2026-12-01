package helix.platform;

import helix.platform.DepthTest;
import helix.platform.ClipFlip;
import helix.platform.Blend;
import helix.platform.ColorChannels;

/** Represents everything a pipeline fixes for the draws through it.

	`IGraphics.createPipeline` creates a pipeline from it. An adapter creates what the description specifies and doesn't have any other
	information about the program. */
typedef PipelineDesc = {
	/** The program, as an `IGraphics.createShader` handle. */
	final shader:Int;

	/** The vertex buffers' layouts, by their index in a draw's buffers: at most 8, with at most 16 attributes across them, each at a slot
		from 0 to 15, as every adapter accepts them. */
	final buffers:Array<VertexBuffer>;

	/** The primitive the draws produce. */
	final primitive:Primitive;

	/** Whether the draws are indexed, by uint32 indices. */
	final indexed:Bool;

	/** How the colors are combined with the target's. */
	final blend:Blend;

	/** The color channels the draws write; omitted, all of them. A channel omitted retains the target's value, blended or not. Depth is
		written as `depthWrite` specifies, and a depth-only pipeline doesn't write any color whatever this contains. */
	final ?colorWrite:ColorChannels;

	/** The depth test. `Off` disables the depth buffer for the draws: fragments aren't tested and depth isn't written. */
	final depthTest:DepthTest;

	/** Whether the draws write depth, where the test is on. */
	final depthWrite:Bool;

	/** The constant depth bias, in units of the smallest difference the target's depth resolves, added to each fragment's depth before
		the test and the write: positive pushes the draws away from the eye, negative pulls them nearer, so a decal wins over the surface
		under it and a shadow caster is lifted off itself. Omitted, 0. */
	final ?depthBias:Float;

	/** The slope depth bias, scaled by how steeply the triangle's depth changes across a pixel and added with `depthBias`, so a surface
		seen edge-on receives more. Omitted, 0. */
	final ?depthSlopeBias:Float;

	/** Which faces are culled. */
	final cull:CullFace;

	/** Whether clockwise winding is the front face. */
	final clockwise:Bool;

	/** Whether the draws write depth alone, for a shadow pass. */
	final depthOnly:Bool;

	/** How a draw into a render target is oriented the right way up, and through which uniform: the one at `flipBlockSlot` and
		`flipOffset`. */
	final flip:ClipFlip;

	/** The slot of the vertex stage's block containing the uniform `flip` reads. Optional; 0 when omitted. */
	final ?flipBlockSlot:Int;

	/** The byte offset in its block of the uniform `flip` reads. Optional; 0 when omitted. The adapter flips its own copy of the bytes
		as it uploads them, never the caller's, and reverses the winding with it, so `clockwise` and `cull` apply in a target and on the
		screen alike. */
	final ?flipOffset:Int;

	/** What attributes not fed by any buffer read, by slot: up to four floats each, the rest 0, 0, 1 as (0, 0, 0, 1) has them, the
		same for every vertex and instance. Optional; a slot without a constant reads (0, 0, 0, 1). A constant for a slot a buffer feeds
		is refused. */
	final ?attributeConstants:Array<{slot:Int, values:Array<Float>}>;
}
