#Remotes
A lightweight, strict-typed Roblox Luau remotes wrapper for RemoteEvent, UnreliableRemoteEvent, and RemoteFunction communication between the server and client.

Features
Single shared module for both server and client scripts (ReplicatedStorage)

Reliable & unreliable events (RemoteEvent and UnreliableRemoteEvent)

Safe RemoteFunction invokes with pcall error catching and configurable timeouts

Upfront server registration (Remotes.server.register) to pre-create instances and avoid client load-order timeouts

Server guardrails with per-player cooldowns (cooldown), positional argument validators (validators), and automatic Players.PlayerRemoving cooldown cleanup

Strict Luau typing (--!strict) with exported types (TypeValidator, ServerHandlerOptions, RemoteDefinitions)
