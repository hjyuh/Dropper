-- LavaWarningHUD
-- Shows a dramatic "LAVA RISING" countdown when server fires LavaWarning

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local lavaWarningEvent = remotes:WaitForChild("LavaWarning")

-------------------------------------------------
-- BUILD GUI (hidden by default)
-------------------------------------------------
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "LavaWarningHUD"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = false
screenGui.DisplayOrder = 20
screenGui.Parent = playerGui

-- Main container ? center screen
local container = Instance.new("Frame")
container.Size = UDim2.new(0, 300, 0, 70)
container.AnchorPoint = Vector2.new(0.5, 0)
container.Position = UDim2.new(0.5, 0, 0, 80)
container.BackgroundColor3 = Color3.fromRGB(40, 10, 5)
container.BackgroundTransparency = 0.15
container.BorderSizePixel = 0
container.Visible = false
container.Parent = screenGui

local containerCorner = Instance.new("UICorner")
containerCorner.CornerRadius = UDim.new(0, 12)
containerCorner.Parent = container

local containerStroke = Instance.new("UIStroke")
containerStroke.Color = Color3.fromRGB(255, 60, 0)
containerStroke.Transparency = 0
containerStroke.Thickness = 2
containerStroke.Parent = container

-- Warning icon + title
local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -16, 0, 28)
titleLabel.Position = UDim2.new(0, 8, 0, 6)
titleLabel.BackgroundTransparency = 1
titleLabel.TextXAlignment = Enum.TextXAlignment.Center
titleLabel.Text = "?? LAVA RISING ? 5s ??"
titleLabel.TextColor3 = Color3.fromRGB(255, 80, 20)
titleLabel.TextSize = 20
titleLabel.Font = Enum.Font.FredokaOne
titleLabel.Parent = container

local titleStroke = Instance.new("UIStroke")
titleStroke.Color = Color3.fromRGB(0, 0, 0)
titleStroke.Thickness = 1.5
titleStroke.Parent = titleLabel

-- Progress bar background
local barBg = Instance.new("Frame")
barBg.Size = UDim2.new(1, -20, 0, 16)
barBg.Position = UDim2.new(0, 10, 0, 40)
barBg.BackgroundColor3 = Color3.fromRGB(30, 8, 3)
barBg.BorderSizePixel = 0
barBg.Parent = container

local barBgCorner = Instance.new("UICorner")
barBgCorner.CornerRadius = UDim.new(0, 6)
barBgCorner.Parent = barBg

-- Progress bar fill (drains left to right)
local barFill = Instance.new("Frame")
barFill.Size = UDim2.new(1, 0, 1, 0)
barFill.BackgroundColor3 = Color3.fromRGB(255, 60, 0)
barFill.BorderSizePixel = 0
barFill.Parent = barBg

local barFillCorner = Instance.new("UICorner")
barFillCorner.CornerRadius = UDim.new(0, 6)
barFillCorner.Parent = barFill

local barGradient = Instance.new("UIGradient")
barGradient.Color = ColorSequence.new(
	Color3.fromRGB(255, 200, 0),
	Color3.fromRGB(255, 40, 0)
)
barGradient.Parent = barFill

-------------------------------------------------
-- SCREEN FLASH (red vignette pulse)
-------------------------------------------------
local vignette = Instance.new("Frame")
vignette.Size = UDim2.new(1, 0, 1, 0)
vignette.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
vignette.BackgroundTransparency = 1
vignette.BorderSizePixel = 0
vignette.ZIndex = 0
vignette.Parent = screenGui

-------------------------------------------------
-- COUNTDOWN LOGIC
-------------------------------------------------
local activeConnection = nil

