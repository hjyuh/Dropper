-- StatShopUI
-- Displays and purchases tiered player stat upgrades.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local openStatShopEvent = remotes:WaitForChild("OpenStatShop")
local buyStatEvent = remotes:WaitForChild("BuyStat")

local statOrder = {"Health", "Speed", "Jump"}
local accentColors = {
	Health = Color3.fromRGB(220, 60, 60),
	Speed = Color3.fromRGB(255, 210, 70),
	Jump = Color3.fromRGB(80, 150, 255),
}

local cachedData = {}
local cachedCoins = 0

local screenGui
local panel
local coinLabel
local rowsHolder

local function formatCoins(amount)
	amount = math.floor(amount or 0)
	local negative = amount < 0
	amount = math.abs(amount)
	local formatted = tostring(amount)
	while true do
		local nextFormatted, changed = formatted:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
		formatted = nextFormatted
		if changed == 0 then break end
	end
	if negative then
		return "-$" .. formatted
	end
	return "$" .. formatted
end

local function ensureGui()
	if screenGui and screenGui.Parent then
		return
	end

	screenGui = Instance.new("ScreenGui")
	screenGui.Name = "StatShopUI"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.Parent = playerGui

	panel = Instance.new("Frame")
	panel.Size = UDim2.new(0, 360, 0, 380)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.new(0.5, 0, 0.5, 0)
	panel.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
	panel.BackgroundTransparency = 0.05
	panel.BorderSizePixel = 0
	panel.Visible = false
	panel.Parent = screenGui

	local panelCorner = Instance.new("UICorner")
	panelCorner.CornerRadius = UDim.new(0, 12)
	panelCorner.Parent = panel

	local panelStroke = Instance.new("UIStroke")
	panelStroke.Color = Color3.fromRGB(255, 255, 255)
	panelStroke.Thickness = 1
	panelStroke.Parent = panel

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -52, 0, 30)
	title.Position = UDim2.new(0, 12, 0, 8)
	title.BackgroundTransparency = 1
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = "STAT UPGRADES"
	title.TextColor3 = Color3.fromRGB(255, 255, 255)
	title.TextSize = 22
	title.Font = Enum.Font.FredokaOne
	title.Parent = panel

	local closeButton = Instance.new("TextButton")
	closeButton.Size = UDim2.new(0, 24, 0, 24)
	closeButton.Position = UDim2.new(1, -32, 0, 10)
	closeButton.BackgroundTransparency = 1
	closeButton.Text = "X"
	closeButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	closeButton.TextSize = 18
	closeButton.Font = Enum.Font.FredokaOne
	closeButton.Parent = panel
	closeButton.MouseButton1Click:Connect(function()
		panel.Visible = false
	end)

	coinLabel = Instance.new("TextLabel")
	coinLabel.Size = UDim2.new(1, -24, 0, 24)
	coinLabel.Position = UDim2.new(0, 12, 0, 42)
	coinLabel.BackgroundTransparency = 1
	coinLabel.TextXAlignment = Enum.TextXAlignment.Left
	coinLabel.Text = "YOUR COINS: $0"
	coinLabel.TextColor3 = Color3.fromRGB(85, 255, 85)
	coinLabel.TextSize = 16
	coinLabel.Font = Enum.Font.FredokaOne
	coinLabel.Parent = panel

	rowsHolder = Instance.new("Frame")
	rowsHolder.Size = UDim2.new(1, -20, 1, -76)
	rowsHolder.Position = UDim2.new(0, 10, 0, 66)
	rowsHolder.BackgroundTransparency = 1
	rowsHolder.Parent = panel

	local rowsLayout = Instance.new("UIListLayout")
	rowsLayout.Padding = UDim.new(0, 8)
	rowsLayout.Parent = rowsHolder
end

local function addProgressPips(parent, tier, maxTier, color)
	for i = 1, maxTier do
		local pip = Instance.new("Frame")
		pip.Size = UDim2.new(0, 11, 0, 11)
		pip.BackgroundColor3 = i <= tier and color or Color3.fromRGB(70, 70, 78)
		pip.BorderSizePixel = 0
		pip.Parent = parent

		local pipCorner = Instance.new("UICorner")
		pipCorner.CornerRadius = UDim.new(0, 2)
		pipCorner.Parent = pip
	end
end

