-- OfflineIncomeSplash
-- Listens for ShowOfflineIncome event and displays a centered splash

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local showEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ShowOfflineIncome")

local function formatCoins(amount)
	if amount >= 1000000 then
		return string.format("$%.1fM", amount / 1000000)
	elseif amount >= 1000 then
		return string.format("$%.1fK", amount / 1000)
	else
		return "$" .. tostring(amount)
	end
end

showEvent.OnClientEvent:Connect(function(offlineEarned)
	if offlineEarned <= 0 then return end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "OfflineSplash"
	screenGui.IgnoreGuiInset = true
	screenGui.ResetOnSpawn = false
	screenGui.Parent = playerGui

	local frame = Instance.new("CanvasGroup")
	frame.Size = UDim2.new(0, 420, 0, 120)
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.new(0.5, 0, 0.5, 0)
	frame.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
	frame.BackgroundTransparency = 0.1
	frame.BorderSizePixel = 0
	frame.Parent = screenGui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 16)
	corner.Parent = frame

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(85, 255, 85)
	stroke.Thickness = 2
	stroke.Parent = frame

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -20, 0, 36)
	title.Position = UDim2.new(0, 10, 0, 10)
	title.BackgroundTransparency = 1
	title.Text = "WELCOME BACK!"
	title.TextColor3 = Color3.fromRGB(85, 255, 85)
	title.TextScaled = true
	title.Font = Enum.Font.FredokaOne
	title.Parent = frame

	local amountLabel = Instance.new("TextLabel")
	amountLabel.Size = UDim2.new(1, -20, 0, 50)
	amountLabel.Position = UDim2.new(0, 10, 0, 50)
	amountLabel.BackgroundTransparency = 1
	amountLabel.Text = "YOU EARNED " .. formatCoins(offlineEarned) .. " WHILE AWAY!"
	amountLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	amountLabel.TextScaled = true
	amountLabel.Font = Enum.Font.FredokaOne
	amountLabel.Parent = frame

	frame.GroupTransparency = 1
	TweenService:Create(frame, TweenInfo.new(0.4), {GroupTransparency = 0}):Play()

	task.delay(3, function()
		local fadeOut = TweenService:Create(frame, TweenInfo.new(0.5), {GroupTransparency = 1})
		fadeOut:Play()
		fadeOut.Completed:Connect(function()
			screenGui:Destroy()
		end)
	end)
end)
