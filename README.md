Remotes
A lightweight, strict-typed Roblox Luau remotes wrapper for RemoteEvent, UnreliableRemoteEvent, and RemoteFunction communication between the server and client.

Features
Single shared module for both server and client scripts (ReplicatedStorage)

Reliable & unreliable events (RemoteEvent and UnreliableRemoteEvent)

Safe RemoteFunction invokes with pcall error catching and configurable timeouts

Upfront server registration (Remotes.server.register) to pre-create instances and avoid client load-order timeouts

Server guardrails with per-player cooldowns (cooldown), positional argument validators (validators), and automatic Players.PlayerRemoving cooldown cleanup

Strict Luau typing (--!strict) with exported types (TypeValidator, ServerHandlerOptions, RemoteDefinitions)

Installation
Roblox Studio (Manual)
Create a ModuleScript inside ReplicatedStorage and name it Remotes.

Paste the Remotes module code into it.

Require it from server scripts (Script in ServerScriptService) and client scripts (LocalScript in StarterPlayerScripts):

Lua
--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage:WaitForChild("Remotes"))
Rojo
Place the module file in your ReplicatedStorage tree (for example src/shared/Remotes.luau) and sync into Studio via Rojo.

Usage Examples
1. Pre-Register Remotes on the Server
Call Remotes.server.register early on the server so RemoteEvent, UnreliableRemoteEvent, and RemoteFunction instances exist in ReplicatedStorage.__Remotes before clients connect:

Lua
--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage:WaitForChild("Remotes"))

Remotes.server.register({
	events = { "BuyItem", "PurchaseResult", "Announcement" },
	unreliable = { "HitMarker" },
	functions = { "AddNumbers" },
})
2. Reliable Events with Cooldown & Validators (Server -> Client & Client -> Server)
Lua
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
Lua
--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage:WaitForChild("Remotes"))

Remotes.client.onFire("PurchaseResult", function(ok: boolean, message: string)
	print("Purchase:", ok, message)
end)

Remotes.client.fire("BuyItem", "Sword", 1)
3. Unreliable Events (High-Frequency / Cosmetic Updates)
Use fireUnreliable and onUnreliableFire for non-critical updates (such as hit markers or visual effects) where dropped packets are acceptable:

Lua
-- Client sends hit position
Remotes.client.fireUnreliable("HitMarker", Vector3.new(10, 5, -3))

-- Server echoes to all clients
Remotes.server.onUnreliableFire("HitMarker", function(player: Player, hitPos: Vector3)
	Remotes.server.fireUnreliable("HitMarker", nil, player.Name, hitPos)
end, {
	cooldown = 0.05,
})
4. Safe RemoteFunction Invoke (Client -> Server)
Remotes.client.invoke returns (success: boolean, resultOrError: any) instead of throwing or hanging indefinitely:

Lua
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
API Reference
Exported Types
TypeValidator: (value: any) -> boolean

ServerHandlerOptions: { cooldown: number?, validators: { TypeValidator }? }

RemoteDefinitions: { events: { string }?, unreliable: { string }?, functions: { string }? }

Remotes.types
isString(v: any): boolean — true if type(v) == "string"

isNumber(v: any): boolean — true if finite number (excludes NaN and math.huge)

isBoolean(v: any): boolean — true if type(v) == "boolean"

isTable(v: any): boolean — true if type(v) == "table"

Remotes.server (Server Only)
register(definitions: RemoteDefinitions) — Pre-creates reliable events, unreliable events, and remote functions under ReplicatedStorage.__Remotes.

getRemote(remoteName: string): RemoteEvent? — Gets or creates a RemoteEvent.

fire(remoteName: string, player: Player?, ...: any) — Fires to player if provided, or FireAllClients when player is nil.

onFire(remoteName: string, callback: (player: Player, ...any) -> (), options: ServerHandlerOptions?): RBXScriptConnection? — Connects an OnServerEvent listener with optional cooldown and argument validators.

getUnreliableRemote(remoteName: string): UnreliableRemoteEvent? — Gets or creates an UnreliableRemoteEvent.

fireUnreliable(remoteName: string, player: Player?, ...: any) — Fires an UnreliableRemoteEvent to one player or all players.

onUnreliableFire(remoteName: string, callback: (player: Player, ...any) -> (), options: ServerHandlerOptions?): RBXScriptConnection? — Connects an unreliable OnServerEvent listener with optional cooldown and validators.

getFunction(remoteName: string): RemoteFunction? — Gets or creates a RemoteFunction.

onInvoke(remoteName: string, callback: (player: Player, ...any) -> ...any, options: ServerHandlerOptions?) — Sets OnServerInvoke with optional cooldown and argument validators (returns nil when rejected).

Remotes.client (Client Only)
getRemote(remoteName: string): RemoteEvent? — Waits for and returns a RemoteEvent.

fire(remoteName: string, ...: any) — Calls FireServer(...).

onFire(remoteName: string, callback: (...any) -> ()): RBXScriptConnection? — Connects OnClientEvent.

getUnreliableRemote(remoteName: string): UnreliableRemoteEvent? — Waits for and returns an UnreliableRemoteEvent.

fireUnreliable(remoteName: string, ...: any) — Calls FireServer(...) on an UnreliableRemoteEvent.

onUnreliableFire(remoteName: string, callback: (...any) -> ()): RBXScriptConnection? — Connects OnClientEvent on an UnreliableRemoteEvent.

getFunction(remoteName: string): RemoteFunction? — Waits for and returns a RemoteFunction.

invoke(remoteName: string, timeout: number?, ...: any): (boolean, any) — Invokes RemoteFunction inside pcall with a timeout (defaults to 10 seconds) and returns (success, resultOrError).