lavaWarningEvent.OnClientEvent:Connect(function(duration)
	duration = duration or 5

	-- Cancel previous if overlapping
	if activeConnection then
		activeConnection:Disconnect()
		activeConnection = nil
	end

	container.Visible = true
	barFill.Size = UDim2.new(1, 0, 1, 0)

	local startTime = tick()
	local lastSecond = math.ceil(duration)

	activeConnection = RunService.Heartbeat:Connect(function()
		local elapsed = tick() - startTime
		local remaining = duration - elapsed
		local pct = math.clamp(remaining / duration, 0, 1)

		-- Bar drains
		barFill.Size = UDim2.new(pct, 0, 1, 0)

		-- Update text
		local secsLeft = math.ceil(remaining)
		if secsLeft < 0 then secsLeft = 0 end
		titleLabel.Text = "?? LAVA RISING ? " .. secsLeft .. "s ??"

		-- Color shift: orange ? red as time runs out
		local r = 255
		local g = math.floor(80 * pct)
		local b = 0
		titleLabel.TextColor3 = Color3.fromRGB(r, math.max(g, 20), b)
		containerStroke.Color = Color3.fromRGB(r, math.max(g, 20), b)
		barFill.BackgroundColor3 = Color3.fromRGB(r, math.floor(60 * pct), b)

		-- Pulse the vignette on each second tick
		local currentSecond = math.ceil(remaining)
		if currentSecond ~= lastSecond and currentSecond > 0 then
			lastSecond = currentSecond
			-- Red flash pulse
			vignette.BackgroundTransparency = 0.85
			TweenService:Create(vignette, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				BackgroundTransparency = 1,
			}):Play()
		end

		-- Shake the container slightly for urgency
		if remaining < 2 then
			local shakeX = math.random(-3, 3)
			local shakeY = math.random(-1, 1)
			container.Position = UDim2.new(0.5, shakeX, 0, 80 + shakeY)
		else
			container.Position = UDim2.new(0.5, 0, 0, 80)
		end

		if remaining <= 0 then
			activeConnection:Disconnect()
			activeConnection = nil

			-- Final big flash
			titleLabel.Text = "?? ERUPTION! ??"
			titleLabel.TextColor3 = Color3.fromRGB(255, 255, 100)
			vignette.BackgroundTransparency = 0.7
			TweenService:Create(vignette, TweenInfo.new(0.5), {
				BackgroundTransparency = 1,
			}):Play()

			-- Fade out container
			task.delay(1.2, function()
				if not activeConnection then
					container.Position = UDim2.new(0.5, 0, 0, 80) -- reset shake
					local fade = TweenService:Create(container, TweenInfo.new(0.3), {BackgroundTransparency = 1})
					fade:Play()
					fade.Completed:Connect(function()
						container.Visible = false
						container.BackgroundTransparency = 0.15
					end)
				end
			end)
		end
	end)
end)


-------------------------------------------------
-- OVERFLOW WARNING
-------------------------------------------------
local overflowEvent = remotes:WaitForChild("LavaOverflow")

overflowEvent.OnClientEvent:Connect(function()
	-- Brief dramatic "LAVA OVERFLOW!" flash
	container.Visible = true
	titleLabel.Text = "?? LAVA OVERFLOW! ??"
	titleLabel.TextColor3 = Color3.fromRGB(255, 50, 20)
	containerStroke.Color = Color3.fromRGB(255, 30, 0)
	barFill.Size = UDim2.new(1, 0, 1, 0)
	barFill.BackgroundColor3 = Color3.fromRGB(255, 30, 0)
	barGradient.Color = ColorSequence.new(
		Color3.fromRGB(255, 60, 0),
		Color3.fromRGB(200, 0, 0)
	)

	-- Red vignette pulse
	vignette.BackgroundTransparency = 0.6
	TweenService:Create(vignette, TweenInfo.new(1), {
		BackgroundTransparency = 1,
	}):Play()

	-- Hold for a moment then fade
	task.delay(2.5, function()

		if activeConnection then return end -- regular warning took over
		local fade = TweenService:Create(container, TweenInfo.new(0.4), {BackgroundTransparency = 1})
		fade:Play()
		fade.Completed:Connect(function()
			container.Visible = false
			container.BackgroundTransparency = 0.15
			titleLabel.TextColor3 = Color3.fromRGB(255, 80, 20)
			containerStroke.Color = Color3.fromRGB(255, 60, 0)
		end)
	end)
end)


