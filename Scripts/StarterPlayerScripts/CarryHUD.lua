-- CarryHUD
-- Shows carried brainrots at bottom-center of screen
-- Listens for UpdateCarry remote from server

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local updateCarryEvent = remotes:WaitForChild("UpdateCarry")
local bankResultEvent = remotes:WaitForChild("BankResult")

local rarityColors = {
	Common = Color3.fromRGB(200, 200, 200),
	Uncommon = Color3.fromRGB(0, 200, 0),
	Rare = Color3.fromRGB(0, 120, 255),
	Epic = Color3.fromRGB(180, 0, 255),
	Legendary = Color3.fromRGB(255, 200, 0),
	Mythic = Color3.fromRGB(255, 50, 50),
}

-------------------------------------------------
-- BUILD GUI
-------------------------------------------------
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "CarryHUD"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = false
screenGui.DisplayOrder = 10
screenGui.Parent = playerGui

-- Container at bottom center
local container = Instance.new("Frame")
container.Size = UDim2.new(0, 400, 0, 80)
container.AnchorPoint = Vector2.new(0.5, 1)
container.Position = UDim2.new(0.5, 0, 1, -10)
container.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
container.BackgroundTransparency = 0.25
container.BorderSizePixel = 0
container.Visible = false
container.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = container

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(255, 255, 255)
stroke.Transparency = 0.7
stroke.Thickness = 1
stroke.Parent = container

-- Header label
local headerLabel = Instance.new("TextLabel")
headerLabel.Size = UDim2.new(1, -16, 0, 20)
headerLabel.Position = UDim2.new(0, 8, 0, 4)
headerLabel.BackgroundTransparency = 1
headerLabel.TextXAlignment = Enum.TextXAlignment.Left
headerLabel.Text = "CARRYING: 0/5"
headerLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
headerLabel.TextSize = 14
headerLabel.Font = Enum.Font.FredokaOne
headerLabel.Parent = container

-- Slots row
local slotsFrame = Instance.new("Frame")
slotsFrame.Size = UDim2.new(1, -16, 0, 48)
slotsFrame.Position = UDim2.new(0, 8, 0, 26)
slotsFrame.BackgroundTransparency = 1
slotsFrame.Parent = container

local slotsLayout = Instance.new("UIListLayout")
slotsLayout.FillDirection = Enum.FillDirection.Horizontal
slotsLayout.Padding = UDim.new(0, 6)
slotsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
slotsLayout.Parent = slotsFrame

-------------------------------------------------
-- RENDER
-------------------------------------------------
local function clearSlots()
	for _, child in ipairs(slotsFrame:GetChildren()) do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end
end

local function makeSlot(item, index)
	local color = rarityColors[item.rarity] or Color3.fromRGB(200, 200, 200)

	local slot = Instance.new("Frame")
	slot.Size = UDim2.new(0, 46, 0, 46)
	slot.BackgroundColor3 = Color3.fromRGB(30, 30, 44)
	slot.BorderSizePixel = 0
	slot.Parent = slotsFrame

	local slotCorner = Instance.new("UICorner")
	slotCorner.CornerRadius = UDim.new(0, 8)
	slotCorner.Parent = slot

	local slotStroke = Instance.new("UIStroke")
	slotStroke.Color = color
	slotStroke.Thickness = 2
	slotStroke.Parent = slot

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(1, -4, 0.5, 0)
	nameLabel.Position = UDim2.new(0, 2, 0, 2)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = item.rarity:sub(1, 3):upper()
	nameLabel.TextColor3 = color
	nameLabel.TextSize = 10
	nameLabel.Font = Enum.Font.FredokaOne
	nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
	nameLabel.Parent = slot

	local incLabel = Instance.new("TextLabel")
	incLabel.Size = UDim2.new(1, -4, 0.4, 0)
	incLabel.Position = UDim2.new(0, 2, 0.55, 0)
	incLabel.BackgroundTransparency = 1
	incLabel.Text = "$" .. tostring(item.income)
	incLabel.TextColor3 = Color3.fromRGB(85, 255, 85)
	incLabel.TextSize = 9
	incLabel.Font = Enum.Font.FredokaOne
	incLabel.Parent = slot

	return slot
end

local function makeEmptySlot()
	local slot = Instance.new("Frame")
	slot.Size = UDim2.new(0, 46, 0, 46)
	slot.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
	slot.BackgroundTransparency = 0.5
	slot.BorderSizePixel = 0
	slot.Parent = slotsFrame

	local slotCorner = Instance.new("UICorner")
	slotCorner.CornerRadius = UDim.new(0, 8)
	slotCorner.Parent = slot

	local slotStroke = Instance.new("UIStroke")
	slotStroke.Color = Color3.fromRGB(60, 60, 70)
	slotStroke.Thickness = 1
	slotStroke.Transparency = 0.5
	slotStroke.Parent = slot
