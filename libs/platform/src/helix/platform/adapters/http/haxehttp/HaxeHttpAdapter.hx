package helix.platform.adapters.http.haxehttp;

import haxe.io.Bytes;
import helix.platform.IHttp;
import helix.platform.adapters.shared.Mailbox;
import sys.thread.Thread;

/** Represents a response's body arriving on a worker thread, each part passed to the main thread; it stops the transfer, by throwing,
	once aborted. */
private class Parts extends haxe.io.Output {
	var transfer:Transfer;

	/** Creates the output, writing into `transfer`. */
	public function new(transfer:Transfer)
		this.transfer = transfer;

	public override function writeByte(value:Int):Void {
		var b = Bytes.alloc(1);
		b.set(0, value);
		writeBytes(b, 0, 1);
	}

	public override function writeBytes(bytes:Bytes, pos:Int, len:Int):Int {
		if (transfer.aborted)
			throw "Aborted";
		var part = bytes.sub(pos, len);
		transfer.mailbox.post(() -> if (!transfer.aborted) transfer.body(part));
		return len;
	}
}

/** Waits for a socket's connection, begun without blocking, then sets the socket to blocking; for `Connecting` and `ConnectingSsl`. */
@:allow(helix.platform.adapters.http.haxehttp)
private class Connection {
	/** Waits up to `timeout` seconds for `socket`'s connection, throwing why when it doesn't arrive or is refused. */
	static function await(socket:sys.net.Socket, timeout:Float):Void {
		var ready = sys.net.Socket.select([], [socket], [socket], timeout);
		if (ready.write.length == 0 && ready.others.length == 0)
			throw Request.silence(timeout);
		// A connection refused is ready too, without a peer.
		if (socket.peer() == null)
			throw "The connection was refused";
		socket.setBlocking(true);
	}
}

/** Represents a socket whose connect stops after its timeout. hxcpp's connect ignores a socket's timeout and waits as long as the
	system does (minutes, on Linux), so this one connects without blocking and waits for the connection itself. */
private class Connecting extends sys.net.Socket {
	var timeout:Float;

	/** Creates the socket, its connect and each read and write stopping after `timeout` seconds. */
	public function new(timeout:Float) {
		super();
		this.timeout = timeout;
		setTimeout(timeout);
	}

	public override function connect(host:sys.net.Host, port:Int):Void {
		setBlocking(false);
		// A connection begun but not yet established doesn't throw anything.
		super.connect(host, port);
		Connection.await(this, timeout);
	}
}

/** Represents an https socket whose connect stops after its timeout, as `Connecting`'s does; then it sets up its handshake as
	`sys.ssl.Socket`'s own connect does. */
private class ConnectingSsl extends sys.ssl.Socket {
	var timeout:Float;

	/** Creates the socket, its connect, its handshake and each read and write stopping after `timeout` seconds. */
	public function new(timeout:Float) {
		super();
		this.timeout = timeout;
		setTimeout(timeout);
	}

	public override function connect(host:sys.net.Host, port:Int):Void {
		setBlocking(false);
		try
			cpp.NativeSocket.socket_connect(__s, host.ip, port)
		catch (e:String)
			if (e != "Blocking")
				throw "The connection was refused";
		Connection.await(this, timeout);
		conf = buildSSLConfig(false);
		ssl = cpp.NativeSsl.ssl_new(conf);
		handshakeDone = false;
		cpp.NativeSsl.ssl_set_socket(ssl, __s);
		if (hostname == null)
			hostname = host.host;
		if (hostname != null)
			cpp.NativeSsl.ssl_set_hostname(ssl, hostname);
		handshake();
	}
}

/** Represents a socket's input whose reads fail for the idle timeout when they end once it has passed, on every system. A read the
	socket's timeout ends is reported by hxcpp as Blocked on Linux and macOS, but as the connection closed on Windows: hxcpp's socket
	code treats only WSAEWOULDBLOCK as blocking, and Windows ends the wait with WSAETIMEDOUT. So a read that fails, however it's
	reported, after waiting the timeout (less a twentieth of a second, for the system's timer) fails as silence. */
private class Idle extends haxe.io.Input {
	var input:haxe.io.Input;
	var timeout:Float;

	/** Creates the input, reading from `input`, a socket's input whose reads stop after `timeout` seconds. */
	public function new(input:haxe.io.Input, timeout:Float) {
		this.input = input;
		this.timeout = timeout;
	}

