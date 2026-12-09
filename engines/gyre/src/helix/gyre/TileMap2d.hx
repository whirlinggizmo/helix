package helix.gyre;

import haxe.ds.ReadOnlyArray;
import helix.formats.tiled.TiledLayer;
import helix.gyre.renderer.Renderer;
import helix.log.Log;
import helix.services.tilemaps.TileMapData;

/** Represents a map created in Tiled in a 2D layer: a child node for each of the map's layers, in their order, a tile layer's cells read
	and set, and an object layer's objects read.

	Each of the map's layers is a child of its kind: a `TileLayer2d`, an `ObjectLayer2d`, an `ImageLayer2d`, or a `Node2d` for a group,
	its own layers under it, each named as the map names it (`findTileLayer`, `findObjectLayer`, `findImageLayer`). A layer's offset is its
	node's position, its opacity and visibility the node's, and its tint and parallax its node's own, multiplied by its groups'. The map's
	pixels are the node's local units: a cell is `tileWidth` by `tileHeight` of them, from the map's top left corner.

	The map's layers are created when its data is ready, at the first frame drawn or the first member read after, and nodes the
	application adds under the map follow them. A map loaded again creates its layers again: the cells set are discarded, and the layers'
	nodes are other nodes. While the data loads, and after its load failed, the map doesn't have layers. Only an orthogonal map's tiles
	are drawn: an isometric, staggered or hexagonal map's layers are created and read, its image layers drawn, and its tiles not, logged.

	```haxe
	var map = world.root.add(new TileMap2d(resources.loadTileMapData("maps/level1.tmj")));
	var walls = map.findTileLayer("walls");
	if (walls.getCell(walls.getColumnAt(x), walls.getRowAt(y)) != 0) blocked = true;
	``` */
class TileMap2d extends Node2d {
	/** Creates a map.

		@param dataHandle  Optional. The map's data, from `Resources.loadTileMapData`. */
	public function new(?dataHandle:ResourceHandle<TileMapData>) {
		super();
		drawsQuad = true;
		live.push(this);
		if (dataHandle != null)
			this.dataHandle = dataHandle;
	}

	/** Gets or sets the map's data, from `Resources.loadTileMapData`. The map retains it. Another data creates the map's layers again. */
	public var dataHandle(default, set):ResourceHandle<TileMapData> = ResourceHandle.none;

	/** Gets a cell's width, in the map's pixels: 0 until the data is ready. */
	public var tileWidth(get, never):Int;

	/** Gets a cell's height, in the map's pixels: 0 until the data is ready. */
	public var tileHeight(get, never):Int;

	/** Gets the map's layers' nodes at the top, in the map's order: a group's own layers are its node's children. Empty until the data is
		ready. */
	public var layers(get, never):ReadOnlyArray<Node2d>;

	/** Returns the first tile layer of a name, the groups' layers searched in their place.

		@param name  The layer's name, as the map names it.
		@return  The layer, or null when there isn't one or the data isn't ready. */
	public function findTileLayer(name:String):Null<TileLayer2d> {
		if (refused("findTileLayer") || sync() == null)
			return null;
		for (layer in tileLayers)
			if (layer.name == name)
				return layer;
		return null;
	}

	/** Returns the first object layer of a name, the groups' layers searched in their place.

		@param name  The layer's name, as the map names it.
		@return  The layer, or null when there isn't one or the data isn't ready. */
	public function findObjectLayer(name:String):Null<ObjectLayer2d> {
		if (refused("findObjectLayer") || sync() == null)
			return null;
		for (layer in objectLayers)
			if (layer.name == name)
				return layer;
		return null;
	}

	/** Returns the first image layer of a name, the groups' layers searched in their place.

		@param name  The layer's name, as the map names it.
		@return  The layer, or null when there isn't one or the data isn't ready. */
	public function findImageLayer(name:String):Null<ImageLayer2d> {
		if (refused("findImageLayer") || sync() == null)
			return null;
		for (layer in imageLayers)
			if (layer.name == name)
				return layer;
		return null;
	}

	// Every map created and not disposed, whose layers a copy of its data loaded again creates again (replaced).
	static final live:Array<TileMap2d> = [];

	// The data the layers were created from, and its parts; null until they are.
	@:allow(helix.gyre)
	var builtData:Null<TileMapData> = null;
	@:allow(helix.gyre)
	var parts:Null<TileMapParts> = null;
	// The layers' nodes at the top, and every tile, object and image layer at any depth, in the map's order.
	final topLayers:Array<Node2d> = [];
	final tileLayers:Array<TileLayer2d> = [];
	final objectLayers:Array<ObjectLayer2d> = [];
	final imageLayers:Array<ImageLayer2d> = [];

