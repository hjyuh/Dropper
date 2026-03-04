-- Survive for Brainrots ? Main Server Script
-- Core loop: Run into field ? Grab brainrots ? Survive hazards ? Return to base ? Auto-bank ? Generate income

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BrainrotConfig = require(game.ReplicatedStorage.Config.BrainrotConfig)
local DataManager = require(game.ServerScriptService.DataManager)

-------------------------------------------------
-- CONFIG
-------------------------------------------------
local INCOME_TICK_RATE = 1
local FIELD_SPAWN_COUNT_PER_ZONE = 20
local FIELD_DESPAWN_TIME = 50
local LOOT_DROP_LIFETIME = 15
local BASE_HP = 1
local HP_PER_TIER = 1
local SAFE_ZONE_RADIUS = 60 -- studs from base spawn, inside = safe

-------------------------------------------------
-- REFERENCES
-------------------------------------------------
local baseModel = Workspace:WaitForChild("Default")
local baseSpawnPart = baseModel:WaitForChild("Spawn")
local collectZone = baseModel:WaitForChild("CollectZone")
local floorsFolder = baseModel:WaitForChild("Floors")

-- Field folder (we create it if missing ? will hold spawned brainrots)
local fieldFolder = Workspace:FindFirstChild("Field")
if not fieldFolder then
	fieldFolder = Instance.new("Folder")
	fieldFolder.Name = "Field"
	fieldFolder.Parent = Workspace
end

-- Loot drops folder
local dropsFolder = Workspace:FindFirstChild("LootDrops")
if not dropsFolder then
	dropsFolder = Instance.new("Folder")
	dropsFolder.Name = "LootDrops"
	dropsFolder.Parent = Workspace
end

local remotesFolder = ReplicatedStorage:FindFirstChild("Remotes")
if not remotesFolder then
	remotesFolder = Instance.new("Folder")
	remotesFolder.Name = "Remotes"
	remotesFolder.Parent = ReplicatedStorage
end

local function ensureRemoteEvent(name)
	local existing = remotesFolder:FindFirstChild(name)
	if existing and existing:IsA("RemoteEvent") then
		return existing
	end
	if existing then
		existing:Destroy()
	end
	local event = Instance.new("RemoteEvent")
	event.Name = name
	event.Parent = remotesFolder
	return event
end

local showOfflineIncomeEvent = ensureRemoteEvent("ShowOfflineIncome")
local openStatShopEvent = ensureRemoteEvent("OpenStatShop")
local buyStatEvent = ensureRemoteEvent("BuyStat")
local updateCarryEvent = ensureRemoteEvent("UpdateCarry")
local playerDiedEvent = ensureRemoteEvent("PlayerDied")
local bankResultEvent = ensureRemoteEvent("BankResult")
local lavaWarningEvent = ensureRemoteEvent("LavaWarning")
local lavaCountdownEvent = ensureRemoteEvent("LavaCountdown")


-- Build sorted slot list from all floors
local allSlots = {}
for _, floor in ipairs(floorsFolder:GetChildren()) do
	if floor:IsA("Model") and floor.Name:sub(1, 5) == "Floor" then
		local floorRebirth = floor:FindFirstChild("RebirthRequired")
		local floorReq = floorRebirth and floorRebirth.Value or 0
		local slotsFolder = floor:FindFirstChild("Slots")
		if slotsFolder then
			for _, slot in ipairs(slotsFolder:GetChildren()) do
				if slot:IsA("Model") and slot.Name:sub(1, 4) == "Slot" then
					local slotNum = tonumber(slot.Name:sub(5))
					local slotRebirthVal = slot.Configuration and slot.Configuration:FindFirstChild("Rebirth")
					local slotReq = slotRebirthVal and slotRebirthVal.Value or 0
					table.insert(allSlots, {
						slot = slot,
						slotNumber = slotNum or 0,
						floorRebirthReq = floorReq,
						slotRebirthReq = slotReq,
					})
				end
			end
		end
	end