-------------------------------------------------
-- LAVA COUNTDOWN TIMER (persistent, shows next eruption)
-------------------------------------------------
local lavaCountdownEvent = remotes:WaitForChild("LavaCountdown")

local countdownGui = Instance.new("ScreenGui")
countdownGui.Name = "LavaCountdownHUD"
countdownGui.ResetOnSpawn = false
countdownGui.IgnoreGuiInset = false
countdownGui.DisplayOrder = 15
countdownGui.Parent = playerGui

local countdownFrame = Instance.new("Frame")
countdownFrame.Size = UDim2.new(0, 160, 0, 36)
countdownFrame.AnchorPoint = Vector2.new(0.5, 0)
countdownFrame.Position = UDim2.new(0.5, 0, 0, 40)
countdownFrame.BackgroundColor3 = Color3.fromRGB(25, 8, 3)
countdownFrame.BackgroundTransparency = 0.3
countdownFrame.BorderSizePixel = 0
countdownFrame.Visible = false
countdownFrame.Parent = countdownGui

local cdCorner = Instance.new("UICorner")
cdCorner.CornerRadius = UDim.new(0, 8)
cdCorner.Parent = countdownFrame

local cdStroke = Instance.new("UIStroke")
cdStroke.Color = Color3.fromRGB(180, 60, 0)
cdStroke.Transparency = 0.4
cdStroke.Thickness = 1.5
cdStroke.Parent = countdownFrame

local cdLabel = Instance.new("TextLabel")
cdLabel.Size = UDim2.new(1, -10, 1, 0)
cdLabel.Position = UDim2.new(0, 5, 0, 0)
cdLabel.BackgroundTransparency = 1
cdLabel.TextXAlignment = Enum.TextXAlignment.Center
cdLabel.Text = "?? 15s"
cdLabel.TextColor3 = Color3.fromRGB(255, 140, 40)
cdLabel.TextSize = 16
cdLabel.Font = Enum.Font.FredokaOne
cdLabel.Parent = countdownFrame

local cdLabelStroke = Instance.new("UIStroke")
cdLabelStroke.Color = Color3.fromRGB(0, 0, 0)
cdLabelStroke.Thickness = 1
cdLabelStroke.Parent = cdLabel

local countdownConnection = nil

lavaCountdownEvent.OnClientEvent:Connect(function(duration)
	duration = duration or 20

	if countdownConnection then
		countdownConnection:Disconnect()
		countdownConnection = nil
	end

	countdownFrame.Visible = true
	local startTime = tick()

	countdownConnection = RunService.Heartbeat:Connect(function()
		local elapsed = tick() - startTime
		local remaining = duration - elapsed

		if remaining <= 0 then
			-- Warning phase takes over, hide countdown
			countdownFrame.Visible = false
			if countdownConnection then
				countdownConnection:Disconnect()
				countdownConnection = nil
			end
			return
		end

		local secsLeft = math.ceil(remaining)
		cdLabel.Text = "?? " .. secsLeft .. "s"

		-- Color shifts: green ? yellow ? orange ? red as time runs low
		local pct = remaining / duration
		if pct > 0.5 then
			cdLabel.TextColor3 = Color3.fromRGB(100, 200, 80)
			cdStroke.Color = Color3.fromRGB(60, 120, 40)
		elseif pct > 0.25 then
			cdLabel.TextColor3 = Color3.fromRGB(255, 200, 40)
			cdStroke.Color = Color3.fromRGB(180, 120, 20)
		else
			cdLabel.TextColor3 = Color3.fromRGB(255, 100, 30)
			cdStroke.Color = Color3.fromRGB(200, 60, 10)
			-- Pulse effect in last 25%
			local pulse = 0.3 + 0.7 * math.abs(math.sin(elapsed * 3))
			countdownFrame.BackgroundTransparency = pulse * 0.5
		end
	end)
end)

-- Hide countdown when warning starts (warning HUD takes over)
lavaWarningEvent.OnClientEvent:Connect(function()
	countdownFrame.Visible = false
	if countdownConnection then
		countdownConnection:Disconnect()
		countdownConnection = nil
	end
end)
