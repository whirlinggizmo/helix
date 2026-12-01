import haxe.Json;
import haxe.crypto.Sha256;
import haxe.io.Bytes;
import helix.platform.GrowingSource;
import helix.services.assets.AssetSource;
import helix.services.assets.Assets;
import helix.services.assets.FileSystemSource;
import helix.services.assets.StoredCopies;
import helix.services.assets.ManifestCache;
import helix.services.assets.MemoryCache;
import helix.services.assets.RevalidateCache;
import helix.services.assets.ServerSource;
import helix.services.assets.TrustCache;

/** Checks Assets over fake file systems and HTTP: sources queried in order; a server's file stored with its record (its byte count, a
	label only under a manifest), used fresh, queried when stale (a 304 using the copy), trusted, used offline, removed when the server
	doesn't have it any longer (404 and 410); MemoryCache fetching once a run and not writing anything; a replacement deleting the old
	record, writing the bytes, then the record, so a failed write never leaves a record beside bytes it doesn't describe; a copy whose
	size differs from its record, bytes without a record, a record without bytes and a record of an older shape all downloaded again; the
	manifests' tree deciding without a request, a listed download hashed before it is stored, a file a manifest omits always queried, the
	copies of names a newer manifest omits deleted when that manifest arrives; shipped files read in place; `deleteCopy`; located files;
	natively a server's stream downloaded in two parts, its last 64 KiB first; aborts and dispose; paths resolved against each source's
	root, writes, lists and the cache's list; `StoredCopies` over a file system two servers' caches share, listing every server's copies
	with their URLs, one whose URL isn't recorded by its path alone, and emptying them all, the URL recorded again with the next copy;
	and the sources set, a read in flight served by the sources it was issued over, a read after by the new ones, and natively a located
	download still read to its end. */