end
table.sort(allSlots, function(a, b) return a.slotNumber < b.slotNumber end)
print("Found " .. #allSlots .. " total slots across all floors")

-------------------------------------------------
-- PLAYER STATE
-------------------------------------------------
local playerData = {}
local playerHP = {} -- [player] = current HP
local playerCarry = {} -- [player] = { {name, mutation}, ... }

local function initPlayerData(player, loadedData)
	local base = loadedData or {}
	playerData[player] = {
		coins = base.coins or 0,
		rebirths = base.rebirths or 0,
		uncollected = 0,
		placed = {},
		totalIncome = 0,
		stats = base.stats or { health = 0, speed = 0, jump = 0 },
		lifetime = base.lifetime or { totalRuns = 0, deepestZone = 0, totalDeaths = 0, totalBanked = 0 },
		savedPlaced = base.placed or {},
	}
	playerCarry[player] = {}
	playerHP[player] = BASE_HP + (playerData[player].stats.health or 0) * HP_PER_TIER
end

local function getMaxHP(player)
	local data = playerData[player]
	if not data then return BASE_HP end
	return BASE_HP + (data.stats.health or 0) * HP_PER_TIER
end

local function getCarryCap(player)
	-- TODO: Check for Robux gamepass for +5
	return BrainrotConfig.BaseCarryCap
end

local function recalcIncome(player)
	local data = playerData[player]
	if not data then return end
	local total = 0
	for _, info in pairs(data.placed) do
		total = total + BrainrotConfig.GetFinalIncome(info.name, info.mutation)
	end
	data.totalIncome = total
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		local incStat = ls:FindFirstChild("Income")
		if incStat then incStat.Value = total end
	end
end

-------------------------------------------------
-- LEADERSTATS
-------------------------------------------------
local function setupLeaderstats(player)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local coins = Instance.new("IntValue")
	coins.Name = "Coins"
	coins.Value = 0
	coins.Parent = ls
	local income = Instance.new("IntValue")
	income.Name = "Income"
	income.Value = 0
	income.Parent = ls
	ls.Parent = player
end

local function updateCoinDisplay(player)
	local data = playerData[player]
	if not data then return end
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		local coinStat = ls:FindFirstChild("Coins")
		if coinStat then coinStat.Value = math.floor(data.coins) end
	end
end

-------------------------------------------------
-- ANIMATION SYSTEM
-------------------------------------------------
local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")
local animSavesFolder = ServerStorage:FindFirstChild("RBX_ANIMSAVES")
local animIdCache = {}

local animNameAliases = {
	["Fryuro"] = "b70_idle",
	["Burguro"] = "b58_idle",
	["DipperiChiperini"] = "b57_idle",
	["BallerinaCappuccina"] = "b01_rig",
	["CactoHipopotamo"] = "b02_rig",
	["TralaleritaTralala"] = "b26_rig",
	["BombardiniGusini"] = "b27_rig",
	["SigmaBoy"] = "b28_rig",
	["PeantJarro"] = "b43_idle",
	["RhinoToasterino"] = "b51_idle",
	["Madung"] = "b56_idle",
	["Guest666"] = "b59_idle",
	["1x1x1x1"] = "b60_idle",
	["W"] = "b61_idle",
	["L"] = "b62_idle",
	["Garamararamararaman"] = "b67_idle",
	["Cactus Pingu"] = "b71_idle",
}

local function findIdleKeyframeSequence(modelName)
	if not animSavesFolder then return nil end
	local namesToTry = {modelName}
	if not modelName:find("_Rig") then
		table.insert(namesToTry, modelName .. "_Rig")
	end
	local alias = animNameAliases[modelName]
	if alias then table.insert(namesToTry, alias) end

	for _, searchName in ipairs(namesToTry) do
		for _, container in ipairs(animSavesFolder:GetChildren()) do
			if container.Name == searchName then
				for _, child in ipairs(container:GetChildren()) do
					if child:IsA("KeyframeSequence") and child.Name:lower():find("idle") then
						return child
					end
				end
				for _, child in ipairs(container:GetChildren()) do
					if child:IsA("KeyframeSequence") then return child end
				end
			end
		end
	end
	return nil
end

local function playIdleAnimation(model)
	local modelName = model:GetAttribute("BrainrotName") or model.Name
	local configData = BrainrotConfig.Brainrots[modelName]
	local searchName = configData and configData.model or modelName

	local keyframeSeq = findIdleKeyframeSequence(searchName)

	if keyframeSeq then
		local contentId = animIdCache[keyframeSeq]
		if not contentId then
			local ok, result = pcall(function()
				return KeyframeSequenceProvider:RegisterKeyframeSequence(keyframeSeq)
			end)
			if ok and result then
				contentId = result
				animIdCache[keyframeSeq] = contentId
			end
		end

		if contentId then
			local animController = model:FindFirstChildOfClass("AnimationController")
			if not animController then
				animController = Instance.new("AnimationController")
				animController.Parent = model
			end
			local animator = animController:FindFirstChildOfClass("Animator")
			if not animator then
				animator = Instance.new("Animator")
				animator.Parent = animController
			end
			local anim = Instance.new("Animation")
			anim.AnimationId = contentId
			local ok, track = pcall(function()
				return animator:LoadAnimation(anim)
			end)
			if ok and track then
				track.Looped = true
				track:Play()
				return
			end
		end
	end

	-- Fallback: procedural bob + spin
	if not model.PrimaryPart then return end
	local baseCF = model.PrimaryPart.CFrame
	local startTime = tick()
	local speed = 1.5 + math.random() * 0.5
	task.spawn(function()
		while model and model.Parent do
			local t = (tick() - startTime) * speed
			local bobOffset = math.sin(t * 2) * 0.5
			local rotation = CFrame.Angles(0, math.rad(t * 30 % 360), 0)
			model:SetPrimaryPartCFrame(baseCF * CFrame.new(0, bobOffset, 0) * rotation)
			task.wait()
		end
	end)
end

-------------------------------------------------
-- MODEL HELPERS
-------------------------------------------------
local function positionModel(model, cf)
	if model:IsA("Model") then
		if not model.PrimaryPart then
			for _, child in ipairs(model:GetChildren()) do
				if child:IsA("MeshPart") or child:IsA("BasePart") then
					model.PrimaryPart = child
					break
				end
			end
		end
		if model.PrimaryPart then
			model:SetPrimaryPartCFrame(cf)
		end
	elseif model:IsA("BasePart") then
		model.CFrame = cf
	end
end

local function getModelHeight(model)
	if model:IsA("Model") then
		local _, size = model:GetBoundingBox()
		return size.Y
	end
	return 3
end

-------------------------------------------------
-- SLOT SYSTEM
-------------------------------------------------
local function findEmptySlot(player)
	local data = playerData[player]
	if not data then return nil end
	for _, entry in ipairs(allSlots) do
		local slotNum = entry.slotNumber
		if data.rebirths >= entry.floorRebirthReq and data.rebirths >= entry.slotRebirthReq then
			if not data.placed[slotNum] then
				return entry
			end
		end
	end
	return nil
end

local function placeInSlot(player, slotEntry, brainrotName, mutation)
	local data = playerData[player]
	if not data then return end
	local slot = slotEntry.slot
	local slotNum = slotEntry.slotNumber
	local spawnPart = slot:FindFirstChild("Spawn")
	if not spawnPart then return end

	local config = slot:FindFirstChild("Configuration")
	if config then
		local occupied = config:FindFirstChild("Occupied")
		if occupied then occupied.Value = true end
		local npcNameVal = slot.Decoration and slot.Decoration:FindFirstChild("Important")
			and slot.Decoration.Important:FindFirstChild("NPCName")
		if npcNameVal then
			npcNameVal.Value = BrainrotConfig.GetDisplayName(brainrotName, mutation)
		end
		local equippedVal = slot.Decoration and slot.Decoration:FindFirstChild("Important")
			and slot.Decoration.Important:FindFirstChild("Equipped")
		if equippedVal then equippedVal.Value = true end
	end

	local sourceModel = BrainrotConfig.GetModel(brainrotName, mutation)
	if not sourceModel then return end
	local model = sourceModel:Clone()
	model.Name = "Placed_" .. brainrotName
	model:SetAttribute("BrainrotName", brainrotName)
	model:SetAttribute("Mutation", mutation)
	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("BasePart") then
			desc.Anchored = true
			desc.CanCollide = false
		end
	end

	local modelHeight = getModelHeight(model)
	local targetCF = CFrame.new(spawnPart.Position + Vector3.new(0, modelHeight / 2, 0))
	local startCF = CFrame.new(spawnPart.Position + Vector3.new(0, 30 + modelHeight / 2, 0))
	model.Parent = slot
	positionModel(model, startCF)

	if model.PrimaryPart then
		local tween = TweenService:Create(
			model.PrimaryPart,
			TweenInfo.new(0.4, Enum.EasingStyle.Bounce),
			{CFrame = targetCF}
		)
		tween:Play()
		tween.Completed:Connect(function()
			playIdleAnimation(model)
		end)
	else
		playIdleAnimation(model)
	end

	data.placed[slotNum] = {
		name = brainrotName,
		mutation = mutation,
		model = model,
	}
	recalcIncome(player)
end

local function restoreBrainrotToSlot(player, slotEntry, brainrotName, mutation)
	local data = playerData[player]
	if not data then return end
	local slot = slotEntry.slot
	local slotNum = slotEntry.slotNumber
	local spawnPart = slot:FindFirstChild("Spawn")
	if not spawnPart then return end

	local config = slot:FindFirstChild("Configuration")
	if config then
		local occupied = config:FindFirstChild("Occupied")
		if occupied then occupied.Value = true end
		local npcNameVal = slot.Decoration and slot.Decoration:FindFirstChild("Important")
			and slot.Decoration.Important:FindFirstChild("NPCName")
		if npcNameVal then npcNameVal.Value = BrainrotConfig.GetDisplayName(brainrotName, mutation) end
		local equippedVal = slot.Decoration and slot.Decoration:FindFirstChild("Important")
			and slot.Decoration.Important:FindFirstChild("Equipped")
		if equippedVal then equippedVal.Value = true end
	end

	local sourceModel = BrainrotConfig.GetModel(brainrotName, mutation)
	if not sourceModel then return end
	local model = sourceModel:Clone()
	model.Name = "Placed_" .. brainrotName
	model:SetAttribute("BrainrotName", brainrotName)
	model:SetAttribute("Mutation", mutation)
	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("BasePart") then
			desc.Anchored = true
			desc.CanCollide = false
		end
	end
	local modelHeight = getModelHeight(model)
	local targetCF = CFrame.new(spawnPart.Position + Vector3.new(0, modelHeight / 2, 0))
	model.Parent = slot
	positionModel(model, targetCF)
	playIdleAnimation(model)

	data.placed[slotNum] = {
		name = brainrotName,
		mutation = mutation,
		model = model,
	}
end

local function restoreSavedBrainrots(player)
	local data = playerData[player]
	if not data or not data.savedPlaced then return end
	for slotNum, savedInfo in pairs(data.savedPlaced) do
		if savedInfo.name then
			for _, entry in ipairs(allSlots) do
				if entry.slotNumber == tonumber(slotNum) then
					data.placed[tonumber(slotNum)] = {
						name = savedInfo.name,
						mutation = savedInfo.mutation,
						model = nil,
					}
					restoreBrainrotToSlot(player, entry, savedInfo.name, savedInfo.mutation)
					break
				end
			end
		end
	end
	data.savedPlaced = nil
	recalcIncome(player)
	updateCoinDisplay(player)
	print("[DataManager] Restored brainrots for " .. player.Name)
end

-------------------------------------------------
-- CARRY SYSTEM
-------------------------------------------------
local function sendCarryUpdate(player)
	local carry = playerCarry[player] or {}
	local carryData = {}
	for _, item in ipairs(carry) do
		local brainrotData = BrainrotConfig.Brainrots[item.name]
		table.insert(carryData, {
			name = item.name,
			mutation = item.mutation,
			displayName = BrainrotConfig.GetDisplayName(item.name, item.mutation),
			rarity = brainrotData and brainrotData.rarity or "Common",
			income = BrainrotConfig.GetFinalIncome(item.name, item.mutation),
		})
	end
	updateCarryEvent:FireClient(player, carryData, getCarryCap(player))
end

local function addToCarry(player, brainrotName, mutation)
	local carry = playerCarry[player]
	if not carry then return false end
	if #carry >= getCarryCap(player) then return false end
	table.insert(carry, { name = brainrotName, mutation = mutation })
	sendCarryUpdate(player)
	return true
end

-------------------------------------------------
-- BANKING (auto-place when returning to safe zone)
-------------------------------------------------
local function bankCarry(player)
	local carry = playerCarry[player]
	local data = playerData[player]
	if not carry or not data or #carry == 0 then return end

	local banked = 0
	local lost = 0

	-- Reserve slots first, then stagger placements
	local placements = {}
	for i, item in ipairs(carry) do
		local slotEntry = findEmptySlot(player)
		if slotEntry then
			data.placed[slotEntry.slotNumber] = {
				name = item.name,
				mutation = item.mutation,
				model = nil,
			}
			table.insert(placements, { slotEntry = slotEntry, item = item })
			banked = banked + 1
		else
			lost = lost + 1
		end
	end

	-- Staggered slam animations
	for i, p in ipairs(placements) do
		task.delay(0.3 * (i - 1), function()
			placeInSlot(player, p.slotEntry, p.item.name, p.item.mutation)
		end)
	end

	-- Update lifetime stats
	data.lifetime.totalBanked = (data.lifetime.totalBanked or 0) + banked

	-- Clear carry
	playerCarry[player] = {}
	sendCarryUpdate(player)

	-- Tell client
	bankResultEvent:FireClient(player, banked, lost)

	if banked > 0 then
		print(player.Name .. " banked " .. banked .. " brainrots" .. (lost > 0 and (" (" .. lost .. " lost ? no slots)") or ""))
	end
end

-------------------------------------------------
-- HP / DAMAGE / DEATH
-------------------------------------------------
local playerDeathDebounce = {}

local function damagePlayer(player, amount)
	if not playerHP[player] then return end
	if playerDeathDebounce[player] then return end

	playerHP[player] = playerHP[player] - (amount or 1)

	if playerHP[player] <= 0 then
		playerDeathDebounce[player] = true
		playerHP[player] = 0

		local data = playerData[player]
		local carry = playerCarry[player]

		-- Drop carried brainrots at death location
		local character = player.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		local deathPos = hrp and hrp.Position or baseSpawnPart.Position

		if carry and #carry > 0 then
			for _, item in ipairs(carry) do
				-- Spawn a pickup at death location
				local offset = Vector3.new(math.random(-4, 4), 2, math.random(-4, 4))
				local dropPos = deathPos + offset

				local sourceModel = BrainrotConfig.GetModel(item.name, item.mutation)
				if sourceModel then
					local dropModel = sourceModel:Clone()
					dropModel.Name = "Drop_" .. item.name
					dropModel:SetAttribute("BrainrotName", item.name)
					dropModel:SetAttribute("Mutation", item.mutation)
					dropModel:SetAttribute("IsLootDrop", true)
					dropModel:SetAttribute("DropTime", tick())

					for _, desc in ipairs(dropModel:GetDescendants()) do
						if desc:IsA("BasePart") then
							desc.Anchored = true
							desc.CanCollide = false
						end
					end

					dropModel.Parent = dropsFolder
					positionModel(dropModel, CFrame.new(dropPos))

					-- Add glow to loot drops
					local rarityData = BrainrotConfig.Rarities[BrainrotConfig.Brainrots[item.name].rarity]
					if dropModel.PrimaryPart then
						local highlight = Instance.new("Highlight")
						highlight.FillColor = rarityData and rarityData.color or Color3.new(1, 1, 1)
						highlight.FillTransparency = 0.5
						highlight.OutlineColor = Color3.new(1, 1, 1)
						highlight.OutlineTransparency = 0
						highlight.Parent = dropModel
					end

					-- ProximityPrompt for pickup
					local promptPart = dropModel.PrimaryPart or dropModel:FindFirstChildWhichIsA("BasePart")
					if promptPart then
						local prompt = Instance.new("ProximityPrompt")
						prompt.ActionText = "Grab"
						prompt.ObjectText = BrainrotConfig.GetDisplayName(item.name, item.mutation)
						prompt.HoldDuration = 0
						prompt.MaxActivationDistance = 10
						prompt.Parent = promptPart

						prompt.Triggered:Connect(function(triggerPlayer)
							if not dropModel.Parent then return end
							local success = addToCarry(triggerPlayer, item.name, item.mutation)
							if success then
								dropModel:Destroy()

								-- Popup
								local trigChar = triggerPlayer.Character
								local trigHead = trigChar and trigChar:FindFirstChild("Head")
								if trigHead then
									local billboard = Instance.new("BillboardGui")
									billboard.Size = UDim2.new(0, 200, 0, 50)
									billboard.StudsOffset = Vector3.new(0, 3, 0)
									billboard.Adornee = trigHead
									billboard.Parent = trigHead
									local label = Instance.new("TextLabel")
									label.Size = UDim2.new(1, 0, 1, 0)
									label.BackgroundTransparency = 1
									label.Text = "LOOTED " .. BrainrotConfig.GetDisplayName(item.name, item.mutation) .. "!"
									label.TextColor3 = rarityData and rarityData.color or Color3.new(1,1,1)
									label.TextScaled = true
									label.Font = Enum.Font.FredokaOne
									label.Parent = billboard
									task.delay(1.5, function()
										if billboard.Parent then billboard:Destroy() end
									end)
								end
							end
						end)
					end

					-- Auto-despawn after LOOT_DROP_LIFETIME
					task.delay(LOOT_DROP_LIFETIME, function()
						if dropModel and dropModel.Parent then
							dropModel:Destroy()
						end
					end)
				end
			end

			-- Clear carry
			playerCarry[player] = {}
			sendCarryUpdate(player)
		end

		-- Update death stats
		if data then
			data.lifetime.totalDeaths = (data.lifetime.totalDeaths or 0) + 1
		end

		-- Kill the character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.Health = 0
		end

		-- Notify client
		playerDiedEvent:FireClient(player, #(carry or {}))

		-- Death skull marker
		if hrp then
			local skull = Instance.new("Part")
			skull.Name = "DeathMarker"
			skull.Size = Vector3.new(1, 1, 1)
			skull.Position = deathPos + Vector3.new(0, 5, 0)
			skull.Anchored = true
			skull.CanCollide = false
			skull.Transparency = 1
			skull.Parent = Workspace

			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.new(0, 60, 0, 60)
			bb.Adornee = skull
			bb.AlwaysOnTop = true
			bb.Parent = skull

			local skullLabel = Instance.new("TextLabel")
			skullLabel.Size = UDim2.new(1, 0, 1, 0)
			skullLabel.BackgroundTransparency = 1
			skullLabel.Text = "??"
			skullLabel.TextScaled = true
			skullLabel.Parent = bb
			task.delay(5, function()
				if skull.Parent then skull:Destroy() end
			end)
		end

		task.wait(1)
		playerDeathDebounce[player] = false
	end
end

-------------------------------------------------
-- SAFE ZONE DETECTION
-------------------------------------------------
local function isInSafeZone(player)
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not hrp then return true end -- default to safe
	local basePos = baseSpawnPart.Position
	local playerPos = hrp.Position
	local dist = ((playerPos.X - basePos.X)^2 + (playerPos.Z - basePos.Z)^2)^0.5
	return dist <= SAFE_ZONE_RADIUS
end

-- Track whether player was in safe zone last check (for transition detection)
local playerWasInSafe = {}

-------------------------------------------------
-- FIELD BRAINROT SPAWNING
-------------------------------------------------
-- FIELD BRAINROT SPAWNING (Chunk-based)
-------------------------------------------------
local SPAWN_CHANCE = 0.70 -- 70% chance a spawn point gets a brainrot
local RESPAWN_DELAY = 8 -- seconds before a collected spawn point can repopulate

local chunkSpawnPoints = {} -- { part, position, occupied (model ref or nil) }

local function gatherChunkSpawns()
	local function scanForSpawns(parent)
		for _, child in ipairs(parent:GetChildren()) do
			if child:IsA("BasePart") and (child.Name == "Spawn" or child.Name == "spawn") then
				table.insert(chunkSpawnPoints, {
					part = child,
					position = child.Position + Vector3.new(0, child.Size.Y / 2, 0),
					occupied = nil,
				})
			end
			if (child:IsA("Model") or child:IsA("Folder")) and child.Name ~= "design" then
				scanForSpawns(child)
			end
		end
	end

	-- Scan Chunk1/Chunk1Spawns (zones 1-6)
	local chunk1 = Workspace:FindFirstChild("Chunk1")
	if chunk1 then
		local spawnsFolder = chunk1:FindFirstChild("Chunk1Spawns")
		if spawnsFolder then
			scanForSpawns(spawnsFolder)
		else
			warn("[Field] No Chunk1Spawns folder found!")
		end
	else
		warn("[Field] No Chunk1 folder found!")
	end

	-- Scan Field/Zone*Spawns folders (zones 7-8, built by Zone7_8Builder)
	local fieldF = Workspace:FindFirstChild("Field")
	if fieldF then
		for _, child in ipairs(fieldF:GetChildren()) do
			if child:IsA("Folder") and child.Name:match("^Zone%d+Spawns$") then
				scanForSpawns(child)
			end
		end
	end


	print("[Field] Found " .. #chunkSpawnPoints .. " total spawn points")
end

local activeFieldBrainrots = {} -- track spawned field brainrots

local function spawnFieldBrainrot(spawnEntry)
	local position = spawnEntry.position


	-- Distance-based gradient roll (no hard zones)
	local basePos = baseSpawnPart.Position
	local dist = ((position.X - basePos.X)^2 + (position.Z - basePos.Z)^2)^0.5

	local brainrotName = BrainrotConfig.RollBrainrotFromDistance(dist)
	if not brainrotName then return end

	local mutation = BrainrotConfig.RollMutation()
	local sourceModel = BrainrotConfig.GetModel(brainrotName, mutation)
	if not sourceModel then return end

	local model = sourceModel:Clone()
	model.Name = "Field_" .. brainrotName
	model:SetAttribute("BrainrotName", brainrotName)
	model:SetAttribute("Mutation", mutation)
	model:SetAttribute("SpawnTime", tick())

	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("BasePart") then
			desc.Anchored = true
			desc.CanCollide = false
		end
	end

	model.Parent = fieldFolder
	positionModel(model, CFrame.new(position + Vector3.new(0, 2, 0)))

	-- Add rarity glow
	local brainrotData = BrainrotConfig.Brainrots[brainrotName]
	local rarityData = brainrotData and BrainrotConfig.Rarities[brainrotData.rarity]
	if rarityData and rarityData.glowEnabled and model.PrimaryPart then
		local highlight = Instance.new("Highlight")
		highlight.FillColor = rarityData.color
		highlight.FillTransparency = 0.7
		highlight.OutlineColor = rarityData.color
		highlight.OutlineTransparency = 0.3
		highlight.Parent = model
	end

	-- ProximityPrompt for pickup
	local promptPart = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
	if promptPart then
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Grab"
		prompt.ObjectText = BrainrotConfig.GetDisplayName(brainrotName, mutation)
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 8
		prompt.Parent = promptPart

		prompt.Triggered:Connect(function(triggerPlayer)
			if not model.Parent then return end
			local success = addToCarry(triggerPlayer, brainrotName, mutation)
			if success then
				-- Mark spawn point as empty, schedule respawn
				spawnEntry.occupied = nil
				task.delay(RESPAWN_DELAY, function()
					-- Respawn with 70% chance again
					if math.random() <= SPAWN_CHANCE then
						spawnFieldBrainrot(spawnEntry)
					else
						-- Try again shortly
						task.delay(RESPAWN_DELAY / 2, function()
							if not spawnEntry.occupied then
								spawnFieldBrainrot(spawnEntry)
							end
						end)
					end
				end)

				-- Fade out and destroy
				for _, part in ipairs(model:GetDescendants()) do
					if part:IsA("BasePart") then
						TweenService:Create(part, TweenInfo.new(0.2), {Transparency = 1}):Play()
					end
				end
				task.delay(0.25, function()
					if model.Parent then model:Destroy() end
				end)

				-- Popup over player head
				local trigChar = triggerPlayer.Character
				local trigHead = trigChar and trigChar:FindFirstChild("Head")
				if trigHead then
					local billboard = Instance.new("BillboardGui")
					billboard.Size = UDim2.new(0, 200, 0, 50)
					billboard.StudsOffset = Vector3.new(0, 3, 0)
					billboard.Adornee = trigHead
					billboard.Parent = trigHead
					local rarityColor = BrainrotConfig.GetColor(brainrotName)
					local displayName = BrainrotConfig.GetDisplayName(brainrotName, mutation)
					local label = Instance.new("TextLabel")
					label.Size = UDim2.new(1, 0, 1, 0)
					label.BackgroundTransparency = 1
					label.Text = "GRABBED " .. displayName .. "!"
					label.TextColor3 = rarityColor
					label.TextScaled = true
					label.Font = Enum.Font.FredokaOne
					label.Parent = billboard
					task.delay(1.5, function()
						if billboard.Parent then billboard:Destroy() end
					end)
				end
			end
		end)
	end

	-- Auto-bob animation
	playIdleAnimation(model)

	-- Track
	spawnEntry.occupied = model
	table.insert(activeFieldBrainrots, model)

	-- Despawn after timer (if nobody grabs it, respawn a new one)
	task.delay(FIELD_DESPAWN_TIME, function()
		if model and model.Parent then
			model:Destroy()
			spawnEntry.occupied = nil
			-- Respawn
			task.delay(2, function()
				if not spawnEntry.occupied and math.random() <= SPAWN_CHANCE then
					spawnFieldBrainrot(spawnEntry)
				end
			end)
		end
	end)
end

-- Initial population + respawn loop
task.spawn(function()
	-- Wait for Zone7_8Builder to finish creating zone spawns + lava extensions
	local waited = 0
	while not workspace:GetAttribute("Zone7_8Ready") and waited < 15 do
		task.wait(0.5)
		waited = waited + 0.5
	end
	if workspace:GetAttribute("Zone7_8Ready") then
		print("[Field] Zone7_8Builder ready, gathering all spawn points")
	else
		warn("[Field] Zone7_8Builder timed out, proceeding with Chunk1 only")
	end
	task.wait(1) -- extra buffer
	gatherChunkSpawns()


	-- Initial spawn pass: each point gets 70% chance
	for _, spawnEntry in ipairs(chunkSpawnPoints) do
		if math.random() <= SPAWN_CHANCE then
			spawnFieldBrainrot(spawnEntry)
		end
		task.wait() -- spread across frames to avoid lag spike
	end

	print("[Field] Initial spawn complete. " .. #activeFieldBrainrots .. " brainrots placed.")

	-- Periodic cleanup of dead references
	while true do
		task.wait(10)
		for i = #activeFieldBrainrots, 1, -1 do
			if not activeFieldBrainrots[i] or not activeFieldBrainrots[i].Parent then
				table.remove(activeFieldBrainrots, i)
			end
		end
	end
end)

-------------------------------------------------
-- JUMP BOOST PAD
-------------------------------------------------
local BOOST_DURATION = 20
local BOOST_SPEED_MULT = 2.0
local BOOST_JUMP_MULT = 2.0
local boostActive = {} -- [player] = true

local boostEvent = ensureRemoteEvent("BoostStarted")

local function setupBoostPads()
	local chunk1 = Workspace:FindFirstChild("Chunk1")
	if not chunk1 then return end
	local jumpBoost = chunk1:FindFirstChild("JumpBoost")
	if not jumpBoost then return end
	local boostPart = jumpBoost:FindFirstChild("BoostPart")
	if not boostPart then return end

	-- VFX on the pad
	local particleAttach = Instance.new("Attachment")
	particleAttach.Parent = boostPart

	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Color = ColorSequence.new(Color3.fromRGB(0, 255, 150), Color3.fromRGB(100, 255, 255))
	sparkles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.5),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparkles.Lifetime = NumberRange.new(0.5, 1.5)
	sparkles.Rate = 30
	sparkles.Speed = NumberRange.new(3, 8)
	sparkles.SpreadAngle = Vector2.new(30, 30)
	sparkles.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	sparkles.LightEmission = 0.8
	sparkles.Parent = particleAttach

	-- Upward arrows
	local arrows = Instance.new("ParticleEmitter")
	arrows.Color = ColorSequence.new(Color3.fromRGB(100, 255, 100))
	arrows.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(1, 0.3),
	})
	arrows.Lifetime = NumberRange.new(1, 2)
	arrows.Rate = 10
	arrows.Speed = NumberRange.new(5, 10)
	arrows.SpreadAngle = Vector2.new(5, 5)
	arrows.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.3),
		NumberSequenceKeypoint.new(1, 1),
	})
	arrows.LightEmission = 1
	arrows.Parent = particleAttach

	-- Glow on the pad
	local highlight = Instance.new("Highlight")
	highlight.FillColor = Color3.fromRGB(0, 255, 130)
	highlight.FillTransparency = 0.7
	highlight.OutlineColor = Color3.fromRGB(100, 255, 200)
	highlight.OutlineTransparency = 0.3
	highlight.Parent = boostPart

	-- PointLight
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(0, 255, 130)
	light.Brightness = 2
	light.Range = 20
	light.Parent = boostPart

	-- Touch detection
	boostPart.Touched:Connect(function(hit)
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		if not player then return end
		if boostActive[player] then return end

		local data = playerData[player]
		if not data then return end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not humanoid then return end

		boostActive[player] = true

		-- Calculate boosted values
		local baseSpeed = 16 * (1 + (data.stats.speed or 0) * 0.10)
		local baseJump = 7.2 * (1 + (data.stats.jump or 0) * 0.08)

		humanoid.WalkSpeed = baseSpeed * BOOST_SPEED_MULT
		humanoid.JumpHeight = baseJump * BOOST_JUMP_MULT

		-- Tell client to show timer bar
		boostEvent:FireClient(player, BOOST_DURATION)

		-- Player VFX (speed lines particle on character)
		local hrp = character:FindFirstChild("HumanoidRootPart")
		local playerParticle
		if hrp then
			local attach = Instance.new("Attachment")
			attach.Name = "BoostAttach"
			attach.Parent = hrp
			playerParticle = Instance.new("ParticleEmitter")
			playerParticle.Color = ColorSequence.new(Color3.fromRGB(100, 255, 150))
			playerParticle.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.3),
				NumberSequenceKeypoint.new(1, 0),
			})
			playerParticle.Lifetime = NumberRange.new(0.3, 0.6)
			playerParticle.Rate = 40
			playerParticle.Speed = NumberRange.new(1, 3)
			playerParticle.SpreadAngle = Vector2.new(180, 180)
			playerParticle.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.4),
				NumberSequenceKeypoint.new(1, 1),
			})
			playerParticle.LightEmission = 0.6
			playerParticle.Parent = attach
		end

		print(player.Name .. " activated boost! Speed=" .. humanoid.WalkSpeed .. " Jump=" .. humanoid.JumpHeight)

		task.delay(BOOST_DURATION, function()
			boostActive[player] = nil

			-- Restore normal stats (re-read in case they upgraded during boost)
			local d = playerData[player]
			if d then
				local char = player.Character
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if hum then
					hum.WalkSpeed = 16 * (1 + (d.stats.speed or 0) * 0.10)
					hum.JumpHeight = 7.2 * (1 + (d.stats.jump or 0) * 0.08)
				end
			end

			-- Remove player particle
			if hrp and hrp.Parent then
				local attach = hrp:FindFirstChild("BoostAttach")
				if attach then attach:Destroy() end
			end

			print(player.Name .. " boost expired.")
		end)
	end)

	print("[BoostPad] JumpBoost pad wired up with VFX")