	// The maps of a data's handle create their layers again: a copy of the data loaded again replaced the old one, which is released
	// after.

	@:allow(helix.gyre)
	static function replaced(handle:Int):Void
		for (map in live)
			if (map.dataHandle.toInt() == handle)
				map.build();

	// The parts the layers are drawn by, the layers created first when the data is ready and they aren't yet; null while the data isn't
	// ready.

	@:allow(helix.gyre)
	function sync():Null<TileMapParts> {
		var data = dataHandle.toInt() == 0 ? null : dataHandle.resource;
		if (data != builtData)
			build();
		return parts;
	}

	// The layers created again from the data: the old ones disposed, the new ones placed before the nodes the application added.
	function build():Void {
		for (node in topLayers)
			node.dispose();
		topLayers.resize(0);
		tileLayers.resize(0);
		objectLayers.resize(0);
		imageLayers.resize(0);
		var data = dataHandle.toInt() == 0 ? null : dataHandle.resource;
		builtData = data;
		parts = TileMapParts.of(data);
		if (data == null || parts == null)
			return;
		if (!parts.drawn && !parts.warned) {
			parts.warned = true;
			Log.warn('${data.path} is ${data.map.orientation}: its tiles aren\'t drawn, only an orthogonal map\'s are', "gyre");
		}
		var at = 0;
		for (layer in data.map.layers) {
			var node = create(layer, 0xffffffff, 1, 1);
			children.insert(at++, node);
			node.parent = this;
			node.snapped = true;
			node.placed = false;
			topLayers.push(node);
		}
	}

	// A layer's node, its tint and parallax multiplied by its groups'.
	function create(layer:TiledLayer, tint:Int, parallaxX:Float, parallaxY:Float):Node2d {
		var color = multiply(tint, layer.tint),
			px = parallaxX * layer.parallaxX,
			py = parallaxY * layer.parallaxY;
		var node:Node2d = switch layer.kind {
			case Tiles:
				var tiles = new TileLayer2d(this, layer, color, px, py);
				tileLayers.push(tiles);
				tiles;
			case Objects:
				var objects = new ObjectLayer2d(this, layer, color, px, py);
				objectLayers.push(objects);
				objects;
			case Image:
				var image = new ImageLayer2d(this, layer, color, px, py);
				imageLayers.push(image);
				image;
			case Group:
				var group = new Node2d();
				for (inner in layer.layers)
					group.add(create(inner, color, px, py));
				group;
		}
		node.name = layer.name;
		node.visible = layer.visible;
		node.opacity = layer.opacity;
		node.transform.position.set(layer.offsetX, layer.offsetY);
		return node;
	}

	// Two colors multiplied channel by channel, 0xAARRGGBB.
	static function multiply(first:Int, second:Int):Int {
		var color = 0;
		for (shift in [24, 16, 8, 0])
			color |= Math.round(((first >>> shift) & 0xff) * ((second >>> shift) & 0xff) / 255) << shift;
		return color;
	}

	// The seconds a map's animated tiles are shown at: the game's clock of the map's scene, or its real clock for a map running Always;
	// 0 outside a scene.

	@:allow(helix.gyre)
	function clock():Float {
		var node:Node2d = this;
		while (node.parent != null)
			node = node.parent;
		var layer = node.rootOf;
		var scene = layer != null ? layer.scene : null;
		if (scene == null || scene.owner == null)
			return 0;
		return effectiveProcessMode() == Always ? scene.owner.frameTime.elapsed : scene.time.elapsed;
	}

	// The layers created when the data became ready since the last frame: the map doesn't draw anything of its own.
	override function drawQuads(renderer:Renderer):Void
		sync();

	override function disposeTree():Void {
		live.remove(this);
		topLayers.resize(0);
		tileLayers.resize(0);
		objectLayers.resize(0);
		imageLayers.resize(0);
		super.disposeTree();
		dataHandle = ResourceHandle.none;
		builtData = null;
		parts = null;
	}

	function set_dataHandle(value:ResourceHandle<TileMapData>):ResourceHandle<TileMapData> {
		if (refused("dataHandle") || value.toInt() == dataHandle.toInt())
			return dataHandle;
		Resources.beginObjectUse(value);
		var old = dataHandle;
		dataHandle = value;
		if (!disposed)
			build();
		Resources.endObjectUse(old);
		return value;
	}

	function get_tileWidth():Int
		return sync() == null ? 0 : builtData.map.tileWidth;

	function get_tileHeight():Int
		return sync() == null ? 0 : builtData.map.tileHeight;

	function get_layers():ReadOnlyArray<Node2d> {
		sync();
		return topLayers;
	}
}
