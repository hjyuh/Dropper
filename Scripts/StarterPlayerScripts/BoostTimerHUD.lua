-- BoostTimerHUD
-- Shows a progress bar that drains over the boost duration
-- Fires from server via BoostStarted remote

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local boostEvent = remotes:WaitForChild("BoostStarted")

-------------------------------------------------
-- BUILD GUI (hidden by default)
-------------------------------------------------
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "BoostTimerHUD"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = false
screenGui.DisplayOrder = 15
screenGui.Parent = playerGui

-- Container ? top center
local container = Instance.new("Frame")
container.Size = UDim2.new(0, 260, 0, 50)
container.AnchorPoint = Vector2.new(0.5, 0)
container.Position = UDim2.new(0.5, 0, 0, 14)
container.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
container.BackgroundTransparency = 0.2
container.BorderSizePixel = 0
container.Visible = false
container.Parent = screenGui

local containerCorner = Instance.new("UICorner")
containerCorner.CornerRadius = UDim.new(0, 10)
containerCorner.Parent = container

local containerStroke = Instance.new("UIStroke")
containerStroke.Color = Color3.fromRGB(0, 255, 130)
containerStroke.Transparency = 0.3
containerStroke.Thickness = 2
containerStroke.Parent = container

-- Icon + label row
local iconLabel = Instance.new("TextLabel")
iconLabel.Size = UDim2.new(0, 24, 0, 18)
iconLabel.Position = UDim2.new(0, 8, 0, 4)
iconLabel.BackgroundTransparency = 1
iconLabel.Text = "?"
iconLabel.TextSize = 16
iconLabel.Parent = container

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -40, 0, 18)
titleLabel.Position = UDim2.new(0, 32, 0, 4)
titleLabel.BackgroundTransparency = 1
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Text = "BOOST ACTIVE ? 20s"
titleLabel.TextColor3 = Color3.fromRGB(100, 255, 170)
titleLabel.TextSize = 14
titleLabel.Font = Enum.Font.FredokaOne
titleLabel.Parent = container

-- Progress bar background
local barBg = Instance.new("Frame")
barBg.Size = UDim2.new(1, -16, 0, 14)
barBg.Position = UDim2.new(0, 8, 0, 28)
barBg.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
barBg.BorderSizePixel = 0
barBg.Parent = container

local barBgCorner = Instance.new("UICorner")
barBgCorner.CornerRadius = UDim.new(0, 6)
barBgCorner.Parent = barBg

-- Progress bar fill
local barFill = Instance.new("Frame")
barFill.Size = UDim2.new(1, 0, 1, 0)
barFill.BackgroundColor3 = Color3.fromRGB(0, 255, 130)
barFill.BorderSizePixel = 0
barFill.Parent = barBg

local barFillCorner = Instance.new("UICorner")
barFillCorner.CornerRadius = UDim.new(0, 6)
barFillCorner.Parent = barFill

-- Gradient on bar for extra polish
local barGradient = Instance.new("UIGradient")
barGradient.Color = ColorSequence.new(
	Color3.fromRGB(0, 255, 130),
	Color3.fromRGB(100, 255, 255)
)
barGradient.Parent = barFill

-------------------------------------------------
-- BOOST LOGIC
-------------------------------------------------
local activeConnection = nil

boostEvent.OnClientEvent:Connect(function(duration)
	duration = duration or 20

	-- Cancel previous if somehow overlapping
	if activeConnection then
		activeConnection:Disconnect()
		activeConnection = nil
	end

	container.Visible = true
	barFill.Size = UDim2.new(1, 0, 1, 0)

	local startTime = tick()

	activeConnection = RunService.Heartbeat:Connect(function()
		local elapsed = tick() - startTime
		local remaining = duration - elapsed
		local pct = math.clamp(remaining / duration, 0, 1)

		barFill.Size = UDim2.new(pct, 0, 1, 0)
		titleLabel.Text = "BOOST ACTIVE ? " .. math.ceil(remaining) .. "s"

		-- Color shift: green ? yellow ? red as it drains
		if pct > 0.5 then
			barFill.BackgroundColor3 = Color3.fromRGB(0, 255, 130)
			barGradient.Color = ColorSequence.new(
				Color3.fromRGB(0, 255, 130),
				Color3.fromRGB(100, 255, 255)
			)
		elseif pct > 0.2 then
			barFill.BackgroundColor3 = Color3.fromRGB(255, 220, 50)
			barGradient.Color = ColorSequence.new(
				Color3.fromRGB(255, 220, 50),
				Color3.fromRGB(255, 180, 0)
			)
		else
			barFill.BackgroundColor3 = Color3.fromRGB(255, 60, 60)
			barGradient.Color = ColorSequence.new(
				Color3.fromRGB(255, 60, 60),
				Color3.fromRGB(200, 30, 30)
			)
		end

		-- Pulse the stroke when low
		if pct <= 0.2 then
			containerStroke.Color = Color3.fromRGB(255, 60, 60)
		elseif pct <= 0.5 then
			containerStroke.Color = Color3.fromRGB(255, 220, 50)
		else
			containerStroke.Color = Color3.fromRGB(0, 255, 130)
		end

		if remaining <= 0 then
			activeConnection:Disconnect()
			activeConnection = nil
			barFill.Size = UDim2.new(0, 0, 1, 0)
			titleLabel.Text = "BOOST EXPIRED"
			titleLabel.TextColor3 = Color3.fromRGB(255, 100, 100)

			-- Fade out after a moment
			task.delay(1.5, function()
				if not activeConnection then
					local fade = TweenService:Create(container, TweenInfo.new(0.4), {BackgroundTransparency = 1})
					fade:Play()
					fade.Completed:Connect(function()
						container.Visible = false
						container.BackgroundTransparency = 0.2
						titleLabel.TextColor3 = Color3.fromRGB(100, 255, 170)
						containerStroke.Color = Color3.fromRGB(0, 255, 130)
					end)
				end
			end)
		end
	end)
end)