end

setupBoostPads()

-------------------------------------------------
-- LAVA HAZARD SYSTEM
-------------------------------------------------
local LAVA_CYCLE_MIN = 15 -- min seconds between eruptions
local LAVA_CYCLE_MAX = 25 -- max seconds between eruptions
local LAVA_WARN_TIME = 5 -- seconds of flashing warning (with UI countdown)
local LAVA_RISE_TIME = 0.8 -- seconds to rise
local LAVA_PEAK_MIN = 5 -- min seconds at peak
local LAVA_PEAK_MAX = 10 -- max seconds at peak
local LAVA_FALL_TIME = 1.0 -- seconds to descend
local LAVA_PEAK_HEIGHT = 3.5 -- studs tall at peak
local LAVA_DAMAGE = 1 -- HP per touch tick
local LAVA_DAMAGE_TICK = 0.5 -- seconds between damage ticks

local lavaDamageDebounce = {} -- [player] = tick

-- OVERFLOW LAVA constants (must be before setupLavaHazard)
local OVERFLOW_CHANCE = 0.35
local OVERFLOW_STREAMS = 4
local OVERFLOW_STREAM_LENGTH = 60
local OVERFLOW_STREAM_WIDTH = 8
local OVERFLOW_GROW_TIME = 2.0
local OVERFLOW_HOLD_TIME = 6
local OVERFLOW_SHRINK_TIME = 1.5
local OVERFLOW_DAMAGE = 1
local OVERFLOW_DAMAGE_TICK = 0.5
local overflowDamageDebounce = {}
local overflowEvent = ensureRemoteEvent("LavaOverflow")