end

local function render(carryData, maxCarry)
	clearSlots()
	headerLabel.Text = "CARRYING: " .. #carryData .. "/" .. maxCarry

	-- Show filled slots
	for i, item in ipairs(carryData) do
		makeSlot(item, i)
	end

	-- Show empty slots
	for i = #carryData + 1, maxCarry do
		makeEmptySlot()
	end

	-- Resize container width to fit
	local slotWidth = 46
	local gap = 6
	local totalWidth = maxCarry * slotWidth + (maxCarry - 1) * gap + 16
	container.Size = UDim2.new(0, math.max(totalWidth, 200), 0, 80)

	container.Visible = true
end

-------------------------------------------------
-- BANK RESULT FLASH
-------------------------------------------------
local function showBankFlash(banked, lost)
	local flash = Instance.new("TextLabel")
	flash.AnchorPoint = Vector2.new(0.5, 1)
	flash.Position = UDim2.new(0.5, 0, 1, -100)
	flash.Size = UDim2.new(0, 300, 0, 40)
	flash.BackgroundTransparency = 1
	flash.TextColor3 = Color3.fromRGB(85, 255, 85)
	flash.TextSize = 24
	flash.Font = Enum.Font.FredokaOne
	flash.TextTransparency = 0
	flash.Parent = screenGui

	local text = "BANKED " .. banked .. " BRAINROT" .. (banked ~= 1 and "S" or "") .. "!"
	if lost > 0 then
		text = text .. " (" .. lost .. " lost ? no slots!)"
		flash.TextColor3 = Color3.fromRGB(255, 200, 70)
	end
	flash.Text = text

	local flashStroke = Instance.new("UIStroke")
	flashStroke.Color = Color3.fromRGB(10, 10, 10)
	flashStroke.Thickness = 2
	flashStroke.Parent = flash

	-- Float up and fade
	local tweenInfo = TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(flash, tweenInfo, {
		Position = UDim2.new(0.5, 0, 1, -180),
		TextTransparency = 1,
	}):Play()

	task.delay(1.6, function()
		if flash.Parent then flash:Destroy() end
	end)
end

-------------------------------------------------
-- DEATH FLASH
-------------------------------------------------
local playerDiedEvent_client = remotes:WaitForChild("PlayerDied")

local function showDeathFlash(droppedCount)
	local flash = Instance.new("TextLabel")
	flash.AnchorPoint = Vector2.new(0.5, 0.5)
	flash.Position = UDim2.new(0.5, 0, 0.4, 0)
	flash.Size = UDim2.new(0, 400, 0, 60)
	flash.BackgroundTransparency = 1
	flash.TextColor3 = Color3.fromRGB(255, 60, 60)
	flash.TextSize = 32
	flash.Font = Enum.Font.FredokaOne
	flash.TextTransparency = 1
	flash.Parent = screenGui

	if droppedCount > 0 then
		flash.Text = "YOU DIED! DROPPED " .. droppedCount .. " BRAINROT" .. (droppedCount ~= 1 and "S" or "") .. "!"
	else
		flash.Text = "YOU DIED!"
	end

	local flashStroke = Instance.new("UIStroke")
	flashStroke.Color = Color3.fromRGB(10, 10, 10)
	flashStroke.Thickness = 2
	flashStroke.Parent = flash

	-- Fade in
	TweenService:Create(flash, TweenInfo.new(0.2), {TextTransparency = 0}):Play()

	-- Fade out after delay
	task.delay(2, function()
		local fadeOut = TweenService:Create(flash, TweenInfo.new(0.5), {TextTransparency = 1})
		fadeOut:Play()
		fadeOut.Completed:Connect(function()
			if flash.Parent then flash:Destroy() end
		end)
	end)
end

-------------------------------------------------
-- EVENTS
-------------------------------------------------
updateCarryEvent.OnClientEvent:Connect(function(carryData, maxCarry)
	render(carryData or {}, maxCarry or 5)
end)

bankResultEvent.OnClientEvent:Connect(function(banked, lost)
	showBankFlash(banked or 0, lost or 0)
end)

playerDiedEvent_client.OnClientEvent:Connect(function(droppedCount)
	showDeathFlash(droppedCount or 0)
end)
