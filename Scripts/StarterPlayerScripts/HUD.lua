-- HUD
-- Always-visible coin + income display. Top-left, minimal, reads from leaderstats.

local Players = game:GetService("Players")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local function formatCoins(amount)
	amount = math.floor(amount or 0)
	local formatted = tostring(math.abs(amount))
	while true do
		local nextValue, changed = formatted:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
		formatted = nextValue
		if changed == 0 then break end
	end
	if amount < 0 then
		return "-$" .. formatted
	end
	return "$" .. formatted
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "HUD"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = false
screenGui.DisplayOrder = 5
screenGui.Parent = playerGui

local container = Instance.new("Frame")
container.Size = UDim2.new(0, 220, 0, 70)
container.Position = UDim2.new(0, 14, 0, 14)
container.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
container.BackgroundTransparency = 0.25
container.BorderSizePixel = 0
container.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = container

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(255, 255, 255)
stroke.Transparency = 0.7
stroke.Thickness = 1
stroke.Parent = container

local padding = Instance.new("UIPadding")
padding.PaddingLeft = UDim.new(0, 12)
padding.PaddingTop = UDim.new(0, 8)
padding.Parent = container

local coinIcon = Instance.new("TextLabel")
coinIcon.Size = UDim2.new(0, 22, 0, 22)
coinIcon.Position = UDim2.new(0, 0, 0, 2)
coinIcon.BackgroundTransparency = 1
coinIcon.Text = "💰"
coinIcon.TextSize = 18
coinIcon.Parent = container

local coinLabel = Instance.new("TextLabel")
coinLabel.Size = UDim2.new(1, -40, 0, 24)
coinLabel.Position = UDim2.new(0, 26, 0, 0)
coinLabel.BackgroundTransparency = 1
coinLabel.TextXAlignment = Enum.TextXAlignment.Left
coinLabel.Text = "$0"
coinLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
coinLabel.TextSize = 20
coinLabel.Font = Enum.Font.FredokaOne
coinLabel.Parent = container

local incomeIcon = Instance.new("TextLabel")
incomeIcon.Size = UDim2.new(0, 22, 0, 22)
incomeIcon.Position = UDim2.new(0, 0, 0, 32)
incomeIcon.BackgroundTransparency = 1
incomeIcon.Text = "📈"
incomeIcon.TextSize = 16
incomeIcon.Parent = container

local incomeLabel = Instance.new("TextLabel")
incomeLabel.Size = UDim2.new(1, -40, 0, 22)
incomeLabel.Position = UDim2.new(0, 26, 0, 32)
incomeLabel.BackgroundTransparency = 1
incomeLabel.TextXAlignment = Enum.TextXAlignment.Left
incomeLabel.Text = "$0/sec"
incomeLabel.TextColor3 = Color3.fromRGB(85, 255, 85)
incomeLabel.TextSize = 16
incomeLabel.Font = Enum.Font.FredokaOne
incomeLabel.Parent = container

local function connectLeaderstats()
	local ls = player:WaitForChild("leaderstats", 30)
	if not ls then return end

	local coinStat = ls:WaitForChild("Coins", 10)
	local incomeStat = ls:WaitForChild("Income", 10)

	if coinStat then
		coinLabel.Text = formatCoins(coinStat.Value)
		coinStat.Changed:Connect(function(val)
			coinLabel.Text = formatCoins(val)
		end)
	end

	if incomeStat then
		incomeLabel.Text = formatCoins(incomeStat.Value) .. "/sec"
		incomeStat.Changed:Connect(function(val)
			incomeLabel.Text = formatCoins(val) .. "/sec"
		end)
	end
end

connectLeaderstats()