local function spawnOverflowStream(lavaPartRef, angle)
	local center = lavaPartRef.Position
	local halfX = lavaPartRef.Size.X / 2
	local halfZ = lavaPartRef.Size.Z / 2

	local dirX = math.cos(angle)
	local dirZ = math.sin(angle)
	local edgeX = center.X + dirX * halfX
	local edgeZ = center.Z + dirZ * halfZ
	local startPos = Vector3.new(edgeX, center.Y + 0.5, edgeZ)

	local stream = Instance.new("Part")
	stream.Name = "LavaOverflow"
	stream.Anchored = true
	stream.CanCollide = false
	stream.Material = Enum.Material.Neon
	stream.Color = Color3.fromRGB(255, 100, 0)
	stream.Transparency = 0.2
	stream.Size = Vector3.new(OVERFLOW_STREAM_WIDTH, 2, 1)
	stream.CFrame = CFrame.new(startPos) * CFrame.Angles(0, angle, 0)
	stream.Parent = Workspace

	local attach = Instance.new("Attachment")
	attach.Parent = stream
	local embers = Instance.new("ParticleEmitter")
	embers.Color = ColorSequence.new(Color3.fromRGB(255, 150, 0), Color3.fromRGB(255, 30, 0))
	embers.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.5),
		NumberSequenceKeypoint.new(1, 0),
	})
	embers.Lifetime = NumberRange.new(0.3, 0.8)
	embers.Rate = 25
	embers.Speed = NumberRange.new(2, 5)
	embers.SpreadAngle = Vector2.new(40, 40)
	embers.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	embers.LightEmission = 1
	embers.Parent = attach

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 80, 0)
	light.Brightness = 2
	light.Range = 15
	light.Parent = stream

	stream.Touched:Connect(function(hit)
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		if not player then return end
		if not playerHP[player] then return end
		local now = tick()
		local key = player.Name .. "_overflow"
		if overflowDamageDebounce[key] and (now - overflowDamageDebounce[key]) < OVERFLOW_DAMAGE_TICK then
			return
		end
		overflowDamageDebounce[key] = now
		damagePlayer(player, 9999)
	end)

	local targetLength = OVERFLOW_STREAM_LENGTH * (0.6 + math.random() * 0.4)
	local midPoint = startPos + Vector3.new(dirX, 0, dirZ) * (targetLength / 2)

	stream.CanCollide = true
	TweenService:Create(stream, TweenInfo.new(OVERFLOW_GROW_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(OVERFLOW_STREAM_WIDTH, 2, targetLength),
		CFrame = CFrame.new(midPoint) * CFrame.Angles(0, angle, 0),
	}):Play()

	task.wait(OVERFLOW_GROW_TIME)

	local holdStart = tick()
	while (tick() - holdStart) < OVERFLOW_HOLD_TIME do
		local t = tick() - holdStart
		local pulse = 0.5 + 0.5 * math.sin(t * 4)
		stream.Color = Color3.fromRGB(
			math.floor(220 + 35 * pulse),
			math.floor(60 + 40 * pulse),
			0
		)
		light.Brightness = 1.5 + pulse * 1.5
		task.wait(0.1)
	end

	embers.Rate = 0
	TweenService:Create(stream, TweenInfo.new(OVERFLOW_SHRINK_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Size = Vector3.new(OVERFLOW_STREAM_WIDTH, 2, 1),
		CFrame = CFrame.new(startPos) * CFrame.Angles(0, angle, 0),
		Transparency = 1,
	}):Play()
	TweenService:Create(light, TweenInfo.new(OVERFLOW_SHRINK_TIME), {Brightness = 0}):Play()

	task.wait(OVERFLOW_SHRINK_TIME + 0.2)
	stream:Destroy()
