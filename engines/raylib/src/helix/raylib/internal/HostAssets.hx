package helix.raylib.internal;

/** The application's assets, whose refusal of a path outside every root names the asset hosts, as a raylib application
	recognizes them. */
@:noCompletion
class HostAssets extends helix.services.assets.Assets {
	override function outside(path:String):String
		return 'Invalid file path: $path is outside every asset host (${[for (host in Runtime.assetHosts()) Runtime.hostRoot(host)].join(", ")})';
}
