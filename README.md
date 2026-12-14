# Remotes

A lightweight, strict-typed Roblox Luau remotes wrapper for `RemoteEvent`, `UnreliableRemoteEvent`, and `RemoteFunction` communication between the server and client.

## Features

* **Single shared module:** Works across both server and client scripts from `ReplicatedStorage`.
* **Reliable & unreliable events:** Supports both `RemoteEvent` and `UnreliableRemoteEvent`.
* **Safe `RemoteFunction` invokes:** Wraps calls in `pcall` with configurable timeouts so threads do not hang or crash unexpectedly.
* **Upfront server registration:** Pre-creates remotes via `Remotes.server.register` to prevent client load-order timeouts.
* **Server guardrails:** Includes per-player cooldowns (`cooldown`), positional argument validators (`validators`), and automatic cleanup on `Players.PlayerRemoving`.
* **Strict Luau typing:** Built for `--!strict` mode with exported `TypeValidator`, `ServerHandlerOptions`, and `RemoteDefinitions` types.

## Installation

### Roblox Studio (Manual)
1. Create a `ModuleScript` inside `ReplicatedStorage` and name it `Remotes`.
2. Paste the `Remotes` module code into it.
3. Require it from server scripts (`Script` in `ServerScriptService`) and client scripts (`LocalScript` in `StarterPlayerScripts`):

```lua
--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage:WaitForChild("Remotes"))
```

### Rojo
Place the module file in your `ReplicatedStorage` tree (for example `src/shared/Remotes.luau`) and sync into Studio via Rojo.

## Usage Examples

### 1. Pre-Register Remotes on the Server
Call `Remotes.server.register` early on the server so `RemoteEvent`, `UnreliableRemoteEvent`, and `RemoteFunction` instances exist in `ReplicatedStorage.__Remotes` before clients connect:

```lua
--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage:WaitForChild("Remotes"))

Remotes.server.register({
	events = { "BuyItem", "PurchaseResult", "Announcement" },
	unreliable = { "HitMarker" },
	functions = { "AddNumbers" },
})
```

### 2. Reliable Events with Cooldown & Validators
```lua
--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage:WaitForChild("Remotes"))

Remotes.server.onFire("BuyItem", function(player: Player, itemId: string, amount: number)
	if amount <= 0 then
		return
	end
	Remotes.server.fire("PurchaseResult", player, true, `Bought {amount}x {itemId}`)
end, {
	cooldown = 0.5,
	validators = {
		Remotes.types.isString,
		Remotes.types.isNumber,
	},
})
```

```lua
--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage:WaitForChild("Remotes"))

Remotes.client.onFire("PurchaseResult", function(ok: boolean, message: string)
	print("Purchase:", ok, message)
end)

Remotes.client.fire("BuyItem", "Sword", 1)
```

### 3. Unreliable Events (High-Frequency / Cosmetic Updates)
Use `fireUnreliable` and `onUnreliableFire` for non-critical updates (such as hit markers or visual effects) where dropped packets are acceptable:

```lua
-- Client sends hit position
Remotes.client.fireUnreliable("HitMarker", Vector3.new(10, 5, -3))

-- Server echoes to all clients
Remotes.server.onUnreliableFire("HitMarker", function(player: Player, hitPos: Vector3)
	Remotes.server.fireUnreliable("HitMarker", nil, player.Name, hitPos)
end, {
	cooldown = 0.05,
})
```

### 4. Safe `RemoteFunction` Invoke
`Remotes.client.invoke` returns `(success: boolean, resultOrError: any)` instead of throwing or hanging indefinitely:

```lua
-- Server handler
Remotes.server.onInvoke("AddNumbers", function(player: Player, a: number, b: number): number
	return a + b
end, {
	validators = {
		Remotes.types.isNumber,
		Remotes.types.isNumber,
	},
})

-- Client call: remoteName, timeoutSeconds, ...args
local ok, sum = Remotes.client.invoke("AddNumbers", 5, 5, 7)
if ok then
	print("Sum:", sum) -- 12
else
	warn("Invoke failed:", sum)
end
```

## API Reference

### Exported Types
* `TypeValidator`: `(value: any) -> boolean`
* `ServerHandlerOptions`: `{ cooldown: number?, validators: { TypeValidator }? }`
* `RemoteDefinitions`: `{ events: { string }?, unreliable: { string }?, functions: { string }? }`

### `Remotes.types`
* `isString(v: any): boolean` — `true` if `type(v) == "string"`
* `isNumber(v: any): boolean` — `true` if finite `number` (excludes `NaN` and `math.huge`)
* `isBoolean(v: any): boolean` — `true` if `type(v) == "boolean"`
* `isTable(v: any): boolean` — `true` if `type(v) == "table"`

### `Remotes.server` (Server Only)
* `register(definitions: RemoteDefinitions)` — Pre-creates reliable events, unreliable events, and remote functions under `ReplicatedStorage.__Remotes`.
* `getRemote(remoteName: string): RemoteEvent?` — Gets or creates a `RemoteEvent`.
* `fire(remoteName: string, player: Player?, ...: any)` — Fires to `player` if provided, or `FireAllClients` when `player` is `nil`.
* `onFire(remoteName: string, callback: (player: Player, ...any) -> (), options: ServerHandlerOptions?): RBXScriptConnection?` — Connects an `OnServerEvent` listener with optional cooldown and argument validators.
* `getUnreliableRemote(remoteName: string): UnreliableRemoteEvent?` — Gets or creates an `UnreliableRemoteEvent`.
* `fireUnreliable(remoteName: string, player: Player?, ...: any)` — Fires an `UnreliableRemoteEvent` to one player or all players.
* `onUnreliableFire(remoteName: string, callback: (player: Player, ...any) -> (), options: ServerHandlerOptions?): RBXScriptConnection?` — Connects an unreliable `OnServerEvent` listener with optional cooldown and validators.
* `getFunction(remoteName: string): RemoteFunction?` — Gets or creates a `RemoteFunction`.
* `onInvoke(remoteName: string, callback: (player: Player, ...any) -> ...any, options: ServerHandlerOptions?)` — Sets `OnServerInvoke` with optional cooldown and argument validators (returns `nil` when rejected).

### `Remotes.client` (Client Only)
* `getRemote(remoteName: string): RemoteEvent?` — Waits for and returns a `RemoteEvent`.
* `fire(remoteName: string, ...: any)` — Calls `FireServer(...)`.
* `onFire(remoteName: string, callback: (...any) -> ()): RBXScriptConnection?` — Connects `OnClientEvent`.
* `getUnreliableRemote(remoteName: string): UnreliableRemoteEvent?` — Waits for and returns an `UnreliableRemoteEvent`.
* `fireUnreliable(remoteName: string, ...: any)` — Calls `FireServer(...)` on an `UnreliableRemoteEvent`.
* `onUnreliableFire(remoteName: string, callback: (...any) -> ()): RBXScriptConnection?` — Connects `OnClientEvent` on an `UnreliableRemoteEvent`.
* `getFunction(remoteName: string): RemoteFunction?` — Waits for and returns a `RemoteFunction`.
* `invoke(remoteName: string, timeout: number?, ...: any): (boolean, any)` — Invokes `RemoteFunction` inside `pcall` with a timeout (defaults to `10` seconds) and returns `(success, resultOrError)`.

## License

MIT License

Copyright (c) 2026 cocacolarocks19

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