end

local function triggerOverflow(lavaPartRef)
	overflowEvent:FireAllClients()

	local angles = {}
	for i = 1, OVERFLOW_STREAMS do
		local baseAngle = (i / OVERFLOW_STREAMS) * math.pi * 2
		local jitter = (math.random() - 0.5) * (math.pi / OVERFLOW_STREAMS)
		table.insert(angles, baseAngle + jitter)
	end

	for _, angle in ipairs(angles) do
		task.spawn(function()
			task.wait(math.random() * 0.5)
			spawnOverflowStream(lavaPartRef, angle)
		end)
	end

	print("[Lava] Overflow triggered ? " .. OVERFLOW_STREAMS .. " streams")
end

local function setupLavaHazard()
	-- Gather ALL lava parts from Field folder
	local allLavaParts = {}
	local fieldF = Workspace:FindFirstChild("Field")
	if fieldF then
		local fl = fieldF:FindFirstChild("Lava")
		if fl then table.insert(allLavaParts, fl) end
		local fl2 = fieldF:FindFirstChild("Lava2")
		if fl2 then table.insert(allLavaParts, fl2) end
	end
	-- Also check Chunk1 for legacy lava
	local chunk1 = Workspace:FindFirstChild("Chunk1")
	if chunk1 then
		local cl = chunk1:FindFirstChild("Lava")
		if cl then table.insert(allLavaParts, cl) end
	end

	if #allLavaParts == 0 then
		warn("[Lava] No lava parts found!")
		return
	end

	local lavaPart = allLavaParts[1] -- primary lava for particles/light


	-- Store original properties for each lava part
	local lavaData = {}
	for _, lp in ipairs(allLavaParts) do
		local origPos = lp.Position
		local origSize = lp.Size
		-- Keep lava bottom 0.3 studs ABOVE BaseFloor top (Y=3) to prevent z-fighting
		local bottomY = origPos.Y - origSize.Y / 2 + 0.3
		lavaData[lp] = {
			dormantSize = Vector3.new(origSize.X, 1, origSize.Z),
			peakSize = Vector3.new(origSize.X, LAVA_PEAK_HEIGHT, origSize.Z),
			dormantPos = Vector3.new(origPos.X, bottomY + 0.5, origPos.Z),
			peakPos = Vector3.new(origPos.X, bottomY + LAVA_PEAK_HEIGHT / 2, origPos.Z),
		}
		-- Ensure dormant initial state
		lp.Size = lavaData[lp].dormantSize
		lp.Position = lavaData[lp].dormantPos
		lp.Transparency = 1
		lp.CanCollide = false
		lp.Material = Enum.Material.Neon
		lp.Color = Color3.fromRGB(255, 80, 0)
	end


	-- Add particle emitter on main lava part only
	local lavaAttach = lavaPart:FindFirstChild("LavaParticleAttach")
	if not lavaAttach then
		lavaAttach = Instance.new("Attachment")
		lavaAttach.Name = "LavaParticleAttach"
		lavaAttach.Parent = lavaPart
	end

	local lavaParticle = Instance.new("ParticleEmitter")
	lavaParticle.Color = ColorSequence.new(Color3.fromRGB(255, 120, 0), Color3.fromRGB(255, 40, 0))
	lavaParticle.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(1, 0),
	})
	lavaParticle.Lifetime = NumberRange.new(0.5, 1.5)
	lavaParticle.Rate = 0
	lavaParticle.Speed = NumberRange.new(3, 8)
	lavaParticle.SpreadAngle = Vector2.new(60, 60)
	lavaParticle.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.3),
		NumberSequenceKeypoint.new(1, 1),
	})
	lavaParticle.LightEmission = 1
	lavaParticle.Parent = lavaAttach

	local lavaLight = Instance.new("PointLight")
	lavaLight.Color = Color3.fromRGB(255, 80, 0)
	lavaLight.Brightness = 0
	lavaLight.Range = 40
	lavaLight.Parent = lavaPart

	local lavaActive = false

	-- Damage on touch for ALL lava parts
	for _, lp in ipairs(allLavaParts) do
		lp.Touched:Connect(function(hit)
			if not lavaActive then return end
			local player = Players:GetPlayerFromCharacter(hit.Parent)
			if not player then return end
			if not playerHP[player] then return end
			local now = tick()
			if lavaDamageDebounce[player] and (now - lavaDamageDebounce[player]) < LAVA_DAMAGE_TICK then
				return
			end
			lavaDamageDebounce[player] = now
			damagePlayer(player, 9999)
		end)
	end

	-- Eruption cycle
	task.spawn(function()
		task.wait(5)

		while true do
			local cooldown = LAVA_CYCLE_MIN + math.random() * (LAVA_CYCLE_MAX - LAVA_CYCLE_MIN)
			-- Tell clients to show countdown timer
			lavaCountdownEvent:FireAllClients(cooldown)
			task.wait(cooldown)

			-- === PHASE 1: WARNING FLASH ===
			lavaWarningEvent:FireAllClients(LAVA_WARN_TIME)
			local flashStart = tick()
			local flashCount = 0
			while (tick() - flashStart) < LAVA_WARN_TIME do
				flashCount = flashCount + 1
				local flashOn = (flashCount % 2 == 0)
				for _, lp in ipairs(allLavaParts) do
					lp.Transparency = flashOn and 0.3 or 0.8
					lp.Color = flashOn and Color3.fromRGB(255, 50, 0) or Color3.fromRGB(255, 150, 0)
				end
				lavaLight.Brightness = flashOn and 1.5 or 0.3
				task.wait(0.15)
			end

			-- === PHASE 2: RISE ===
			lavaActive = true
			lavaParticle.Rate = 50
			lavaLight.Brightness = 3
			for _, lp in ipairs(allLavaParts) do
				lp.CanCollide = true
				lp.Transparency = 0.1
				lp.Color = Color3.fromRGB(255, 80, 0)
				TweenService:Create(lp, TweenInfo.new(LAVA_RISE_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Size = lavaData[lp].peakSize,
					Position = lavaData[lp].peakPos,
					Transparency = 0,
				}):Play()
			end
			task.wait(LAVA_RISE_TIME)

			-- === PHASE 3: PEAK ===
			local peakDuration = LAVA_PEAK_MIN + math.random() * (LAVA_PEAK_MAX - LAVA_PEAK_MIN)
			local peakStart = tick()
			while (tick() - peakStart) < peakDuration do
				local t = tick() - peakStart
				local pulse = 0.5 + 0.5 * math.sin(t * 3)
				for _, lp in ipairs(allLavaParts) do
					lp.Color = Color3.fromRGB(
						math.floor(200 + 55 * pulse),
						math.floor(40 + 40 * pulse),
						0
					)
				end
				lavaLight.Brightness = 2 + pulse * 2
				task.wait(0.1)
			end

			-- === PHASE 3.5: OVERFLOW CHANCE ===
			if math.random() <= OVERFLOW_CHANCE then
				triggerOverflow(lavaPart)
				task.wait(OVERFLOW_GROW_TIME + OVERFLOW_HOLD_TIME)
			end

			-- === PHASE 4: DESCEND ===
			lavaParticle.Rate = 0
			for _, lp in ipairs(allLavaParts) do
				TweenService:Create(lp, TweenInfo.new(LAVA_FALL_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					Size = lavaData[lp].dormantSize,
					Position = lavaData[lp].dormantPos,
					Transparency = 1,
				}):Play()
			end
			TweenService:Create(lavaLight, TweenInfo.new(LAVA_FALL_TIME), {
				Brightness = 0,
			}):Play()
			task.wait(LAVA_FALL_TIME)

			lavaActive = false
			for _, lp in ipairs(allLavaParts) do
				lp.CanCollide = false
				lp.Transparency = 1
			end
		end
	end)

	print("[Lava] Hazard system active ? " .. #allLavaParts .. " lava parts, cycle every " .. LAVA_CYCLE_MIN .. "-" .. LAVA_CYCLE_MAX .. "s")
end






-- Wait for Zone7_8Builder before setting up lava (so Lava2 exists)
task.spawn(function()
	local waited = 0
	while not workspace:GetAttribute("Zone7_8Ready") and waited < 15 do
		task.wait(0.5)
		waited = waited + 0.5
	end
	setupLavaHazard()
end)




-------------------------------------------------
-- STAT SHOP
-------------------------------------------------
local function buildStatShopData(player)
	local data = playerData[player]
	if not data then return {}, 0 end
	local statData = {}
	for statName, config in pairs(BrainrotConfig.StatUpgrades or {}) do
		local key = string.lower(statName)
		local tier = data.stats[key] or 0
		statData[statName] = {
			tier = tier,
			maxTier = config.maxTier,
			cost = BrainrotConfig.GetUpgradeCost(statName, tier),
			description = config.description,
			icon = config.icon,
		}
	end
	return statData, math.floor(data.coins)
end

buyStatEvent.OnServerEvent:Connect(function(player, statName)
	local data = playerData[player]
	if not data then return end
	if type(statName) ~= "string" then return end
	if not BrainrotConfig.StatUpgrades[statName] then return end

	local key = string.lower(statName)
	if data.stats[key] == nil then return end

	local currentTier = data.stats[key] or 0
	local cost = BrainrotConfig.GetUpgradeCost(statName, currentTier)
	if not cost then
		local statData, coins = buildStatShopData(player)
		openStatShopEvent:FireClient(player, statData, coins)
		return
	end
	if data.coins < cost then
		local statData, coins = buildStatShopData(player)
		openStatShopEvent:FireClient(player, statData, coins)
		return
	end

	data.coins = data.coins - cost
	data.stats[key] = currentTier + 1
	updateCoinDisplay(player)

	local statData, coins = buildStatShopData(player)
	openStatShopEvent:FireClient(player, statData, coins)

	print(player.Name .. " upgraded " .. statName .. " to tier " .. (currentTier + 1) .. " for $" .. cost)

	-- Apply stat immediately
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		if key == "speed" then
			humanoid.WalkSpeed = 16 * (1 + data.stats.speed * 0.10)
		elseif key == "jump" then
			humanoid.JumpHeight = 7.2 * (1 + data.stats.jump * 0.08)
		end
	end

	-- Update max HP if health was upgraded
	if key == "health" then
		playerHP[player] = getMaxHP(player)
	end
end)

-------------------------------------------------
-- COLLECT ZONE
-------------------------------------------------
local collectDebounce = {}

collectZone.Touched:Connect(function(hit)
	local player = Players:GetPlayerFromCharacter(hit.Parent)
	if not player then return end
	if collectDebounce[player] then return end
	local data = playerData[player]
	if not data then return end
	if data.uncollected < 1 then return end

	collectDebounce[player] = true
	local amount = math.floor(data.uncollected)
	data.coins = data.coins + amount
	data.uncollected = data.uncollected - amount
	updateCoinDisplay(player)

	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	if head then
		local billboard = Instance.new("BillboardGui")
		billboard.Size = UDim2.new(0, 200, 0, 50)
		billboard.StudsOffset = Vector3.new(0, 4, 0)
		billboard.Adornee = head
		billboard.Parent = head
		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, 0, 1, 0)
		label.BackgroundTransparency = 1
		label.Text = "+$" .. tostring(amount)
		label.TextColor3 = Color3.fromRGB(85, 255, 85)
		label.TextScaled = true
		label.Font = Enum.Font.FredokaOne
		label.Parent = billboard
		task.delay(1.5, function()
			if billboard.Parent then billboard:Destroy() end
		end)
	end

	task.wait(0.5)
	collectDebounce[player] = false
end)

