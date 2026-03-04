# Brainrot Drop - Script Mirror
Last synced: March 1, 2026

## Purpose
Mirror of the current Roblox Studio scripts for external editing with Claude Code / Codex.
This mirror is organized to keep one authoritative local path per live Studio script.

## Scope
Included here:
- custom game scripts under `ServerScriptService`, `ReplicatedStorage`, `StarterPlayerScripts`, and selected `StarterGui` script paths

Not mirrored here:
- models, parts, sounds, animations, non-script GUI instances, and large framework trees unless explicitly needed

## Workflow
1. Edit mirrored `.lua` files in `Scripts/`
2. Review local changes
3. Import changed files back into Studio with MCP `set_script_source`
4. Playtest in Studio

## Notes
- Removed duplicate top-level files like `Scripts/Main.lua` so other models do not edit stale copies.
- Removed local warning HUD files that are not present in the current live game.