local function buildStatRow(statName, info)
	local accent = accentColors[statName] or Color3.fromRGB(255, 255, 255)
	local tier = info.tier or 0
	local maxTier = info.maxTier or 10
	local cost = info.cost
	local affordable = cost ~= nil and cachedCoins >= cost
	local isMaxed = cost == nil or tier >= maxTier

	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 90)
	row.BackgroundColor3 = Color3.fromRGB(30, 30, 44)
	row.BorderSizePixel = 0

	local rowCorner = Instance.new("UICorner")
	rowCorner.CornerRadius = UDim.new(0, 10)
	rowCorner.Parent = row

	local accentBar = Instance.new("Frame")
	accentBar.Size = UDim2.new(0, 4, 1, 0)
	accentBar.BackgroundColor3 = accent
	accentBar.BorderSizePixel = 0
	accentBar.Parent = row

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(1, -120, 0, 22)
	nameLabel.Position = UDim2.new(0, 10, 0, 6)
	nameLabel.BackgroundTransparency = 1
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	nameLabel.Text = (info.icon or "") .. " " .. statName
	nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	nameLabel.TextSize = 16
	nameLabel.Font = Enum.Font.FredokaOne
	nameLabel.Parent = row

	local descLabel = Instance.new("TextLabel")
	descLabel.Size = UDim2.new(1, -120, 0, 16)
	descLabel.Position = UDim2.new(0, 10, 0, 26)
	descLabel.BackgroundTransparency = 1
	descLabel.TextXAlignment = Enum.TextXAlignment.Left
	descLabel.Text = info.description or ""
	descLabel.TextColor3 = Color3.fromRGB(190, 190, 200)
	descLabel.TextSize = 12
	descLabel.Font = Enum.Font.FredokaOne
	descLabel.Parent = row

	local tierLabel = Instance.new("TextLabel")
	tierLabel.Size = UDim2.new(1, -120, 0, 16)
	tierLabel.Position = UDim2.new(0, 10, 0, 44)
	tierLabel.BackgroundTransparency = 1
	tierLabel.TextXAlignment = Enum.TextXAlignment.Left
	tierLabel.Text = "TIER " .. tostring(tier) .. "/" .. tostring(maxTier)
	tierLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	tierLabel.TextSize = 12
	tierLabel.Font = Enum.Font.FredokaOne
	tierLabel.Parent = row

	local pips = Instance.new("Frame")
	pips.Size = UDim2.new(1, -120, 0, 14)
	pips.Position = UDim2.new(0, 10, 0, 62)
	pips.BackgroundTransparency = 1
	pips.Parent = row

	local pipsLayout = Instance.new("UIListLayout")
	pipsLayout.Padding = UDim.new(0, 4)
	pipsLayout.FillDirection = Enum.FillDirection.Horizontal
	pipsLayout.Parent = pips

	addProgressPips(pips, tier, maxTier, accent)

	local buyButton = Instance.new("TextButton")
	buyButton.Size = UDim2.new(0, 80, 0, 32)
	buyButton.Position = UDim2.new(1, -88, 0, 10)
	buyButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	buyButton.TextSize = 12
	buyButton.Font = Enum.Font.FredokaOne
	buyButton.Parent = row

	local buttonCorner = Instance.new("UICorner")
	buttonCorner.CornerRadius = UDim.new(0, 8)
	buttonCorner.Parent = buyButton

	local costLabel = Instance.new("TextLabel")
	costLabel.Size = UDim2.new(0, 96, 0, 16)
	costLabel.Position = UDim2.new(1, -96, 0, 48)
	costLabel.BackgroundTransparency = 1
	costLabel.TextXAlignment = Enum.TextXAlignment.Center
	costLabel.TextSize = 12
	costLabel.Font = Enum.Font.FredokaOne
	costLabel.Parent = row

	if isMaxed then
		buyButton.BackgroundColor3 = Color3.fromRGB(70, 70, 78)
		buyButton.Text = "MAXED"
		buyButton.Active = false
		buyButton.AutoButtonColor = false
		costLabel.Text = ""
	elseif affordable then
		buyButton.BackgroundColor3 = Color3.fromRGB(45, 170, 65)
		buyButton.Text = "UPGRADE"
		costLabel.Text = formatCoins(cost)
		costLabel.TextColor3 = Color3.fromRGB(85, 255, 85)
		buyButton.MouseButton1Click:Connect(function()
			buyButton.Active = false
			buyButton.AutoButtonColor = false
			buyStatEvent:FireServer(statName)
		end)
	else
		buyButton.BackgroundColor3 = Color3.fromRGB(90, 90, 90)
		buyButton.Text = "UPGRADE"
		buyButton.Active = false
		buyButton.AutoButtonColor = false
		costLabel.Text = formatCoins(cost)
		costLabel.TextColor3 = Color3.fromRGB(255, 120, 120)
	end

	return row
end

local function rebuild()
	if not panel or not rowsHolder or not coinLabel then return end
	coinLabel.Text = "YOUR COINS: " .. formatCoins(cachedCoins)

	for _, child in ipairs(rowsHolder:GetChildren()) do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end

	for _, statName in ipairs(statOrder) do
		local info = cachedData[statName]
		if info then
			buildStatRow(statName, info).Parent = rowsHolder
		end
	end
end

openStatShopEvent.OnClientEvent:Connect(function(statData, coins)
	ensureGui()
	cachedData = statData or {}
	cachedCoins = coins or 0
	panel.Visible = true
	rebuild()
end)
