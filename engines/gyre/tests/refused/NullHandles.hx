import helix.gyre.AudioPlayer;
import helix.gyre.ResourceHandle;
import helix.services.audio.AudioData;
import helix.services.images.ImageData;

/** An application writing null where a `ResourceHandle` is expected, which doesn't build on any target: `helix.py test` builds it for JS
	and natively and checks that each null is refused, and that `ResourceHandle.none`, an optional argument left out, and a
	`Null<ResourceHandle<T>>` assigned null aren't refused. */
class NullHandles {
	static var field:ResourceHandle<ImageData> = null;

	static function take(handle:ResourceHandle<ImageData>):Void {}

	static function maybe(?handle:ResourceHandle<ImageData>):Void {}

	static function give():ResourceHandle<ImageData>
		return null;

	static function main():Void {
		var local:ResourceHandle<ImageData> = null;
		local = null;
		take(null);
		var skin:{imageHandle:ResourceHandle<ImageData>} = {imageHandle: null};
		var player = new AudioPlayer(ResourceHandle.none);
		player.audioDataHandle = null;
		var allowed:ResourceHandle<AudioData> = ResourceHandle.none;
		var optional:Null<ResourceHandle<ImageData>> = null;
		maybe();
		maybe(null);
		take(ResourceHandle.none);
	}
}