	public override function readByte():Int {
		var start = haxe.Timer.stamp();
		return try input.readByte() catch (e:Dynamic) throw why(e, start);
	}

	public override function readBytes(buf:Bytes, pos:Int, len:Int):Int {
		var start = haxe.Timer.stamp();
		return try input.readBytes(buf, pos, len) catch (e:Dynamic) throw why(e, start);
	}

	// Returns what a read begun at `start` that failed with `e` throws: the silence, when it was blocked or waited the timeout; else `e`.
	function why(e:Dynamic, start:Float):Dynamic
		return e == haxe.io.Error.Blocked
			|| haxe.Timer.stamp() - start >= timeout - Math.min(0.05, timeout / 2) ? Request.silence(timeout) : e;
}

/** Represents one request over `sys.Http`, reading the response itself.

	`sys.Http` retries a read that detects the connection closed while it reads the head, so a server that closes before a whole head
	would spin its thread forever; here that throws, and the transfer fails. An HTTP error status isn't thrown: it's a response. */
@:allow(helix.platform.adapters.http.haxehttp)
private class Request extends sys.Http {
	// The most bytes a response's head may have.
	static inline final HEAD_LIMIT = 65536;

	// How long each read may wait, in seconds.
	var timeout:Float;

	/** Creates the request for `url`, each read of its response stopping after `timeout` seconds. */
	public function new(url:String, timeout:Float) {
		super(url);
		this.timeout = timeout;
	}

	/** Returns why a request failed that didn't receive anything for `timeout` seconds. */
	static function silence(timeout:Float):String
		return 'The server didn\'t send anything for $timeout ${timeout == 1 ? "second" : "seconds"}';

	/** Returns the socket for `url`'s scheme, its connect and each read and write stopping after `timeout` seconds. */
	static function socketFor(url:String, timeout:Float):sys.net.Socket
		return StringTools.startsWith(url, "https://") ? new ConnectingSsl(timeout) : new Connecting(timeout);

	override function readHttpResponse(api:haxe.io.Output, sock:sys.net.Socket):Void {
		var input = new Idle(sock.input, timeout), head = new haxe.io.BytesBuffer(), last = 0;
		// The head ends at a blank line: its last four bytes CR LF CR LF, or a bare LF LF.
		while (last != 0x0d0a0d0a && (last & 0xffff) != 0x0a0a) {
			var byte = try input.readByte() catch (e:haxe.io.Eof) throw "The connection closed before the response's head was complete";
			head.addByte(byte);
			last = (last << 8) | byte;
			if (head.length > HEAD_LIMIT)
				throw "The response's head is longer than " + HEAD_LIMIT + " bytes";
		}
		var lines = [for (line in head.getBytes().toString().split("\n")) StringTools.rtrim(line)];
		var words = lines.shift().split(" "), status = Std.parseInt(words[1]);
		if (!StringTools.startsWith(words[0], "HTTP/") || status == null || status < 100 || status > 999)
			throw "The response doesn't start with an HTTP status line";
		responseHeaders = new haxe.ds.StringMap();
		var size:Null<Int> = null, chunked = false;
		for (line in lines) {
			var colon = line.indexOf(":");
			if (colon <= 0)
				continue;
			var name = line.substr(0, colon).toLowerCase(),
				value = StringTools.trim(line.substr(colon + 1));
			// A header sent more than once is one header, its values in order.
			responseHeaders.set(name, responseHeaders.exists(name) ? responseHeaders.get(name) + ", " + value : value);
			switch name {
				case "content-length":
					size = Std.parseInt(value);
				case "transfer-encoding":
					chunked = value.toLowerCase() == "chunked";
			}
		}
		onStatus(status);

		var buffer = Bytes.alloc(1024);
		if (chunked) {
			chunk_size = null;
			chunk_buf = null;
			var pattern = ~/^([0-9A-Fa-f]+)[ ]*\r\n/m;
			try {
				while (readChunk(pattern, api, buffer, input.readBytes(buffer, 0, buffer.length))) {}
			} catch (e:haxe.io.Eof) {
				throw "The connection closed before the last chunk";
			}
			if (chunk_size != null || chunk_buf != null)
				throw "Invalid chunk";
		} else if (size == null) {
			// Without a length, the body ends when the connection closes.
			try {
				while (true)
					api.writeBytes(buffer, 0, input.readBytes(buffer, 0, buffer.length));
			} catch (e:haxe.io.Eof) {}
		} else {
			try {
				while (size > 0) {
					var len = input.readBytes(buffer, 0, size < buffer.length ? size : buffer.length);
					api.writeBytes(buffer, 0, len);
					size -= len;
				}
			} catch (e:haxe.io.Eof) {
				throw "The connection closed before the body's Content-Length";
			}
		}
		api.close();
	}
}