@:access(helix.services.assets.Assets)
class AssetsTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static var http:FakeHttp;
	static var cache:FakeFileSystem;
	static var shipped:FakeFileSystem;
	static final made:Array<Assets> = [];

	static function pump():Void
		for (_ in 0...30) {
			http.poll();
			cache.poll();
			shipped.poll();
			for (assets in made)
				assets.poll();
		}

	static function make(sources:Array<AssetSource>):Assets {
		var assets = new Assets(sources);
		made.push(assets);
		return assets;
	}

	static function server(url:String, cache:helix.services.assets.AssetCache):ServerSource
		return new ServerSource(url, http, cache);

	static function text(s:String):Bytes
		return Bytes.ofString(s);

	static function hash(bytes:Bytes):String
		return "sha256:" + Sha256.make(bytes).toHex();

	static function load(assets:Assets, path:String):{bytes:Null<String>, failure:Null<String>} {
		var result = {bytes: null, failure: null};
		assets.read(path, bytes -> result.bytes = bytes.toString(), message -> result.failure = message);
		pump();
		return result;
	}

	// The URLs requested since the request at before.
	static function askedSince(before:Int):Array<String>
		return [for (r in http.requests.slice(before)) r.url];

	// A stored copy's record, parsed; null when there isn't one.
	static function record(url:String, path:String):Dynamic {
		var bytes = cache.files.get('${dir(url)}/records/$path');
		return bytes == null ? null : Json.parse(bytes.toString());
	}

	static function stored(url:String, path:String):Bool
		return cache.files.exists('${dir(url)}/files/$path');

	static function main():Void {
		http = new FakeHttp();
		cache = new FakeFileSystem();
		shipped = new FakeFileSystem();
		var base = "https://example.com/game/";
		shipped.files.set("jump.wav", text("shipped jump"));
		http.routes.set(base + "music.ogg", {status: 200, headers: ["etag" => '"m1"', "cache-control" => "max-age=0"], body: text("music v1")});

		var assets = make([new FileSystemSource(shipped), server(base, new RevalidateCache(cache))]);
		var called = false;
		assets.read("jump.wav", _ -> called = true);
		check(!called, "never called back during the call");
		pump();
		check(called && http.requests.length == 0, "the first source that has it responds");

		check(load(assets, "music.ogg").bytes == "music v1" && http.requests.length == 1, "missing from the first: the server's");
		check(stored(base, "music.ogg") && record(base, "music.ogg") != null, "stored, with its record");
		var r = record(base, "music.ogg");
		check(r.size == 8 && r.label == null && r.etag == '"m1"', "the record: its byte count and validators, without a label outside a manifest");

		http.routes.set(base + "music.ogg", {status: 0, respond: headers -> headers.get("If-None-Match") == '"m1"' ? {status: 304} : null});
		check(load(assets, "music.ogg").bytes == "music v1" && http.requests.length == 2, "stale: queried with its ETag; 304, the copy");

		http.routes.set(base + "fresh.txt", {status: 200, headers: ["cache-control" => "max-age=3600"], body: text("fresh")});
		load(assets, "fresh.txt");
		var before = http.requests.length;
		check(load(assets, "fresh.txt").bytes == "fresh" && http.requests.length == before, "fresh: the copy, without a request");

		http.offline = true;
		check(load(assets, "music.ogg").bytes == "music v1", "offline: the copy");
		var lost = load(assets, "nowhere.txt");
		check(lost.bytes == null && lost.failure != null, "offline without a copy: failed");
		http.offline = false;

		var trusted = make([server(base, new TrustCache(cache))]);
		before = http.requests.length;
		check(load(trusted, "music.ogg").bytes == "music v1"
			&& http.requests.length == before, "Trust: a stale copy used without a request");

		http.routes.remove(base + "music.ogg");
		var gone = load(assets, "music.ogg");
		check(gone.bytes == null
			&& gone.failure.indexOf("file not found in any of the asset sources") >= 0, "removed from the server (404): file not found");
		check(!stored(base, "music.ogg") && record(base, "music.ogg") == null, "and the copy and its record are removed");
		http.routes.set(base + "old.txt", {status: 200, body: text("old")});
		load(assets, "old.txt");
		http.routes.set(base + "old.txt", {status: 410});
		check(load(assets, "old.txt").bytes == null
			&& !stored(base, "old.txt")
			&& record(base, "old.txt") == null, "410: both removed too");

		memory();
		pairs(base);
		manifests();
		dropping();
		deleting(base);

		var source = null;
		assets.locate("jump.wav", (s, release) -> source = s);
		pump();
		check(local(source) == "fake:jump.wav", "a file system's file located where it is");
		source = null;
		assets.locate("fresh.txt", (s, release) -> {
			source = s;
			release();
		});
		pump();
		check(local(source) != null
			&& local(source).indexOf("fresh.txt") >= 0
			&& cache.held == 0, "a server's stored copy located, and released");
		cache.files.set('${dir(base)}/files/fresh.txt', text("fresh, but longer"));
		before = http.requests.length;
		source = null;
		assets.locate("fresh.txt", (s, release) -> source = s);
		pump();
		check(askedSince(before).join(",") == base + "fresh.txt"
			&& local(source) != null
			&& cache.files.get('${dir(base)}/files/fresh.txt').toString() == "fresh",
			"a located copy whose size isn't its record's: downloaded again");

		http.routes.set(base + "song.ogg", {status: 200, body: text("streamed song")});
		source = null;
		assets.locate("song.ogg", (s, _) -> source = s);
		pump();
		check(source != null && stored(base, "song.ogg"), "a server's file located as it downloads, and stored");

		#if !js
		ranged(base);
		#end

		var answered = false;
		var abort = assets.read("jump.wav", _ -> answered = true);
		abort();
		pump();
		check(!answered, "aborted: the callback isn't called");
		assets.read("fresh.txt", _ -> answered = true, _ -> answered = true);
		assets.dispose();
		pump();
		check(!answered, "disposed: the callbacks aren't called");

		watching(base);
		paths(base);
		var emptied = false;
		assets.clearCache(() -> emptied = true);
		check(!emptied, "clearCache calls back later");
		pump();
		check(emptied && !stored(base, "fresh.txt"), "clearCache empties the cache");
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}

	// MemoryCache: fetched once a run, past the HTTP caches, without writes; a new run fetches again; a refused path called back at a
	// poll.
	static function memory():Void {
		var other = "https://other.example/";
		http.routes.set(other + "dev.txt", {status: 200, body: text("dev")});
		var writes = cache.writes;
		var off = make([server(other, new MemoryCache())]);
		var before = http.requests.length;
		load(off, "dev.txt");
		check(http.requests.length == before + 1 && http.requests[before].noCache, "MemoryCache: downloaded past the HTTP caches");
		before = http.requests.length;
		var got = null;
		off.read("dev.txt", bytes -> got = bytes.toString());
		check(got == null, "MemoryCache: a stored file not delivered during the call");
		pump();
		check(got == "dev" && http.requests.length == before, "MemoryCache: fetched once a run");
		check(cache.writes == writes, "MemoryCache: the cache isn't written");
		before = http.requests.length;
		check(load(make([server(other, new MemoryCache())]), "dev.txt").bytes == "dev" && http.requests.length == before + 1,
			"MemoryCache: the next run downloads again");
		http.routes.set(other + "my file.txt", {status: 200, body: text("spaced")});
		before = http.requests.length;
		var spaced = null;
		off.read("my file.txt", _ -> throw "a server was queried for a path the file systems refuse", m -> spaced = m);
		check(spaced == null, "a refused path: not called back during the call");
		pump();
		check(spaced != null && spaced.indexOf("Invalid file path") >= 0 && http.requests.length == before,
			"a path the file systems refuse: a server isn't queried for it either, and it fails as they do");
	}

	// The bytes and their record: the write order, a failed write at each step, a rollback, sizes, and missing halves.
	static function pairs(base:String):Void {
		var url = "https://pairs.example/";
		var assets = make([server(url, new RevalidateCache(cache))]);
		var d = dir(url);
		http.routes.set(url + "a.txt", {status: 200, headers: ["etag" => '"a1"'], body: text("a one")});
		var ops = cache.ops.length;
		load(assets, "a.txt");
		check(cache.ops.slice(ops).join(",") == 'write $d/url,write $d/files/a.txt,write $d/records/a.txt',
			"a first download: the server's URL, the bytes, then the record: " + cache.ops.slice(ops));
		http.routes.set(url + "a.txt", {status: 200, headers: ["etag" => '"a2"'], body: text("a two!")});
		ops = cache.ops.length;
		check(load(assets, "a.txt").bytes == "a two!", "a changed file: the new bytes");
		check(cache.ops.slice(ops).join(",") == 'write $d/url,delete $d/records/a.txt,write $d/files/a.txt,write $d/records/a.txt',
			"a replacement: the server's URL, the old record deleted, the bytes written, the record last: " + cache.ops.slice(ops));

		// The record's write fails: a record isn't left beside the new bytes, and the next load downloads.
		http.routes.set(url + "a.txt", {status: 200, headers: ["etag" => '"a3"'], body: text("a three")});
		cache.failWrite = path -> path == '$d/records/a.txt';
		load(assets, "a.txt");
		cache.failWrite = null;
		check(record(url, "a.txt") == null
			&& cache.files.get('$d/files/a.txt').toString() == "a three", "the record's write failed: without a record");
		// The server rolls back to a2: the copy doesn't have a record, so it is downloaded, never used for a2.
		http.routes.set(url + "a.txt", {
			status: 0,
			respond: headers -> headers.get("If-None-Match") == '"a2"' ? {status: 304} : {status: 200, headers: ["etag" => '"a2"'], body: text("a two!")}
		});
		var before = http.requests.length;
		check(load(assets, "a.txt").bytes == "a two!" && http.requests[before].headers.get("If-None-Match") == null,
			"rolled back: downloaded whole, the newer bytes never served as a2");

		// The bytes' write fails: the old record was deleted first, so the old bytes are downloaded again, not used under a new label.
		http.routes.set(url + "b.txt", {status: 200, headers: ["etag" => '"b1"'], body: text("b one")});
		load(assets, "b.txt");
		http.routes.set(url + "b.txt", {status: 200, headers: ["etag" => '"b2"'], body: text("b two")});
		cache.failWrite = path -> path == '$d/files/b.txt';
		check(load(assets, "b.txt").bytes == "b two", "a copy that can't be stored: the download still delivers");
		cache.failWrite = null;
		check(record(url, "b.txt") == null && cache.files.get('$d/files/b.txt').toString() == "b one",
			"the bytes' write failed: the old bytes, without a record");
		before = http.requests.length;
		check(load(assets, "b.txt").bytes == "b two" && askedSince(before).length == 1, "bytes without a record: downloaded again");

		// A size that doesn't match, bytes without a record, a record without bytes, a record of an older shape.
		http.routes.set(url + "c.txt", {status: 200, headers: ["cache-control" => "max-age=3600"], body: text("c")});
		load(assets, "c.txt");
		cache.files.set('$d/files/c.txt', text("c, truncated or foreign"));
		before = http.requests.length;
		check(load(assets, "c.txt").bytes == "c" && askedSince(before).length == 1, "a copy whose size isn't its record's: downloaded again");
		cache.files.remove('$d/records/c.txt');
		before = http.requests.length;
		check(load(assets, "c.txt").bytes == "c" && askedSince(before).length == 1, "bytes without a record: downloaded");
		cache.files.remove('$d/files/c.txt');
		before = http.requests.length;
		check(load(assets, "c.txt").bytes == "c" && askedSince(before).length == 1, "a record without bytes: downloaded");
		cache.files.set('$d/records/c.txt', text('{"hash": "${hash(text("c"))}", "freshUntil": 1e12, "etag": "\\"c0\\""}'));
		before = http.requests.length;
		check(load(assets, "c.txt").bytes == "c"
			&& askedSince(before).length == 1
			&& http.requests[before].headers.get("If-None-Match") == null,
			"a record of the older shape reads as missing: downloaded whole");
		check(record(url, "c.txt").size == 1, "and stored in the new shape");
	}

	// The manifests: a run requesting only the root's, a listed download hashed before it is stored under its label, an unlisted one
	// without a label, a file a manifest omits queried, shipped files read in place.
	static function manifests():Void {
		var site = "https://site.example/";
		var level = text("level one"),
			levels = text('{"manifest": 1, "files": {"1.json": "${hash(level)}"}}');
		var root = text('{"manifest": 1, "files": {}, "dirs": {"levels": "${hash(levels)}"}}');
		http.routes.set(site + "manifest.json", {status: 200, headers: ["etag" => '"r1"'], body: root});
		http.routes.set(site + "levels/manifest.json", {status: 200, body: levels});
		http.routes.set(site + "levels/1.json", {status: 200, body: level});
		var listed = make([server(site, new ManifestCache(cache))]);
		check(load(listed, "levels/1.json").bytes == "level one", "a file the manifests list: downloaded");
		check(record(site, "levels/1.json").label == hash(level), "stored under the hash its manifest lists");
		var nextRun = make([server(site, new ManifestCache(cache))]);
		var before = http.requests.length;
		check(load(nextRun, "levels/1.json").bytes == "level one", "the next run: the copy");
		var asked = askedSince(before);
		check(asked.length == 1 && asked[0] == site + "manifest.json", "only the root's manifest queried: the rest determined from its hashes");
		check(http.requests[http.requests.length - 1].headers.get("If-None-Match") == '"r1"', "the root queried with its copy's ETag");

		http.routes.set(site + "levels/2.json", {status: 200, headers: ["cache-control" => "max-age=3600"], body: text("two")});
		load(nextRun, "levels/2.json");
		check(record(site, "levels/2.json").label == null, "a file that isn't in any manifest: stored without a label");
		var third = make([server(site, new ManifestCache(cache))]);
		before = http.requests.length;
		load(third, "levels/2.json");
		check(askedSince(before).indexOf(site + "levels/2.json") >= 0, "a file its directory's manifest omits is queried, however fresh");

		http.routes.set(site + "levels/1.json", {status: 200, body: text("tampered")});
		cache.files.remove('${dir(site)}/files/levels/1.json');
		var fourth = make([server(site, new ManifestCache(cache))]);
		var bad = load(fourth, "levels/1.json");
		check(bad.bytes == null && bad.failure != null, "a download that doesn't match its manifest fails");
		check(!stored(site, "levels/1.json") && record(site, "levels/1.json") == null, "and its bytes and record aren't stored");

		var plain = "https://plain.example/";
		http.routes.set(plain + "a.txt", {status: 200, headers: ["cache-control" => "max-age=3600"], body: text("a")});
		var unlisted = make([server(plain, new RevalidateCache(cache))]);
		before = http.requests.length;
		check(load(unlisted, "a.txt").bytes == "a"
			&& load(unlisted, "a.txt").bytes == "a"
			&& askedSince(before).join(",") == plain + "a.txt",
			"RevalidateCache doesn't look for a manifest");
		var warned = [];
		helix.log.Log.listen((_, message) -> warned.push(message));
		var expecting = make([server(plain, new ManifestCache(cache))]);
		check(load(expecting, "a.txt").bytes == "a" && warned.join("").indexOf("there isn't a manifest") >= 0,
			"ManifestCache on a server without one: warned, and its files as RevalidateCache treats them");

		// Shipped files under the server's manifests: the same file read in place, a patched one downloaded.
		var cdn = "https://cdn.example/";
		var same = text("same"), oldB = text("old b"), newB = text("new b");
		var ship = new FakeFileSystem();
		ship.files.set("pack/a.png", same);
		ship.files.set("pack/b.png", oldB);
		var shipPack = text('{"manifest": 1, "files": {"a.png": "${hash(same)}", "b.png": "${hash(oldB)}"}}');
		ship.files.set("pack/manifest.json", shipPack);
		ship.files.set("manifest.json", text('{"manifest": 1, "dirs": {"pack": "${hash(shipPack)}"}}'));
		var cdnPack = text('{"manifest": 1, "files": {"a.png": "${hash(same)}", "b.png": "${hash(newB)}"}}');
		http.routes.set(cdn + "manifest.json", {status: 200, body: text('{"manifest": 1, "dirs": {"pack": "${hash(cdnPack)}"}}')});
		http.routes.set(cdn + "pack/manifest.json", {status: 200, body: cdnPack});
		http.routes.set(cdn + "pack/a.png", {status: 200, body: same});
		http.routes.set(cdn + "pack/b.png", {status: 200, body: newB});
		var patched = make([
			server(cdn, new ManifestCache(cache, {shipped: [ship]})),
			new FileSystemSource(ship)
		]);
		before = http.requests.length;
		function shippedLoad(assets:Assets, path:String):Null<String> {
			var got = null;
			assets.read(path, bytes -> got = bytes.toString());
			for (_ in 0...30) {
				http.poll();
				cache.poll();
				ship.poll();
				assets.poll();
			}
			return got;
		}
		check(shippedLoad(patched, "pack/a.png") == "same" && askedSince(before).indexOf(cdn + "pack/a.png") < 0,
			"a shipped file with the server's hash: read in place, not downloaded");
		check(!stored(cdn, "pack/a.png"), "and not copied");
		check(shippedLoad(patched, "pack/b.png") == "new b", "a shipped file the server has patched: downloaded");
		var unshipped = make([server(cdn, new ManifestCache(cache)), new FileSystemSource(ship)]);
		cache.files.remove('${dir(cdn)}/records/pack/a.png');
		before = http.requests.length;
		check(shippedLoad(unshipped, "pack/a.png") == "same" && askedSince(before).indexOf(cdn + "pack/a.png") >= 0,
			"a shipped tree not provided to the cache: downloaded, as the cache can't determine that the shipped file is the same");
		http.offline = true;
		ship.files.set("pack/c.png", text("only shipped"));
		var offline = make([
			server("https://unreached.example/", new ManifestCache(cache, {shipped: [ship]})),
			new FileSystemSource(ship)
		]);
		check(shippedLoad(offline, "pack/c.png") == "only shipped", "offline without a copy: the shipped file");
		http.offline = false;
	}

	// A directory's manifest that stops listing names: their copies, and a removed subdirectory's, deleted when that manifest arrives.
	static function dropping():Void {
		var url = "https://drops.example/";
		var a = text("a"), b = text("b"), x = text("x"), y = text("y");
		var old = text('{"manifest": 1, "files": {"x.txt": "${hash(x)}"}, "dirs": {"deep": "${hash(text('{"manifest": 1, "files": {"y.txt": "${hash(y)}"}}'))}"}}');
		var deep = text('{"manifest": 1, "files": {"y.txt": "${hash(y)}"}}');
		var pack1 = text('{"manifest": 1, "files": {"a.txt": "${hash(a)}", "b.txt": "${hash(b)}"}, "dirs": {"old": "${hash(old)}"}}');
		var pack2 = text('{"manifest": 1, "files": {"a.txt": "${hash(a)}"}}');
		http.routes.set(url + "manifest.json", {status: 200, body: text('{"manifest": 1, "dirs": {"pack": "${hash(pack1)}"}}')});
		http.routes.set(url + "pack/manifest.json", {status: 200, body: pack1});
		http.routes.set(url + "pack/old/manifest.json", {status: 200, body: old});
		http.routes.set(url + "pack/old/deep/manifest.json", {status: 200, body: deep});
		http.routes.set(url + "pack/a.txt", {status: 200, body: a});
		http.routes.set(url + "pack/b.txt", {status: 200, body: b});
		http.routes.set(url + "pack/old/x.txt", {status: 200, body: x});
		http.routes.set(url + "pack/old/deep/y.txt", {status: 200, body: y});
		var first = make([server(url, new ManifestCache(cache))]);
		for (path in ["pack/a.txt", "pack/b.txt", "pack/old/x.txt", "pack/old/deep/y.txt"])
			load(first, path);
		check(stored(url, "pack/b.txt") && stored(url, "pack/old/x.txt") && stored(url, "pack/old/deep/y.txt"), "every listed file stored");
		http.routes.set(url + "manifest.json", {status: 200, body: text('{"manifest": 1, "dirs": {"pack": "${hash(pack2)}"}}')});
		http.routes.set(url + "pack/manifest.json", {status: 200, body: pack2});
		var next = make([server(url, new ManifestCache(cache))]);
		check(load(next, "pack/a.txt").bytes == "a", "the next run, its manifest changed: a retained name still read");
		check(stored(url, "pack/a.txt"), "a name it still lists: still stored");
		check(!stored(url, "pack/b.txt") && record(url, "pack/b.txt") == null, "a name it removed: its copy and record deleted as the manifest arrived");
		check(!stored(url, "pack/old/x.txt") && !stored(url, "pack/old/deep/y.txt") && record(url, "pack/old/deep/y.txt") == null,
			"a subdirectory it removed: every copy under it deleted");
	}

	// deleteCopy: every server's copy and record deleted, a file system's file unchanged, called back later; the next load downloads.
	static function deleting(base:String):Void {
		var one = "https://one.example/", two = "https://two.example/";
		var files = new FakeFileSystem();
		files.files.set("d.txt", text("local d"));
		http.routes.set(one + "d.txt", {status: 200, headers: ["cache-control" => "max-age=3600"], body: text("one d")});
		http.routes.set(two + "d.txt", {status: 200, headers: ["cache-control" => "max-age=3600"], body: text("two d")});
		var first = make([server(one, new RevalidateCache(cache))]);
		var second = make([server(two, new TrustCache(cache))]);
		load(first, "d.txt");
		load(second, "d.txt");
		var both = make([
			server(one, new RevalidateCache(cache)),
			server(two, new TrustCache(cache)),
			new FileSystemSource(files)
		]);
		var deleted = false;
		both.deleteCopy("d.txt", () -> deleted = true);
		check(!deleted, "deleteCopy: not called back during the call");
		for (_ in 0...10) {
			pump();
			files.poll();
		}
		check(deleted
			&& !stored(one, "d.txt")
			&& record(one, "d.txt") == null
			&& !stored(two, "d.txt")
			&& record(two, "d.txt") == null,
			"deleteCopy: every server's copy and record deleted");
		check(files.files.get("d.txt").toString() == "local d", "a file system's file unchanged");
		var before = http.requests.length;
		check(load(first, "d.txt").bytes == "one d" && askedSince(before).length == 1, "the next load downloads it");
		var refused = null;
		both.deleteCopy("bad name.txt", () -> refused = "deleted", m -> refused = m);
		pump();
		check(refused != null && refused.indexOf("Invalid file path") >= 0, "a path the file systems refuse: refused");
	}

	// A file changed while the application runs: watched without reading, fetched again past every cache when notified, by path or by
	// the URL it's served at, its new copy stored; a failure retaining the old and not calling any watch; a stopped watch not called any
	// more.
	static function watching(base:String):Void {
		var files = new FakeFileSystem();
		files.files.set("shaders/glow.shader", text("glow v1"));
		var local = make([new FileSystemSource(files)]);
		var seen:Array<String> = [];
		var stop = local.watch("shaders/glow.shader", bytes -> seen.push(bytes.toString()));
		files.poll();
		check(seen.length == 0 && files.held == 0, "a watch doesn't read anything");
		files.files.set("shaders/glow.shader", text("glow v2"));
		local.notifyChanged("shaders/glow.shader");
		check(seen.length == 0, "the watch isn't called during notifyChanged");
		for (_ in 0...5)
			files.poll();
		check(seen.join(",") == "glow v2", "a file system's file read again, the watch passed its bytes");
		local.notifyChanged("shaders/other.shader");
		for (_ in 0...5)
			files.poll();
		check(seen.length == 1, "another path's change doesn't reach any watch");
		stop();
		local.notifyChanged("shaders/glow.shader");
		for (_ in 0...5)
			files.poll();
		check(seen.length == 1, "a stopped watch isn't called any more");

		http.routes.set(base + "shaders/lit.shader", {status: 200, headers: ["cache-control" => "max-age=3600"], body: text("lit v1")});
		var served = make([server(base, new RevalidateCache(cache))]);
		check(load(served, "shaders/lit.shader").bytes == "lit v1", "stored, fresh for an hour");
		var got:Array<String> = [];
		served.watch("shaders/lit.shader", bytes -> got.push(bytes.toString()));
		http.routes.set(base + "shaders/lit.shader", {status: 200, headers: ["cache-control" => "max-age=3600"], body: text("lit v2")});
		var before = http.requests.length;
		served.notifyChanged("shaders/lit.shader");
		pump();
		check(got.join(",") == "lit v2"
			&& http.requests.length == before + 1
			&& http.requests[before].noCache
			&& http.requests[before].headers.get("If-None-Match") == null,
			"a server's file requested again past the HTTP caches and the fresh copy");
		before = http.requests.length;
		check(load(served, "shaders/lit.shader").bytes == "lit v2"
			&& http.requests.length == before, "the new copy stored in the old's place");
		http.offline = true;
		served.notifyChanged("shaders/lit.shader");
		pump();
		http.offline = false;
		check(got.length == 1
			&& load(served, "shaders/lit.shader").bytes == "lit v2", "a failed fetch retains the old copy and doesn't call any watch");
		http.routes.set(base + "shaders/lit.shader", {status: 200, body: text("lit v3")});
		served.notifyChanged(base + "shaders/lit.shader?v=3");
		pump();
		check(got.join(",") == "lit v2,lit v3", "an absolute URL the server serves maps to its path");
		served.notifyChanged("https://elsewhere.example/shaders/lit.shader");
		pump();
		check(got.length == 2, "a URL that isn't served by any source is skipped");

		var page = "assets/";
		http.routes.set(page + "shaders/quad.shader", {status: 200, body: text("quad v2")});
		var inPage = make([server(page, new RevalidateCache(cache))]);
		var quads:Array<String> = [];
		inPage.watch("shaders/quad.shader", bytes -> quads.push(bytes.toString()));
		inPage.notifyChanged("/assets/shaders/quad.shader");
		pump();
		inPage.notifyChanged("http://localhost:8080/assets/shaders/quad.shader");
		pump();
		check(quads.join(",") == "quad v2,quad v2", "a source relative to the page: the URL from the server's root, or absolute, maps to its path");
		inPage.notifyChanged("/other/shaders/quad.shader");
		pump();
		check(quads.length == 2, "a URL outside the source's skipped");
	}

	// Paths: each source resolving a path against its root, `.` and `..` followed, a path outside every root missing; join; a URL and a
	// path from the server's root read from a server; writes to the first writable source, its watches notified; lists merged from the
	// file systems; a server's copies listed once its read completes; watches matched by where a source resolves the path.
	static function paths(base:String):Void {
		check(Assets.join("levels/1.json", "../custom/1.json") == "levels/../custom/1.json"
			&& Assets.join("a.png", "b.png") == "b.png"
			&& Assets.join("x/a.json", "/abs/b.png") == "/abs/b.png"
			&& Assets.join(base + "a.json", "b.png") == base + "b.png",
			"join: a path joined to the naming file's directory, an absolute path or URL as it is");

		var files = new FakeFileSystem(), other = new FakeFileSystem();
		files.files.set("custom/1.json", text("custom 1"));
		files.files.set("levels/1.json", text("level 1"));
		other.files.set("levels/2.json", text("level 2"));
		other.files.set("levels/bonus/3.json", text("level 3"));
		var local = make([new FileSystemSource(files), new FileSystemSource(other)]);
		function pumpLocal()
			for (_ in 0...10) {
				files.poll();
				other.poll();
				local.poll();
			}
		var got = null;
		local.read(Assets.join("levels/1.json", "../custom/1.json"), bytes -> got = bytes.toString());
		pumpLocal();
		check(got == "custom 1", "a joined path's .. followed by the source");
		var missed = false, failure = null;
		local.read("../secret.txt", _ -> throw "read outside the root", () -> missed = true, m -> failure = m);
		pumpLocal();
		check(missed && failure == null, "a path outside every root: missing");
		local.read("../secret.txt", _ -> throw "read outside the root", m -> failure = m);
		pumpLocal();
		check(failure == "Invalid file path: ../secret.txt is outside every asset source's root", "without missing, the failure reports it: " + failure);
		missed = false;
		local.read("my level.json", _ -> throw "read a name the file systems refuse", () -> missed = true, m -> failure = m);
		pumpLocal();
		check(missed, "a name the file systems refuse: missing");
		check(new FileSystemSource(files).resolve("levels/../../x") == null
			&& new FileSystemSource(files).resolve("./levels/1.json") != null,
			"resolve: null above the root");
		#if sys
		var absolute = sys.FileSystem.absolutePath("fake") + "/levels/./1.json";
		got = null;
		local.read(absolute, bytes -> got = bytes.toString());
		pumpLocal();
		check(got == "level 1", "natively an absolute path under the root: read from it");
		#end
		missed = false;
		local.read("/elsewhere/levels/1.json", _ -> throw "read an absolute path outside the root", () -> missed = true);
		pumpLocal();
		check(missed, "an absolute path outside every root: missing");

		// Listed: the file systems' entries merged, sorted, once each.
		var names = null;
		local.list("levels", n -> names = n.join(","));
		pumpLocal();
		check(names == "1.json,2.json,bonus/", "a directory listed from every file system: " + names);
		local.list("nowhere", n -> names = n.join(","));
		pumpLocal();
		check(names == "", "a directory not found in any: []");
		failure = null;
		local.list("../up", _ -> throw "listed outside", m -> failure = m);
		pumpLocal();
		check(failure != null && failure.indexOf("is outside every asset source's root") >= 0, "a directory outside every root fails");

		// Written: to the first writable source, read back, its watches notified.
		var data = new FakeFileSystem();
		var saving = make([new FileSystemSource(data, true), new FileSystemSource(files)]);
		function pumpSaving()
			for (_ in 0...10) {
				data.poll();
				files.poll();
				saving.poll();
			}
		var seen = [];
		saving.watch("./saves/../progress.json", bytes -> seen.push(bytes.toString()));
		var written = false;
		saving.write("progress.json", text("level 3"), () -> written = true);
		check(!written, "a write calls back later");
		pumpSaving();
		check(written && data.files.get("progress.json").toString() == "level 3" && seen.join(",") == "level 3",
			"written to the writable source, and a watch of the same location notified");
		failure = null;
		local.write("progress.json", text("x"), () -> throw "written to a read-only source", m -> failure = m);
		pumpLocal();
		check(failure == "progress.json: not under any writable asset source's root", "without a writable source: " + failure);
		saving.write("../progress.json", text("x"), () -> throw "written outside", m -> failure = m);
		pumpSaving();
		check(failure == "Invalid file path: ../progress.json is outside every asset source's root", "a write outside every root");
		saving.list("", n -> names = n.join(","));
		pumpSaving();
		check(names == "custom/,levels/,progress.json", "every root listed: " + names);

		// A server: a URL and a path from the server's root read from it, its copy listed once the read completes.
		http.routes.set(base + "levels/a.txt", {status: 200, body: text("served a")});
		var served = make([new FileSystemSource(files), server(base, new RevalidateCache(cache))]);
		var copies = null;
		served.read(base + "levels/../levels/a.txt", bytes -> {
			got = bytes.toString();
			served.listCache("levels", c -> copies = [for (copy in c) copy.path + " " + copy.url].join(","));
		});
		pump();
		check(got == "served a"
			&& copies == 'levels/a.txt ${base}levels/a.txt', "a URL read from its server, and its copy listed: " + copies);
		got = null;
		served.read("/game/levels/a.txt", bytes -> got = bytes.toString());
		pump();
		check(got == "served a", "a path from the server's root under its URL: read from it");
		missed = false;
		served.read("https://elsewhere.example/levels/a.txt", _ -> throw "read from another server", () -> missed = true);
		pump();
		check(missed, "another server's URL: missing");
		served.list("levels", n -> names = n.join(","));
		for (_ in 0...5) {
			files.poll();
			pump();
		}
		check(names == "1.json", "a list omits a server's files");
		var held = make([server(base, new MemoryCache())]);
		load(held, "levels/a.txt");
		held.listCache("", c -> copies = [for (copy in c) copy.path].join(","));
		pump();
		check(copies == "levels/a.txt", "a memory cache's copies listed");

		// Two servers' caches over one file system: every copy listed and allGone without a server source.
		var both = new FakeFileSystem(), mods = "https://mods.example/";
		function pumpBoth()
			for (_ in 0...4) {
				both.poll();
				pump();
			}
		http.routes.set(mods + "levels/a.txt", {status: 200, body: text("modded a")});
		http.routes.set(mods + "skins/hat.png", {status: 200, body: text("hat")});
		var modded = make([server(mods, new RevalidateCache(both))]);
		var plain = make([server(base, new RevalidateCache(both))]);
		modded.read("levels/a.txt", _ -> {});
		modded.read("skins/hat.png", _ -> {});
		plain.read("levels/a.txt", _ -> {});
		pumpBoth();
		var everything = new StoredCopies(both), all = null;
		function listAll(directory:String):String {
			all = null;
			everything.listCopies(directory, c -> all = [for (copy in c) copy.path + " " + copy.url].join(","), m -> throw m);
			check(all == null, "the copies listed later, not during the call");
			pumpBoth();
			return all;
		}
		check(listAll("") == 'levels/a.txt ${base}levels/a.txt,levels/a.txt ${mods}levels/a.txt,skins/hat.png ${mods}skins/hat.png',
			"every server's copies listed with their URLs, by path then URL: " + all);
		check(listAll("skins") == 'skins/hat.png ${mods}skins/hat.png', "a directory's copies: " + all);
		check(listAll("nowhere") == "", "a directory that isn't on any server: an empty list");
		both.files.remove('${dir(mods)}/url');
		check(listAll("skins") == "skins/hat.png skins/hat.png", "a server whose URL isn't recorded: its copy's path alone: " + all);
		var allGone = false;
		everything.clearCopies(() -> allGone = true, m -> throw m);
		pumpBoth();
		check(allGone && Lambda.count(both.files) == 0 && listAll("") == "", "every server's copies and records deleted");
		var again:Null<String> = null;
		modded.read("skins/hat.png", bytes -> again = bytes.toString());
		pumpBoth();
		check(again == "hat", "a deleted copy downloaded again: " + again);
		check(listAll("") == 'skins/hat.png ${mods}skins/hat.png', "its server's URL recorded again with it: " + all);

		// The sources set: a call in flight served by the sources it was issued over, a call after it by the new ones.
		var earlier = new FakeFileSystem(), later = new FakeFileSystem();
		earlier.files.set("a.txt", text("earlier"));
		later.files.set("a.txt", text("later"));
		function pumpSet()
			for (_ in 0...4) {
				earlier.poll();
				later.poll();
				pumpBoth();
			}
		var switched = make([new FileSystemSource(earlier)]),
			inFlight:Null<String> = null;
		switched.read("a.txt", bytes -> inFlight = bytes.toString());
		switched.setSources([new FileSystemSource(later)]);
		pumpSet();
		check(inFlight == "earlier", "a read in flight as the sources are set: served by the sources it was issued over: " + inFlight);
		var afterSet:Null<String> = null;
		switched.read("a.txt", bytes -> afterSet = bytes.toString());
		pumpSet();
		check(afterSet == "later", "a read after the sources are set: served by the new ones: " + afterSet);
		#if !js
		// Natively, a download located before the sources are set is still read to its end.
		http.routes.set(mods + "tune.ogg", {status: 200, headers: ["last-modified" => "Fri, 30 Oct 2026 10:00:00 GMT"], body: Bytes.alloc(100000)});
		var streaming = make([server(mods, new RevalidateCache(both))]),
			tune:GrowingSource = null;
		streaming.locate("tune.ogg", (s, _) -> tune = growing(s));
		for (_ in 0...3)
			both.poll();
		http.poll();
		streaming.setSources([]);
		check(tune != null && streaming.tailOf(tune) != null, "a download located before the sources are set: its end still read");
		pumpBoth();
		#end

		#if js
		// In a page at https://example.com/game/, a source at "": a URL, a path from the server's root and a name each reach one watch.
		js.Syntax.code("globalThis.location = {href: 'https://example.com/game/index.html?seed=1'}");
		var inPage = make([server("", new MemoryCache())]);
		js.Syntax.code("delete globalThis.location");
		http.routes.set("levels/2.json", {status: 200, body: text("level 2")});
		var levels = [];
		inPage.watch("levels/2.json", bytes -> levels.push(bytes.toString()));
		for (path in ["https://example.com/game/levels/2.json", "/game/levels/2.json", "levels/2.json"])
			inPage.notifyChanged(path);
		pump();
		check(levels.length == 3, "in a page, a URL, a path from the server's root and a name reach a watch: " + levels.length);
		inPage.listCache("", c -> copies = [for (copy in c) copy.url].join(","));
		pump();
		check(copies == "https://example.com/game/levels/2.json", "its copies listed by their URLs: " + copies);
		#end

		// Watches matched by the location a source resolves the path to.
		var heard = [];
		local.watch("levels/../custom/1.json", bytes -> heard.push(bytes.toString()));
		files.files.set("custom/1.json", text("custom 2"));
		local.notifyChanged("custom/1.json");
		pumpLocal();
		check(heard.join(",") == "custom 2", "a change of custom/1.json reaches a watch of levels/../custom/1.json");
	}

	#if !js
	// A stream not stored yet, natively: its last 64 KiB downloaded first, then the rest, each byte once, stored whole; a server that
	// ignores the range sends it whole; a small file arrives whole in the first response; a file changed between the two fails the
	// download.
	static function ranged(base:String):Void {
		var assets = make([server(base, new RevalidateCache(cache))]);
		var body = Bytes.alloc(100000);
		for (i in 0...body.length)
			body.set(i, i * 7 & 255);
		http.routes.set(base + "long.ogg", {status: 200, headers: ["last-modified" => "Fri, 30 Oct 2026 10:00:00 GMT"], body: body});
		var source:GrowingSource = null, released:Void->Void = null;
		var before = http.requests.length, sent = http.bytesSent;
		assets.locate("long.ogg", (s, release) -> {
			source = growing(s);
			released = release;
		});
		for (_ in 0...3)
			cache.poll();
		http.poll();
		check(source != null && source.total == body.length && source.received == 0, "located once its end has arrived, the whole file's size");
		var tail = assets.tailOf(source);
		check(tail != null
			&& tail.length == 65536
			&& tail.compare(body.sub(body.length - 65536, 65536)) == 0, "its last 64 KiB retained for its length");
		http.poll();
		check(source.done && source.bytes.compare(body) == 0, "the rest appended, and its end after it: one download");
		var asked = http.requests.slice(before);
		check(asked.length == 2
			&& asked[0].headers.get("Range") == "bytes=-65536"
			&& asked[1].headers.get("Range") == 'bytes=0-${body.length - 65537}'
			&& asked[1].headers.get("If-Range") == "Fri, 30 Oct 2026 10:00:00 GMT",
			"two ranges requested, the second while the file is unchanged");
		check(http.bytesSent - sent == body.length, "each byte downloaded once");
		pump();
		check(cache.files.get('${dir(base)}/files/long.ogg').compare(body) == 0 && record(base, "long.ogg").size == body.length,
			"stored whole, with its record");
		released();
		check(assets.tailOf(source) == null, "released: its end discarded");

		http.routes.set(base + "whole.ogg", {status: 200, body: body, ignoresRange: true});
		before = http.requests.length;
		source = null;
		assets.locate("whole.ogg", (s, _) -> source = growing(s));
		pump();
		check(http.requests.length == before + 1 && source.done && source.bytes.compare(body) == 0 && assets.tailOf(source) == null,
			"a server ignoring the range: the whole file at once, as one download");
		check(cache.files.get('${dir(base)}/files/whole.ogg').compare(body) == 0, "and stored");

		http.routes.set(base + "short.ogg", {status: 200, body: text("short")});
		before = http.requests.length;
		source = null;
		assets.locate("short.ogg", (s, _) -> source = growing(s));
		pump();
		check(http.requests.length == before + 1 && source.done && source.bytes.toString() == "short", "a file under 64 KiB: whole in the first response");

		var version = 1;
		http.routes.set(base + "moving.ogg", {
			status: 0,
			respond: _ -> {
				var r:FakeHttp.FakeResponse = {status: 200, headers: ["etag" => '"v$version"'], body: body};
				version++;
				r;
			}
		});
		source = null;
		assets.locate("moving.ogg", (s, _) -> source = growing(s));
		pump();
		check(source != null && source.failure != null && !stored(base, "moving.ogg"), "a file changed between its two parts: the download fails, not stored");

		var memory = make([server("https://memory.example/", new MemoryCache())]);
		http.routes.set("https://memory.example/m.ogg", {status: 200, body: body});
		source = null;
		memory.locate("m.ogg", (s, _) -> source = growing(s));
		pump();
		check(source != null && source.done && source.bytes.compare(body) == 0, "MemoryCache: a stream played as it downloads");

		var missing = null;
		assets.locate("absent.ogg", (_, _) -> {}, m -> missing = m);
		pump();
		check(missing != null
			&& missing.indexOf("file not found in any of the asset sources") >= 0, "a file the server doesn't have: missing");
	}

	static function growing(source:helix.platform.StreamSource):Null<GrowingSource>
		return switch source {
			case Downloading(s): s;
			case _: null;
		}
	#end

	static function local(source:Null<helix.platform.StreamSource>):Null<String>
		return switch source {
			case Local(location): location;
			case _: null;
		}

	// The cache directory's name for a URL, as Assets generates it: FNV-1a and djb2, 32 bits each.
	static function nameOf(url:String):String {
		var fnv = 0x811c9dc5, djb = 5381;
		for (i in 0...url.length) {
			var c = StringTools.fastCodeAt(url, i);
			fnv = ((fnv ^ c) << 24) + (fnv ^ c) * 403 | 0;
			djb = (djb << 5) + djb + c | 0;
		}
		return StringTools.hex(fnv, 8) + StringTools.hex(djb, 8);
	}

	static function dir(url:String):String
		return "server-" + nameOf(url);
}
