package helix.recast.internal;

/** Provides helix-recast's C ABI (hr.h): natively compiled with the application by hxcpp, in a page the calls of the loaded recast.wasm,
	which `Recast.loadAsync` stores in the global `helixRecast`. */
#if cpp
@:include("hr.h")
@:buildXml("<set name='HELIX_RECAST' value='${haxelib:helix-recast}' unless='HELIX_RECAST'/>
<include name='${HELIX_RECAST}/vendor/recast/files.xml'/>
<files id='haxe'><compilerflag value='-I${HELIX_RECAST}/src/helix/recast/internal'/></files>
<target id='haxe'><files id='helix-recast'/></target>")
#else
@:native("helixRecast")
#end
@:noCompletion
extern class Hr {
	@:native("hr_mesh_build") static function meshBuild(pointCount:Int, triangleCount:Int, radius:Float, height:Float, stepHeight:Float,
		walkableNormalY:Float):Int;
	@:native("hr_mesh_dispose") static function meshDispose(mesh:Int):Void;
	@:native("hr_mesh_find_path") static function meshFindPath(mesh:Int, fromX:Float, fromY:Float, fromZ:Float, toX:Float, toY:Float, toZ:Float):Int;
	@:native("hr_path_is_partial") static function pathIsPartial():Int;
	@:native("hr_crowd_create") static function crowdCreate(mesh:Int):Int;
	@:native("hr_crowd_compute") static function crowdCompute(crowd:Int, count:Int):Void;
	@:native("hr_crowd_dispose") static function crowdDispose(crowd:Int):Void;
}
