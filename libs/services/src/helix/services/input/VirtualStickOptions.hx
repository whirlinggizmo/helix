package helix.services.input;

import helix.geometry.Aabb2d;
import helix.math.Vector2;

/** Represents how one stick of a `VirtualGamepad` starts. An omitted field uses the gamepad's options, or their default. */
@:structInit
class VirtualStickOptions {
	/** Gets a value indicating whether the stick is enabled. Defaults to true. */
	@:optional public final enabled:Null<Bool>;

	/** Gets where the stick captures a landing finger. */
	@:optional public final touchZone:Null<Aabb2d>;

	/** Gets a value indicating whether the stick reads the tilt in place of a finger (`VirtualStick.tilt`). Defaults to false. */
	@:optional public final tilt:Null<Bool>;

	/** Gets where the base is placed. */
	@:optional public final basePlacement:Null<VirtualStickBase>;

	/** Gets where the base stays with `Fixed` placement. */
	@:optional public final fixedBasePosition:Null<Vector2>;

	/** Gets how far the knob travels for a full push. Defaults to 60 times the window's pixel ratio. */
	@:optional public final radius:Null<Float>;

	/** Gets how far the knob moves before the stick reads, as a share of the radius. */
	@:optional public final deadZone:Null<Float>;
}
