--[[
--------------------------------------------------------------------------------
-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=
⚠️  WARNING - PLEASE READ! ⚠️
=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-

If you are submitting to EToH:
PLEASE, **DO NOT** make any script edits to this script.
This is a core script and any edits you make to this script will NOT work
elsewhere.

If you have any suggestions, please let us know.
Thank you
--------------------------------------------------------------------------------
]]

local Typewriter = require(script.Typewriter)
Typewriter:ChangeFrame(script.Parent.textFrame)

local object: ObjectValue = game.ReplicatedStorage:FindFirstChild("DialogModuleInstance") or Instance.new("ObjectValue")
object.Name = "DialogModuleInstance"
object.Parent = game.ReplicatedStorage
object.Value = script.Typewriter
