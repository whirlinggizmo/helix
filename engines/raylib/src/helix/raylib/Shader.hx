package helix.raylib;

/** Represents raylib's `Shader`: a program and the locations of what it declares.

	Created by `LoadCompiledShaderAsync` or `LoadCompiledShaderFromMemory`, or by helix-raylib's own, such as
	`LoadPbrShader` (`helix.raylib.extras.Lighting`). */
class Shader {
	/** Gets the program's handle, 0 when there isn't one. */
	@:allow(helix.raylib)
	public var id(default, null):Int;

	/** Gets the locations of the values raylib sets itself, by `SHADER_LOC_*`, -1 for each the shader doesn't declare.

		An application may set them, as raylib's applications do. Values are located by name here, so setting them doesn't change
		anything. */
	public var locs(default, null):Array<Int>;

	@:allow(helix.raylib)
	var program:Null<helix.raylib.internal.Program>;

	// A material's copy (`Material.shader`), retaining the material's count, as a map's copy of a texture does (`Texture2D.mapped`).
	@:allow(helix.raylib)
	var mapped = false;

	// Whether a material's copy has released the material's count already, through `UnloadShader`.
	@:allow(helix.raylib)
	var spent = false;

	/** Creates a shader's record. See `LoadCompiledShaderAsync` for creating a shader.

		@param id  The handle.
		@param locs  The locations, by `SHADER_LOC_*`. */
	@:allow(helix.raylib)
	function new(id:Int, locs:Array<Int>, program:Null<helix.raylib.internal.Program>) {
		this.id = id;
		this.locs = locs;
		this.program = program;
	}
}
