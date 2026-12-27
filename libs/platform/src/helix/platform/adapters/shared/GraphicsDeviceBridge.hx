package helix.platform.adapters.shared;

/** Provides the graphics calls that every native graphics adapter's C implements (graphics.h).

	The C is built by the graphics adapter the application links, through its own `GraphicsBridge`. */
@:include("graphics.h")
@:noCompletion
extern class GraphicsDeviceBridge {
	@:native("helix_texture") static function texture(w:Int, h:Int, data:cpp.RawPointer<cpp.UInt8>, bytes:Int, levels:Int, format:Int):Int;
	@:native("helix_mipmapped_texture") static function mipmappedTexture(w:Int, h:Int, data:cpp.RawPointer<cpp.UInt8>, bytes:Int):Int;
	@:native("helix_cube_texture") static function cubeTexture(size:Int, data:cpp.RawPointer<cpp.UInt8>, bytes:Int, levels:Int, format:Int):Int;
	@:native("helix_data_texture") static function dataTexture(w:Int, h:Int):Int;
	@:native("helix_update_texture") static function updateTexture(texture:Int, x:Int, y:Int, w:Int, h:Int, data:cpp.RawPointer<cpp.UInt8>, bytes:Int):Int;
	@:native("helix_can_sample") static function canSample(format:Int):Int;
	@:native("helix_msaa_samples") static function msaaSamples():Int;
	@:native("helix_max_msaa_samples") static function maxMsaaSamples():Int;
	@:native("helix_device_info") static function deviceInfo(field:Int):cpp.ConstCharStar;
	@:native("helix_buffer") static function buffer(capacity:Int):Int;
	@:native("helix_static_buffer") static function staticBuffer(data:cpp.RawPointer<cpp.UInt8>, bytes:Int, index:Int):Int;
	@:native("helix_pipeline") static function pipeline(desc:cpp.RawPointer<Int>, count:Int):Int;
	@:native("helix_update") static function update(buffer:Int, data:cpp.RawPointer<cpp.UInt8>, bytes:Int):Int;
	@:native("helix_append") static function append(buffer:Int, data:cpp.RawPointer<cpp.UInt8>, bytes:Int):Int;
	@:native("helix_target") static function target(w:Int, h:Int, format:Int, depth:Int, askedSamples:Int, bottom:Int):Int;
	@:native("helix_target_depth") static function targetDepth(target:Int):Int;
	@:native("helix_max_target_samples") static function maxTargetSamples(format:Int):Int;
	@:native("helix_can_render") static function canRender(format:Int):Int;
	@:native("helix_begin_target") static function beginTarget(target:Int, red:Float, green:Float, blue:Float, alpha:Float):Int;
	@:native("helix_resume_target") static function resumeTarget(target:Int):Int;
	@:native("helix_end_target") static function endTarget():Int;
	@:native("helix_shadow_map") static function shadowMap(size:Int, layers:Int):Int;
	@:native("helix_begin_shadow") static function beginShadow(map:Int, layer:Int):Int;
	@:native("helix_texture_array") static function textureArray(w:Int, h:Int, layers:Int, levels:Int):Int;
	@:native("helix_begin_array") static function beginArray(array:Int, layer:Int, level:Int, red:Float, green:Float, blue:Float, alpha:Float):Int;
	@:native("helix_begin") static function begin(width:Int, height:Int, color:Int):Int;
	@:native("helix_viewport") static function viewport(x:Int, y:Int, w:Int, h:Int):Int;
	@:native("helix_draw") static function draw(pipeline:Int, buffers:cpp.RawPointer<cpp.UInt32>, offsets:cpp.RawPointer<Int>, bufferCount:Int, indices:Int,
		first:Int, count:Int, firstInstance:Int, instanceCount:Int, textures:cpp.RawPointer<cpp.UInt32>, samplings:cpp.RawPointer<Int>, textureCount:Int,
		uniforms:cpp.RawPointer<cpp.UInt8>, uniformBytes:Int):Int;
	@:native("helix_end") static function end():Void;
	@:native("helix_present") static function present():Void;
	@:native("helix_dispose_resource") static function disposeResource(kind:Int, handle:Int):Int;
	@:native("helix_gpu_bytes") static function gpuBytes(kind:Int):Float;
	@:native("helix_read_width") static function readWidth(target:cpp.UInt32):Int;
	@:native("helix_read_height") static function readHeight(target:cpp.UInt32):Int;
	@:native("helix_read_pixels") static function readPixels(target:cpp.UInt32, out:cpp.RawPointer<cpp.UInt8>):Int;
	@:native("helix_scissor") static function scissor(x:Int, y:Int, w:Int, h:Int, on:Int):Int;
}
