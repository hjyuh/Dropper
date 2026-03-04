--!strict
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

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local MAX_COLOR = Color3.fromRGB(27, 252, 107)
local MIDDLE_COLOR = Color3.fromRGB(245, 205, 48)
local LOW_COLOR = Color3.fromRGB(255, 0, 0)

local MIDDLE_POINT = 0.5
local LOW_POINT = 0.20

local root = script:FindFirstAncestor("HealthbarGui")
local damageFrame = root:FindFirstChildWhichIsA("ImageLabel")
local barFrame = root:WaitForChild("HealthBar")

local lowHealthStroke = barFrame:FindFirstChildWhichIsA("UIStroke")
local healthLabel = barFrame:FindFirstChildWhichIsA("TextLabel")
local fillFrame = barFrame:FindFirstChild("Fill")

local currentHealth = 100
local healthPercent = 1
local function onCharacterAdded(character: Model)
	task.wait()
	if not character then
		return
	end

	local humanoid = character:WaitForChild("Humanoid")
	if not humanoid:IsA("Humanoid") then
		return
	end

	currentHealth = humanoid.Health
	healthPercent = currentHealth / humanoid.MaxHealth
	humanoid.HealthChanged:Connect(function(health: number)
		health = math.clamp(health, 0, humanoid.MaxHealth)
		healthPercent = health / humanoid.MaxHealth

		fillFrame.Size = UDim2.fromScale(healthPercent, 1)
		if healthPercent > MIDDLE_POINT then
			fillFrame.BackgroundColor3 = MIDDLE_COLOR:Lerp(MAX_COLOR, (healthPercent - MIDDLE_POINT) / MIDDLE_POINT)
		else
			fillFrame.BackgroundColor3 = LOW_COLOR:Lerp(MIDDLE_COLOR, healthPercent / MIDDLE_POINT)
		end

		healthLabel.Text = `<b>{health // 1}</b>/{humanoid.MaxHealth // 1}`

		local difference = health - currentHealth
		local differencePercent = math.abs(difference) / humanoid.MaxHealth
		currentHealth = health
		if difference < 0 then
			local transparency = 1 - (differencePercent * 20)
			if damageFrame.ImageTransparency > transparency then
				damageFrame.ImageTransparency = transparency
				TweenService
					:Create(damageFrame, TweenInfo.new(0.4 + (differencePercent * 2)), { ImageTransparency = 1 })
					:Play()
			end
		end
	end)
end

onCharacterAdded(Players.LocalPlayer.Character or Players.LocalPlayer.CharacterAdded:Wait())
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)

root.Enabled = true
while task.wait(0.8) do
	if healthPercent <= LOW_POINT then
		lowHealthStroke.Transparency = 0
		TweenService:Create(lowHealthStroke, TweenInfo.new(0.4), { Transparency = 1 }):Play()
	end
end
