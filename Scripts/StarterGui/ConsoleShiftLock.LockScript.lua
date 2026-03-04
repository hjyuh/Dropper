--!strict
-- by synnwave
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

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local LOCK_ON = "rbxassetid://4109432113"
local LOCK_OFF = "rbxassetid://4109426420"
local LOCK_KEYS = {
	[Enum.KeyCode.ButtonL2] = true,
	[Enum.KeyCode.LeftShift] = true,
}

local localPlayer = Players.LocalPlayer
local lockButton = script.Parent.ShiftLockButton

local GameSettings = UserSettings().GameSettings
local PlayerModule = require(localPlayer:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule"))
local Cameras = PlayerModule:GetCameras()

local function checkLocked()
	lockButton.Visible = UserInputService.GamepadEnabled
	lockButton.Image = if Cameras.activeMouseLockController:IsMouseLocked() then LOCK_ON else LOCK_OFF
end

Cameras.activeMouseLockController.mouseLockToggledEvent.Event:Connect(checkLocked)
local function toggleLock()
	Cameras.activeMouseLockController:OnMouseLockToggled()
	checkLocked()
end

local lastInput
UserInputService.InputBegan:Connect(function(input: InputObject)
	if input.UserInputType ~= lastInput then
		checkLocked()
		lastInput = input.UserInputType
	end

	if
		(
			input.KeyCode == Enum.KeyCode.LeftShift
			and not (GuiService:IsTenFootInterface() or UserInputService.TouchEnabled)
		) or not LOCK_KEYS[input.KeyCode]
	then
		return
	end

	toggleLock()
end)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(checkLocked)
lockButton.MouseButton1Click:Connect(toggleLock)
