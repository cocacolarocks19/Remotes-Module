# Contributing to Remotes

Contributions, bug reports, and feature ideas are welcome! Because this module is designed to stay small, safe, and easy for Roblox developers to drop into existing games, please keep changes focused and backwards-compatible where possible.

## Before You Start

* **Keep dependencies minimal:** Avoid adding heavy external frameworks or complex state machines to the core module.
* **Preserve strict Luau typing:** Keep `--!strict` enabled and export clear types for any new public options, helpers, or return shapes.
* **Think about server authority:** Never trust client arguments blindly—any new server handler features should work cleanly with validation and cooldowns.

## Testing in Roblox Studio

1. Place the `Remotes` module in `ReplicatedStorage`.
2. Add the server and client test scripts (`ServerScriptService` and `StarterPlayerScripts`).
3. Run a Playtest session in Studio and check the **Output** window for:
   * Reliable event round-trips (`fire` / `onFire` to a single player and all players)
   * Unreliable event broadcasts (`fireUnreliable` / `onUnreliableFire`)
   * `RemoteFunction` calls (`invoke` / `onInvoke`), including invalid arguments and timeouts
   * Per-player cooldown behavior and zero errors or warnings on normal paths

## Submitting a Pull Request

1. Fork the repository and create a new branch from `main` (for example, `fix/invoke-timeout` or `feat/extra-validators`).
2. Make focused changes and test them in Studio.
3. Update `README.md` if you add or change public functions, options, or types.
4. Open a pull request describing what changed, why it helps, and how you tested it.

## Reporting Bugs

When opening an issue, include:
* What you expected to happen vs. what happened
* Whether the issue occurred on the **Server** or **Client**
* Minimal code reproducing the issue and the exact Output log lines
