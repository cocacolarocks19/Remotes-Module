--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("Remotes"))

Remotes.server.register({
	events = { "BuyItem", "PurchaseResult", "Announcement" },
	unreliable = { "HitMarker" },
	functions = { "AddNumbers" },
})

-- 1. Reliable RemoteEvent with cooldown + argument validators
Remotes.server.onFire("BuyItem", function(player: Player, itemId: string, amount: number)
	print(`[Server Test] {player.Name} bought {amount}x "{itemId}"`)
	Remotes.server.fire("PurchaseResult", player, true, `Bought {amount}x {itemId}`)
end, {
	cooldown = 0.5,
	validators = {
		Remotes.types.isString,
		Remotes.types.isNumber,
	},
})

-- 2. UnreliableRemoteEvent for fast, non-critical updates (e.g., hit markers / effects)
Remotes.server.onUnreliableFire("HitMarker", function(player: Player, hitPos: Vector3)
	-- Broadcast unreliable effect back to all clients
	Remotes.server.fireUnreliable("HitMarker", nil, player.Name, hitPos)
end, {
	cooldown = 0.05,
})

-- 3. RemoteFunction returning (success, resultOrError) on the client
Remotes.server.onInvoke("AddNumbers", function(player: Player, a: number, b: number): number
	print(`[Server Test] "AddNumbers" invoked by {player.Name} with {a} + {b}`)
	return a + b
end, {
	validators = {
		Remotes.types.isNumber,
		Remotes.types.isNumber,
	},
})

Players.PlayerAdded:Connect(function(player: Player)
	task.wait(1)
	Remotes.server.fire("Announcement", nil, `{player.Name} joined the test server.`)
end)