-------------------------------------------------
-- INCOME TICK LOOP
-------------------------------------------------
task.spawn(function()
	while true do
		task.wait(INCOME_TICK_RATE)
		for player, data in pairs(playerData) do
			if data.totalIncome > 0 and player.Parent then
				data.uncollected = data.uncollected + data.totalIncome * INCOME_TICK_RATE
			end
		end
	end
end)

-------------------------------------------------
-- SAFE ZONE / BANKING CHECK LOOP
-------------------------------------------------
task.spawn(function()
	while true do
		task.wait(0.5)
		for _, player in ipairs(Players:GetPlayers()) do
			local inSafe = isInSafeZone(player)
			local wasInSafe = playerWasInSafe[player]

			if inSafe and not wasInSafe then
				-- Just entered safe zone ? bank carry
				local carry = playerCarry[player]
				if carry and #carry > 0 then
					bankCarry(player)
				end
				-- Reset HP on entering safe zone
				playerHP[player] = getMaxHP(player)
			end

			playerWasInSafe[player] = inSafe
		end
	end
end)

-------------------------------------------------
-- PLAYER SETUP
-------------------------------------------------
local shopFolder = Workspace:FindFirstChild("Shop")
if shopFolder then
	local shopNPC = shopFolder:FindFirstChild("theobbyiest")
	local shopPrompt = shopNPC and shopNPC:FindFirstChild("Shop")
	if shopPrompt and shopPrompt:IsA("ProximityPrompt") then
		shopPrompt.Triggered:Connect(function(player)
			local statData, coins = buildStatShopData(player)
			openStatShopEvent:FireClient(player, statData, coins)
		end)
	end