/** Represents one GET on its worker thread, with its callbacks, called on the main thread through the mailbox. */
@:allow(helix.platform.adapters.http.haxehttp)
private class Transfer {
	/** The adapter's mailbox. */
	var mailbox:Mailbox;

	/** Whether the transfer was aborted, set on the main thread; the worker stops at its next write, and the transfer doesn't deliver
		anything more. */
	var aborted = false;

	/** The response's head, delivered once. */
	var head:(Int, Map<String, String>) -> Void;

	/** Each part of the body. */
	var body:Bytes->Void;

	/** Called when the body is all here. */
	var done:Void->Void;

	/** Receives why the transfer failed. */
	var failed:String->Void;

	/** Creates a transfer with its callbacks. */
	public function new(mailbox:Mailbox, head:(Int, Map<String, String>) -> Void, body:Bytes->Void, done:Void->Void, failed:String->Void) {
		this.mailbox = mailbox;
		this.head = head;
		this.body = body;
		this.done = done;
		this.failed = failed;
	}
}

/** Provides `IHttp` natively over `sys.Http`, on a worker thread for each transfer.

	It fetches http and https URLs only, failing others; `noCache` doesn't have a cache to bypass; an abort stops a transfer at its next
	part of the body, not while it connects. The idle timeout applies to each wait on the connection: its connect, each read and each
	write. Looking up the server's name isn't timed; the system's resolver times out on its own. */
class HaxeHttpAdapter implements IHttp {
	// How long a request may wait without receiving anything, in seconds, when it isn't provided: IHttp.get's default.
	static inline final IDLE_TIMEOUT = 30.;

	var mailbox = new Mailbox();
	var transfers:Array<Transfer> = [];

	/** Creates the adapter. */
	public function new() {}

	public function get(url:String, noCache:Bool, headers:Map<String, String>, head:(status:Int, headers:Map<String, String>) -> Void, body:Bytes->Void,
			done:Void->Void, failed:String->Void, ?idleTimeout:Float):Void->Void {
		var timeout = idleTimeout == null ? IDLE_TIMEOUT : Math.min(Math.max(idleTimeout, 0.001), 86400),
			http = new Request(url, timeout),
			transfer = new Transfer(mailbox, head, body, done, failed);
		for (name => value in headers)
			http.setHeader(name, value);
		transfers.push(transfer);
		function finish(error:Null<String>):Void
			mailbox.post(() -> {
				transfers.remove(transfer);
				if (transfer.aborted)
					return;
				if (error == null)
					transfer.done();
				else
					transfer.failed(error);
			});
		if (!(StringTools.startsWith(url, "http://") || StringTools.startsWith(url, "https://")))
			finish("Only http and https URLs are fetched natively");
		else
			Thread.create(() -> {
				var error:Null<String> = null, headed = false;
				// Request reads the whole head, its headers in responseHeaders, before it reports the status.
				http.onStatus = status -> {
					headed = true;
					var names:Map<String, String> = [for (name => value in http.responseHeaders) name => value];
					mailbox.post(() -> if (!transfer.aborted) transfer.head(status, names));
				};
				// A socket's timeout is reported as Blocked; a connection refused or broken, as EOF.
				http.onError = value -> error = switch value {
					case "Blocked": Request.silence(timeout);
					case "EOF": "The connection was refused or lost";
					case _: value;
				};
				try {
					http.customRequest(false, new Parts(transfer), Request.socketFor(url, timeout));
					finish(error != null ? error : headed ? null : "The server didn't send an HTTP response");
				} catch (e:Dynamic) {
					finish(Std.string(e));
				}
			});
		return () -> transfer.aborted = true;
	}

	public function poll():Void
		mailbox.deliver();

	public function dispose():Void
		for (t in transfers)
			t.aborted = true;
}
