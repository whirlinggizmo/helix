package helix.gyre.renderer;

/** What of a 3D layer decides which programs its surfaces are drawn through, for the nodes that add theirs (`Node3d.needShaders`): its casting
	lights, its decals and its light volumes, whether or not they are visible. */
@:noCompletion
@:allow(helix.gyre)
class LayerNeeds {
	final application:Application;
	var casterCount = 0;
	var shownCasterCount = 0;
	// Every decal's mask together, and whether they are laid on the surfaces by the surfaces' own programs (Decals), set by addDecals.
	var decalMasks = 0;
	var laysDecals = false;
	// The decals' own programs created, returning laysDecals, set by a decal.
	var addDecals:Null<(renderer:Renderer, need:LayerNeeds) -> Bool> = null;
	var hasVolumes = false;
	// The values of ModelPass.shadows the layer's lit surfaces are drawn at.
	final shadowKinds:Array<Int> = [];

	function new(application:Application)
		this.application = application;

	// The shadows' kinds, once the lights are counted: those of every casting light together, and of the visible ones, as the layer is
	// drawn until the others are shown.
	function settle():Void {
		shadowKinds.push(kindOf(casterCount));
		var now = kindOf(shownCasterCount);
		if (now != shadowKinds[0])
			shadowKinds.push(now);
	}

	static function kindOf(casterCount:Int):Int
		return casterCount == 0 ? ModelPass.NO_SHADOWS : casterCount <= ShadowPasses.FEW_CASTERS ? ModelPass.FEW_SHADOWS : ModelPass.MANY_SHADOWS;
}
