--[[
	BrainrotConfig
	The spine of the game. Every system reads from this.

	Models live in ServerStorage.Brainrots.[Mutation].[ModelName]
	Normal = base model (no particles)
	Others = themed recolors with particle effects

	To add a new brainrot:
	1. Add entry to Brainrots table below
	2. Done - field spawning, base, shop, trading all inherit automatically
]]

local BrainrotConfig = {}

BrainrotConfig.Rarities = {
	Common = {
		order = 1,
		color = Color3.fromRGB(200, 200, 200),
		incomeRange = {10, 99},
		costMultiplier = 5,
		spawnWeight = 40,
		glowEnabled = false,
	},
	Uncommon = {
		order = 2,
		color = Color3.fromRGB(0, 200, 0),
		incomeRange = {100, 999},
		costMultiplier = 6,
		spawnWeight = 25,
		glowEnabled = false,
	},
	Rare = {
		order = 3,
		color = Color3.fromRGB(0, 120, 255),
		incomeRange = {1000, 9999},
		costMultiplier = 7,
		spawnWeight = 15,
		glowEnabled = true,
	},
	Epic = {
		order = 4,
		color = Color3.fromRGB(180, 0, 255),
		incomeRange = {10000, 49999},
		costMultiplier = 8,
		spawnWeight = 10,
		glowEnabled = true,
	},
	Legendary = {
		order = 5,
		color = Color3.fromRGB(255, 200, 0),
		incomeRange = {50000, 99999},
		costMultiplier = 9,
		spawnWeight = 5,
		glowEnabled = true,
	},
	Mythic = {
		order = 6,
		color = Color3.fromRGB(255, 50, 50),
		incomeRange = {100000, 999999},
		costMultiplier = 10,
		spawnWeight = 1,
		glowEnabled = true,
	},
}

BrainrotConfig.Mutations = {
	Normal = { multiplier = 1.0, chance = 0.70, namePrefix = "", folder = "Normal" },
	Gold = { multiplier = 1.5, chance = 0.12, namePrefix = "Gold", folder = "gold" },
	Saphire = { multiplier = 2.0, chance = 0.07, namePrefix = "Saphire", folder = "Saphire" },
	Purple = { multiplier = 2.5, chance = 0.05, namePrefix = "Purple", folder = "Purple" },
	Green = { multiplier = 3.0, chance = 0.03, namePrefix = "Green", folder = "Green" },
	Red = { multiplier = 4.0, chance = 0.02, namePrefix = "Red", folder = "red" },
	MidnightBlue = { multiplier = 5.0, chance = 0.01, namePrefix = "Midnight", folder = "MidnightBlue" },
}

BrainrotConfig.MutationOrder = {"Normal", "Gold", "Saphire", "Purple", "Green", "Red", "MidnightBlue"}

BrainrotConfig.RarityGradient = {
	Common = { base = 100, peak = 30, peakDist = 200 },
	Uncommon = { base = 10, peak = 50, peakDist = 400 },
	Rare = { base = 1, peak = 40, peakDist = 700 },
	Epic = { base = 0, peak = 30, peakDist = 1100 },
	Legendary = { base = 0, peak = 15, peakDist = 1600 },
	Mythic = { base = 0, peak = 5, peakDist = 2200 },
}

BrainrotConfig.StatUpgrades = {
	Health = {
		description = "Extra hits before death",
		maxTier = 10,
		costs = {500, 2500, 10000, 50000, 200000, 750000, 2500000, 7500000, 15000000, 35000000},
		icon = "HP",
	},
	Speed = {
		description = "Faster movement speed",
		maxTier = 10,
		costs = {500, 2500, 10000, 50000, 200000, 750000, 2500000, 7500000, 15000000, 35000000},
		icon = "SPD",
	},
	Jump = {
		description = "Higher jump height",
		maxTier = 10,
		costs = {500, 2500, 10000, 50000, 200000, 750000, 2500000, 7500000, 15000000, 35000000},
		icon = "JMP",
	},
}

BrainrotConfig.BaseCarryCap = 5
BrainrotConfig.GamepassCarryCap = 10

BrainrotConfig.Brainrots = {
	["BallerinaCappuccina"] = { rarity = "Common", income = 15, model = "BallerinaCappuccina", tradeable = true, event = nil },
	["Spaghetti_Tualetti_Rig"] = { rarity = "Common", income = 20, model = "Spaghetti_Tualetti_Rig", tradeable = true, event = nil },
	["Skibidi_Toilet_Rig"] = { rarity = "Common", income = 25, model = "Skibidi_Toilet_Rig", tradeable = true, event = nil },
	["CactoHipopotamo"] = { rarity = "Common", income = 30, model = "CactoHipopotamo", tradeable = true, event = nil },
	["Dragonfrutina_Dolphinita_Rig"] = { rarity = "Common", income = 40, model = "Dragonfrutina_Dolphinita_Rig", tradeable = true, event = nil },
	["RinooccioVerdini_Rig"] = { rarity = "Common", income = 50, model = "RinooccioVerdini_Rig", tradeable = true, event = nil },
	["Burguro"] = { rarity = "Common", income = 55, model = "Burguro", tradeable = true, event = nil },
	["Fryuro"] = { rarity = "Common", income = 60, model = "Fryuro", tradeable = true, event = nil },
	["DipperiChiperini"] = { rarity = "Common", income = 70, model = "DipperiChiperini", tradeable = true, event = nil },
	["TralaleritaTralala"] = { rarity = "Common", income = 80, model = "TralaleritaTralala", tradeable = true, event = nil },
	["PestoMortioni_Rig"] = { rarity = "Uncommon", income = 200, model = "PestoMortioni_Rig", tradeable = true, event = nil },
	["John_Pork_Rig"] = { rarity = "Uncommon", income = 350, model = "John_Pork_Rig", tradeable = true, event = nil },
	["RhinoToasterino"] = { rarity = "Uncommon", income = 500, model = "RhinoToasterino", tradeable = true, event = nil },
	["Noob_Cactus_Rig"] = { rarity = "Uncommon", income = 750, model = "Noob_Cactus_Rig", tradeable = true, event = nil },
	["Compactoroni_Diskaloni_Rig"] = { rarity = "Uncommon", income = 900, model = "Compactoroni_Diskaloni_Rig", tradeable = true, event = nil },
	["Bottellini_Rig"] = { rarity = "Rare", income = 2000, model = "Bottellini_Rig", tradeable = true, event = nil },
	["CORN_SHAHUR_Rig"] = { rarity = "Rare", income = 4000, model = "CORN_SHAHUR_Rig", tradeable = true, event = nil },
	["Castlino_Fortini_Rig"] = { rarity = "Rare", income = 7000, model = "Castlino_Fortini_Rig", tradeable = true, event = nil },
	["Calculino_Rig"] = { rarity = "Epic", income = 25000, model = "Calculino_Rig", tradeable = true, event = nil },
}

