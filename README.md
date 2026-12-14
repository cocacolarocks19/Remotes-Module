#Remotes
A lightweight, strict-typed Roblox Luau remotes wrapper for RemoteEvent, UnreliableRemoteEvent, and RemoteFunction communication between the server and client.

Features
Single shared module for both server and client scripts (ReplicatedStorage)

Reliable & unreliable events (RemoteEvent and UnreliableRemoteEvent)

Safe RemoteFunction invokes with pcall error catching and configurable timeouts

Upfront server registration (Remotes.server.register) to pre-create instances and avoid client load-order timeouts

Server guardrails with per-player cooldowns (cooldown), positional argument validators (validators), and automatic Players.PlayerRemoving cooldown cleanup

Strict Luau typing (--!strict) with exported types (TypeValidator, ServerHandlerOptions, RemoteDefinitions)


MIT License

Copyright (c) 2026 [cocacolarocks19]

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