end

Players.PlayerAdded:Connect(function(player)
	local loadedData, offlineEarned = DataManager.Load(player)
	initPlayerData(player, loadedData)
	setupLeaderstats(player)
	updateCoinDisplay(player)
	playerWasInSafe[player] = true -- start in safe zone

	local isFirstChar = true

	player.CharacterAdded:Connect(function(character)
		local data = playerData[player]
		playerCarry[player] = {}

		local hrp = character:WaitForChild("HumanoidRootPart")
		task.wait(0.5)
		hrp.CFrame = CFrame.new(baseSpawnPart.Position + Vector3.new(0, 3, 0))

		-- Apply stats
		if data then
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid.WalkSpeed = 16 * (1 + (data.stats.speed or 0) * 0.10)
				humanoid.JumpHeight = 7.2 * (1 + (data.stats.jump or 0) * 0.08)
			end
			-- Reset HP
			playerHP[player] = getMaxHP(player)
		end

		-- Send empty carry update
		sendCarryUpdate(player)

		if isFirstChar then
			isFirstChar = false
			restoreSavedBrainrots(player)

			if offlineEarned > 0 then
				task.delay(1, function()
					showOfflineIncomeEvent:FireClient(player, offlineEarned)
				end)
			end
		end
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	local data = playerData[player]
	if data then
		DataManager.Save(player, data)
	end

	-- Clean up placed models
	if data then
		for slotNum, info in pairs(data.placed) do
			if info.model and info.model.Parent then
				info.model:Destroy()
			end
			for _, entry in ipairs(allSlots) do
				if entry.slotNumber == slotNum then
					local config = entry.slot:FindFirstChild("Configuration")
					if config then
						local occ = config:FindFirstChild("Occupied")
						if occ then occ.Value = false end
					end
				end
			end
		end
	end

	playerData[player] = nil
	playerCarry[player] = nil
	playerHP[player] = nil
	playerWasInSafe[player] = nil
	playerDeathDebounce[player] = nil
	collectDebounce[player] = nil
end)

game:BindToClose(function()
	for player, data in pairs(playerData) do
		task.spawn(function()
			DataManager.Save(player, data)
		end)
	end
	task.wait(3)
end)

print("Survive for Brainrots loaded! (Carry + Field + HP/Death + Banking)")