function BrainrotConfig.GetCost(brainrotName)
	local data = BrainrotConfig.Brainrots[brainrotName]
	if not data then return 0 end
	local rarityData = BrainrotConfig.Rarities[data.rarity]
	if not rarityData then return 0 end
	return data.income * rarityData.costMultiplier
end

function BrainrotConfig.GetColor(brainrotName)
	local data = BrainrotConfig.Brainrots[brainrotName]
	if not data then return Color3.new(1, 1, 1) end
	return BrainrotConfig.Rarities[data.rarity].color
end

function BrainrotConfig.GetRaritiesSorted()
	local sorted = {}
	for name, data in pairs(BrainrotConfig.Rarities) do
		table.insert(sorted, {name = name, data = data})
	end
	table.sort(sorted, function(a, b) return a.data.order < b.data.order end)
	return sorted
end

function BrainrotConfig.RollMutation()
	local roll = math.random()
	local cumulative = 0
	for _, mutName in ipairs(BrainrotConfig.MutationOrder) do
		local data = BrainrotConfig.Mutations[mutName]
		cumulative = cumulative + data.chance
		if roll <= cumulative then
			return mutName
		end
	end
	return "Normal"
end

function BrainrotConfig.GetFinalIncome(brainrotName, mutation)
	local data = BrainrotConfig.Brainrots[brainrotName]
	if not data then return 0 end
	local mutData = BrainrotConfig.Mutations[mutation or "Normal"]
	return math.floor(data.income * mutData.multiplier)
end

function BrainrotConfig.GetClaimCost(brainrotName, mutation)
	local data = BrainrotConfig.Brainrots[brainrotName]
	if not data then return 0 end
	local rarityData = BrainrotConfig.Rarities[data.rarity]
	if not rarityData then return 0 end
	local finalIncome = BrainrotConfig.GetFinalIncome(brainrotName, mutation)
	return finalIncome * rarityData.costMultiplier
end

function BrainrotConfig.GetUpgradeCost(statName, currentTier)
	local stat = BrainrotConfig.StatUpgrades[statName]
	if not stat then return nil end
	if currentTier >= stat.maxTier then return nil end
	return stat.costs[currentTier + 1]
end

function BrainrotConfig.GetModel(brainrotName, mutation)
	local data = BrainrotConfig.Brainrots[brainrotName]
	if not data then return nil end
	local mutData = BrainrotConfig.Mutations[mutation or "Normal"]
	if not mutData then return nil end

	local brainrotsFolder = game:GetService("ServerStorage"):FindFirstChild("Brainrots")
	if not brainrotsFolder then return nil end

	local mutFolder = brainrotsFolder:FindFirstChild(mutData.folder)
	if not mutFolder then return nil end

	return mutFolder:FindFirstChild(data.model)
end

function BrainrotConfig.GetDisplayName(brainrotName, mutation)
	local data = BrainrotConfig.Brainrots[brainrotName]
	if not data then return brainrotName end
	local mutData = BrainrotConfig.Mutations[mutation or "Normal"]
	if mutData.namePrefix == "" then
		return brainrotName
	end
	return mutData.namePrefix .. " " .. brainrotName
end

function BrainrotConfig.GetBrainrotsByRarity(rarityName)
	local pool = {}
	for name, data in pairs(BrainrotConfig.Brainrots) do
		if data.rarity == rarityName and data.event == nil then
			table.insert(pool, name)
		end
	end
	return pool
end

function BrainrotConfig.RollRarityFromDistance(distance)
	local weights = {}
	local totalWeight = 0

	for rarityName, curve in pairs(BrainrotConfig.RarityGradient) do
		local t = math.clamp(distance / curve.peakDist, 0, 1)
		local weight = curve.base + (curve.peak - curve.base) * t

		if weight > 0 then
			weights[rarityName] = weight
			totalWeight = totalWeight + weight
		end
	end

	if totalWeight == 0 then return "Common" end

	local roll = math.random() * totalWeight
	local cumulative = 0
	for rarityName, weight in pairs(weights) do
		cumulative = cumulative + weight
		if roll <= cumulative then
			return rarityName
		end
	end

	return "Common"
end

function BrainrotConfig.RollBrainrotFromDistance(distance)
	local rarity = BrainrotConfig.RollRarityFromDistance(distance)

	local pool = BrainrotConfig.GetBrainrotsByRarity(rarity)
	if #pool == 0 then
		pool = BrainrotConfig.GetBrainrotsByRarity("Common")
	end
	if #pool == 0 then return nil end

	return pool[math.random(#pool)]
end

return BrainrotConfig
