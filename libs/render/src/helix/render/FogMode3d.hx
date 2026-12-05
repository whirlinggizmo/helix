package helix.render;

/** Specifies how fog thickens with distance from the camera. */
#if !macro
@:build(helix.platform.macros.EnumNames.build())
#end
enum abstract FogMode3d(Int) {
	/** From zero at `Fog3d.near` to all fog at `Fog3d.far`: three.js's Fog. */
	var Linear = 0;

	/** 1 - e^-(density × distance)²: three.js's FogExp2. */
	var Exponential = 1;
}
