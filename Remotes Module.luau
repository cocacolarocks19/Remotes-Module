--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local IS_SERVER = RunService:IsServer()
local FOLDER_NAME = "__Remotes"
local DEFAULT_INVOKE_TIMEOUT = 10

export type TypeValidator = (value: any) -> boolean

export type ServerHandlerOptions = {
	cooldown: number?,
	validators: { TypeValidator }?,
}

export type RemoteDefinitions = {
	events: { string }?,
	unreliable: { string }?,
	functions: { string }?,
}

local module = {}
module.server = {}
module.client = {}

local cachedFolder: Folder? = nil
local cooldowns: { [string]: { [Player]: number } } = {}

if IS_SERVER then
	Players.PlayerRemoving:Connect(function(player: Player)
		for _, perRemote in pairs(cooldowns) do
			perRemote[player] = nil
		end
	end)
end

local function getFolder(): Folder?
	if cachedFolder and cachedFolder.Parent then
		return cachedFolder
	end

	if IS_SERVER then
		local existing = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
		if existing and existing:IsA("Folder") then
			cachedFolder = existing
			return existing
		end
		local created = Instance.new("Folder")
		created.Name = FOLDER_NAME
		created.Parent = ReplicatedStorage
		cachedFolder = created
		return created
	else
		local found = ReplicatedStorage:WaitForChild(FOLDER_NAME, 15)
		if found and found:IsA("Folder") then
			cachedFolder = found
			return found
		end
		warn(`[Remotes]: Timed out waiting for folder "{FOLDER_NAME}"`)
		return nil
	end
end

local function ensureInstance(className: string, name: string): Instance?
	local folder = getFolder()
	if not folder then
		return nil
	end

	if IS_SERVER then
		local existing = folder:FindFirstChild(name)
		if existing then
			return existing
		end
		local inst = Instance.new(className :: any)
		inst.Name = name
		inst.Parent = folder
		return inst
	else
		local inst = folder:WaitForChild(name, 10)
		if not inst then
			warn(`[Remotes]: Timed out waiting for {className} "{name}"`)
			return nil
		end
		return inst
	end
end

local function checkCooldown(remoteName: string, player: Player, cooldown: number?): boolean
	if not cooldown or cooldown <= 0 then
		return true
	end

	local now = os.clock()
	local perRemote = cooldowns[remoteName]
	if not perRemote then
		perRemote = {}
		cooldowns[remoteName] = perRemote
	end

	local lastCall = perRemote[player]
	if lastCall and (now - lastCall) < cooldown then
		return false
	end

	perRemote[player] = now
	return true
end

local function validateArgs(validators: { TypeValidator }?, ...: any): boolean
	if not validators then
		return true
	end
	local args = { ... }
	for i, check in ipairs(validators) do
		if not check(args[i]) then
			return false
		end
	end
	return true
end

-- Helper type guards developers can pass into options.validators
module.types = {
	isString = function(v: any): boolean
		return type(v) == "string"
	end,
	isNumber = function(v: any): boolean
		return type(v) == "number" and v == v and math.abs(v) ~= math.huge
	end,
	isBoolean = function(v: any): boolean
		return type(v) == "boolean"
	end,
	isTable = function(v: any): boolean
		return type(v) == "table"
	end,
}

-- SERVER: Pre-create remotes on startup
function module.server.register(definitions: RemoteDefinitions)
	if not IS_SERVER then
		warn("[Remotes]: Client called server.register")
		return
	end

	if definitions.events then
		for _, name in ipairs(definitions.events) do
			module.server.getRemote(name)
		end
	end

	if definitions.unreliable then
		for _, name in ipairs(definitions.unreliable) do
			module.server.getUnreliableRemote(name)
		end
	end

	if definitions.functions then
		for _, name in ipairs(definitions.functions) do
			module.server.getFunction(name)
		end
	end
end

-- SERVER: Reliable RemoteEvent
function module.server.getRemote(remoteName: string): RemoteEvent?
	if not IS_SERVER then
		warn("[Remotes]: Client called server.getRemote")
		return nil
	end
	return ensureInstance("RemoteEvent", remoteName) :: RemoteEvent?
end

function module.server.fire(remoteName: string, player: Player?, ...: any)
	if not IS_SERVER then
		warn("[Remotes]: Client called server.fire")
		return
	end
	local remote = module.server.getRemote(remoteName)
	if not remote then
		return
	end
	if player then
		remote:FireClient(player, ...)
	else
		remote:FireAllClients(...)
	end
end

function module.server.onFire(
	remoteName: string,
	callback: (player: Player, ...any) -> (),
	options: ServerHandlerOptions?
): RBXScriptConnection?
	if not IS_SERVER then
		warn("[Remotes]: Client called server.onFire")
		return nil
	end
	local remote = module.server.getRemote(remoteName)
	if not remote then
		return nil
	end

	local cooldown = options and options.cooldown
	local validators = options and options.validators

	return remote.OnServerEvent:Connect(function(player: Player, ...: any)
		if not checkCooldown(remoteName, player, cooldown) then
			return
		end
		if not validateArgs(validators, ...) then
			warn(`[Remotes]: Invalid arguments from {player.Name} on "{remoteName}"`)
			return
		end
		callback(player, ...)
	end)
end

-- SERVER: UnreliableRemoteEvent
function module.server.getUnreliableRemote(remoteName: string): UnreliableRemoteEvent?
	if not IS_SERVER then
		warn("[Remotes]: Client called server.getUnreliableRemote")
		return nil
	end
	return ensureInstance("UnreliableRemoteEvent", remoteName) :: UnreliableRemoteEvent?
