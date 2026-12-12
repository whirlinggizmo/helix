# IWebSocket

[Back to the library](README.md)

*interface* in [`libs/platform/src/helix/platform/IWebSocket.hx`](../src/helix/platform/IWebSocket.hx), `import helix.platform.IWebSocket;`, extends `IPollable`

Defines connections to servers over WebSocket: messages of text or bytes, each delivered whole and in the order sent, with the time it arrived.

```haxe
function open(url:String, protocols:Array<String>, opened:String -> Void, text:(message:String, arrivalTime:Float) -> Void, bytes:(buffer:haxe.io.Bytes, messageLength:Int, arrivalTime:Float) -> Void, closed:(code:Int, reason:String) -> Void, failed:String -> Void):Int
function sendText(connectionId:Int, message:String):Void
function sendBytes(connectionId:Int, buffer:haxe.io.Bytes, messageLength:Int):Void
function getOutgoingByteCount(connectionId:Int):Int
function getIncomingByteCount(connectionId:Int):Int
function close(connectionId:Int, ?code:Int = 1000, ?reason:String = ""):Void
function poll():Void
function dispose():Void
```

- `open`: Opens a connection to a server.
  - `url`: The server's URL, ws or wss, whole.
  - `protocols`: The subprotocols offered, the preferred first; empty when there aren't any.
  - `opened`: Receives the subprotocol the server chose, or empty when the server didn't choose one.
  - `text`: Receives each text message and the time it arrived, in seconds.
  - `bytes`: Receives each binary message: the buffer containing it, its size in bytes, and the time it arrived, in seconds.
  - `closed`: Receives the close's code and its reason, whichever side closed first.
  - `failed`: Receives why the connection failed: the server refused it or couldn't be reached, or the connection was lost without a close.
  - returns: The connection's id.

  The callbacks are called on the main thread, at `poll`, never during this call. `opened` is called once, when the server accepts the connection; then `text` or `bytes` for each message, in the order the server sent them; then one of `closed` or `failed`. A connection the application closes calls `closed` once the server responds to the close, or `failed` if it never does. After `failed` or `closed`, the callbacks aren't called any more, and the connection's id isn't one any longer.

  A message's time is when it arrived: recorded as the platform received it, on `ISystem.getTime`'s clock, not when `poll` delivered it, which waits for the frame.

  A binary message is lent for the call: its bytes are the first `messageLength` of a buffer the platform reuses, so an application copies what it retains, and a steady stream of messages doesn't allocate anything natively.
- `sendText`: Sends a text message, after the ones sent before it. Doesn't send anything for a connection not open yet, or closed.
  - `connectionId`: The connection.
  - `message`: The text.
- `sendBytes`: Sends a binary message, after the ones sent before it: a buffer's first bytes, copied as it is called, so an application can send from one buffer it reuses. Doesn't send anything for a connection not open yet, or closed.
  - `connectionId`: The connection.
  - `buffer`: The buffer containing the message.
  - `messageLength`: The message's length in bytes, from the buffer's start.
- `getOutgoingByteCount`: Returns how many bytes sent on a connection haven't been transmitted yet, for an application sending faster than the network transmits them; 0 for a connection not open, or closed.
  - `connectionId`: The connection.
  - returns: The bytes not yet sent.
- `getIncomingByteCount`: Returns how many bytes received on a connection the next `poll` delivers, for an application that polls late, or watches a server outpacing it; 0 for a connection not open, or closed.
  - `connectionId`: The connection.
  - returns: The bytes not yet delivered.
- `close`: Closes a connection: the messages sent before it are transmitted first, then the close. `closed` is called once the server responds.
  - `connectionId`: The connection.
  - `code`: The close's code: 1000 for a normal close, or 3000 to 4999 for an application's own.
  - `reason`: Why, at most 123 bytes as UTF-8.
- `poll`: Delivers, in order, everything that had arrived when the call began: each connection's opening, messages and close or failure. One arriving during the call waits for the next. The application calls it once a frame.
- `dispose`: Closes every connection at once, without waiting for the servers, and doesn't call anything after.
