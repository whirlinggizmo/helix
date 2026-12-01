package helix.raylib.internal;

/** Represents the PBR shader on the GPU (`LoadPbrShader`), and its skinned and instanced twins: a program whose draws compute a
	normal-mapped mesh's tangents first. Only `LoadPbrShader` creates one, so an application without it doesn't link any of it. */
@:noCompletion
class LitProgram extends Program {
	/** Returns the textures a draw binds, as `Program`'s. A mesh without tangents whose material has a normal map receives them first
		(`GenMeshTangents`), as glTF requests of a file without them.

		@param mesh  The mesh drawn.
		@param locs  The locations it is drawn by, by `SHADER_LOC_*`.
		@param material  The material.
		@return  The textures' handles, by slot; -1 for a slot that isn't bound. */
	override public function mapTextures(mesh:helix.raylib.Mesh, locs:Array<Int>, material:helix.raylib.Material):Array<Int> {
		var maps = material.maps;
		if (mesh.tangents == null
			&& mesh.texcoords != null
			&& mesh.normals != null
			&& maps[helix.raylib.Raylib.MATERIAL_MAP_NORMAL].texture.id > 0)
			@:privateAccess helix.raylib.modules.RModels.GenMeshTangents(mesh);
		return super.mapTextures(mesh, locs, material);
	}
}