end

function module.server.fireUnreliable(remoteName: string, player: Player?, ...: any)
	if not IS_SERVER then
		warn("[Remotes]: Client called server.fireUnreliable")
		return
	end
	local remote = module.server.getUnreliableRemote(remoteName)
	if not remote then
		return
	end
	if player then
		remote:FireClient(player, ...)
	else
		remote:FireAllClients(...)
	end
end

function module.server.onUnreliableFire(
	remoteName: string,
	callback: (player: Player, ...any) -> (),
	options: ServerHandlerOptions?
): RBXScriptConnection?
	if not IS_SERVER then
		warn("[Remotes]: Client called server.onUnreliableFire")
		return nil
	end
	local remote = module.server.getUnreliableRemote(remoteName)
	if not remote then
		return nil
	end

	local cooldown = options and options.cooldown
	local validators = options and options.validators

	return remote.OnServerEvent:Connect(function(player: Player, ...: any)
		if not checkCooldown(remoteName, player, cooldown) then
			return
		end
		if not validateArgs(validators, ...) then
			return
		end
		callback(player, ...)
	end)
end

-- SERVER: RemoteFunction
function module.server.getFunction(remoteName: string): RemoteFunction?
	if not IS_SERVER then
		warn("[Remotes]: Client called server.getFunction")
		return nil
	end
	return ensureInstance("RemoteFunction", remoteName) :: RemoteFunction?
end

function module.server.onInvoke(
	remoteName: string,
	callback: (player: Player, ...any) -> ...any,
	options: ServerHandlerOptions?
)
	if not IS_SERVER then
		warn("[Remotes]: Client called server.onInvoke")
		return
	end
	local remote = module.server.getFunction(remoteName)
	if not remote then
		return
	end

	local cooldown = options and options.cooldown
	local validators = options and options.validators

	remote.OnServerInvoke = function(player: Player, ...: any): ...any
		if not checkCooldown(remoteName, player, cooldown) then
			return nil
		end
		if not validateArgs(validators, ...) then
			warn(`[Remotes]: Invalid invoke arguments from {player.Name} on "{remoteName}"`)
			return nil
		end
		return callback(player, ...)
	end
end

-- CLIENT: Reliable RemoteEvent
function module.client.getRemote(remoteName: string): RemoteEvent?
	if IS_SERVER then
		warn("[Remotes]: Server called client.getRemote")
		return nil
	end
	return ensureInstance("RemoteEvent", remoteName) :: RemoteEvent?
end

function module.client.fire(remoteName: string, ...: any)
	if IS_SERVER then
		warn("[Remotes]: Server called client.fire")
		return
	end
	local remote = module.client.getRemote(remoteName)
	if not remote then
		return
	end
	remote:FireServer(...)
end

function module.client.onFire(remoteName: string, callback: (...any) -> ()): RBXScriptConnection?
	if IS_SERVER then
		warn("[Remotes]: Server called client.onFire")
		return nil
	end
	local remote = module.client.getRemote(remoteName)
	if not remote then
		return nil
	end
	return remote.OnClientEvent:Connect(callback)
end

-- CLIENT: UnreliableRemoteEvent
function module.client.getUnreliableRemote(remoteName: string): UnreliableRemoteEvent?
	if IS_SERVER then
		warn("[Remotes]: Server called client.getUnreliableRemote")
		return nil
	end
	return ensureInstance("UnreliableRemoteEvent", remoteName) :: UnreliableRemoteEvent?
end

function module.client.fireUnreliable(remoteName: string, ...: any)
	if IS_SERVER then
		warn("[Remotes]: Server called client.fireUnreliable")
		return
	end
	local remote = module.client.getUnreliableRemote(remoteName)
	if not remote then
		return
	end
	remote:FireServer(...)
end

function module.client.onUnreliableFire(remoteName: string, callback: (...any) -> ()): RBXScriptConnection?
	if IS_SERVER then
		warn("[Remotes]: Server called client.onUnreliableFire")
		return nil
	end
	local remote = module.client.getUnreliableRemote(remoteName)
	if not remote then
		return nil
	end
	return remote.OnClientEvent:Connect(callback)
end

-- CLIENT: RemoteFunction getter
function module.client.getFunction(remoteName: string): RemoteFunction?
	if IS_SERVER then
		warn("[Remotes]: Server called client.getFunction")
		return nil
	end
	return ensureInstance("RemoteFunction", remoteName) :: RemoteFunction?
end

-- CLIENT: Safe RemoteFunction invoke with pcall + timeout
-- Returns (success: boolean, resultOrError: any)
function module.client.invoke(remoteName: string, timeout: number?, ...: any): (boolean, any)
	if IS_SERVER then
		warn("[Remotes]: Server called client.invoke")
		return false, "Server cannot call client.invoke"
	end

	local remote = module.client.getFunction(remoteName)
	if not remote then
		return false, `RemoteFunction "{remoteName}" not found`
	end

	local limit = timeout or DEFAULT_INVOKE_TIMEOUT
	local args = { ... }
	local finished = false
	local okResult = false
	local valueOrErr: any = nil

	task.spawn(function()
		local ok, res = pcall(function()
			return remote:InvokeServer(table.unpack(args))
		end)
		if finished then
			return
		end
		finished = true
		okResult = ok
		valueOrErr = res
	end)

	local start = os.clock()
	while not finished and (os.clock() - start) < limit do
		task.wait()
	end

	if not finished then
		finished = true
		return false, `Invoke timed out after {limit}s on "{remoteName}"`
	end

	return okResult, valueOrErr
end

return module
