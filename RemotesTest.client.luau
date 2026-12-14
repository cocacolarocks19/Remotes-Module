--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("Remotes"))

Remotes.client.onFire("PurchaseResult", function(ok: boolean, message: string)
	print(`[Client Test] PurchaseResult -> ok={tostring(ok)}, msg="{message}"`)
end)

Remotes.client.onFire("Announcement", function(text: string)
	print(`[Client Test] Announcement: {text}`)
end)

Remotes.client.onUnreliableFire("HitMarker", function(shooterName: string, hitPos: Vector3)
	print(`[Client Test] Unreliable HitMarker from {shooterName} at {tostring(hitPos)}`)
end)

task.spawn(function()
	task.wait(2)

	-- Test A: Valid BuyItem + immediate spam (second call should be ignored by 0.5s cooldown)
	print("[Client Test] Firing valid BuyItem...")
	Remotes.client.fire("BuyItem", "Sword", 1)
	Remotes.client.fire("BuyItem", "Sword", 2) -- Should be skipped by cooldown

	-- Test B: Invalid types (should warn on server and be rejected by validator)
	task.wait(0.75)
	print("[Client Test] Firing invalid BuyItem types...")
	Remotes.client.fire("BuyItem", 999, "not-a-number")

	-- Test C: UnreliableRemoteEvent
	print("[Client Test] Firing unreliable HitMarker...")
	Remotes.client.fireUnreliable("HitMarker", Vector3.new(10, 5, -3))

	-- Test D: Safe invoke with timeout
	print("[Client Test] Invoking AddNumbers...")
	local ok, sum = Remotes.client.invoke("AddNumbers", 5, 5, 7)
	if ok then
		print(`[Client Test] AddNumbers returned: {sum}`)
	else
		warn(`[Client Test] AddNumbers failed: {sum}`)
	end
end)
