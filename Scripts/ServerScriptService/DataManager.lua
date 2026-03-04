-- DataManager
-- Handles DataStore persistence for Survive for Brainrots
-- Load on join, save on leave + BindToClose

local DataStoreService = game:GetService("DataStoreService")
local BrainrotConfig = require(game.ReplicatedStorage.Config.BrainrotConfig)

local DataManager = {}

local STORE_KEY_PREFIX = "player_"
local STORE_NAME = "PlayerData_v1"
local playerStore = DataStoreService:GetDataStore(STORE_NAME)

local function getDefaults()
	return {
		coins = 0,
		rebirths = 0,
		placed = {},
		lastLogout = nil,
		stats = { health = 0, speed = 0, jump = 0 },
		lifetime = { totalRuns = 0, deepestZone = 0, totalDeaths = 0, totalBanked = 0 },
	}
end

local function applyDefaults(data)
	local defaults = getDefaults()
	for k, v in pairs(defaults) do
		if data[k] == nil then
			if type(v) == "table" then
				data[k] = {}
				for k2, v2 in pairs(v) do
					data[k][k2] = v2
				end
			else
				data[k] = v
			end
		elseif type(v) == "table" and type(data[k]) == "table" then
			for k2, v2 in pairs(v) do
				if data[k][k2] == nil then
					data[k][k2] = v2
				end
			end
		end
	end

	if data.stats and data.stats.grab ~= nil then
		if data.stats.jump == nil or data.stats.jump == 0 then
			data.stats.jump = data.stats.grab
		end
		data.stats.grab = nil
	end

	data.unclaimed = nil

	if data.lifetime then
		if data.lifetime.deepestChunk then
			data.lifetime.deepestZone = data.lifetime.deepestZone or data.lifetime.deepestChunk
			data.lifetime.deepestChunk = nil
		end
		if data.lifetime.totalRounds then
			data.lifetime.totalRuns = data.lifetime.totalRuns or data.lifetime.totalRounds
			data.lifetime.totalRounds = nil
		end
		if data.lifetime.totalStolen then
			data.lifetime.totalStolen = nil
		end
		if data.lifetime.totalTraded then
			data.lifetime.totalTraded = nil
		end
	end

	data.deepestChunk = nil
	data.survivalStreakBest = nil

	return data
end

function DataManager.CalculateOfflineIncome(data)
	if not data.lastLogout then return 0 end
	local timeDelta = os.time() - data.lastLogout
	if timeDelta <= 0 then return 0 end

	local totalIncome = 0
	for _, entry in pairs(data.placed) do
		if entry.name and entry.mutation then
			local ok, income = pcall(BrainrotConfig.GetFinalIncome, entry.name, entry.mutation)
			if ok and income then
				totalIncome = totalIncome + income
			end
		end
	end

	return math.floor(totalIncome * timeDelta)
end

function DataManager.Load(player)
	local key = STORE_KEY_PREFIX .. player.UserId
	local ok, result = pcall(function()
		return playerStore:GetAsync(key)
	end)

	if not ok then
		warn("[DataManager] Load FAILED for " .. player.Name .. ": " .. tostring(result))
		return getDefaults(), 0
	end

	if result == nil then
		return getDefaults(), 0
	end

	result = applyDefaults(result)

	local offlineEarned = DataManager.CalculateOfflineIncome(result)
	result.coins = (result.coins or 0) + offlineEarned

	return result, offlineEarned
end

local function buildSaveTable(runtimeData)
	local saveData = {
		coins = math.floor((runtimeData.coins or 0) + (runtimeData.uncollected or 0)),
		rebirths = runtimeData.rebirths or 0,
		lastLogout = os.time(),
		stats = runtimeData.stats or { health = 0, speed = 0, jump = 0 },
		lifetime = runtimeData.lifetime or { totalRuns = 0, deepestZone = 0, totalDeaths = 0, totalBanked = 0 },
		placed = {},
	}

	for slotNum, info in pairs(runtimeData.placed or {}) do
		if info.name then
			saveData.placed[slotNum] = {
				name = info.name,
				mutation = info.mutation,
			}
		end
	end

	return saveData
end

function DataManager.Save(player, runtimeData)
	if not runtimeData then
		warn("[DataManager] Save called with nil data for " .. player.Name)
		return
	end

	local key = STORE_KEY_PREFIX .. player.UserId
	local saveData = buildSaveTable(runtimeData)

	local ok, err = pcall(function()
		playerStore:SetAsync(key, saveData)
	end)

	if not ok then
		warn("[DataManager] Save FAILED for " .. player.Name .. ": " .. tostring(err))
	else
		local placedCount = 0
		for _ in pairs(saveData.placed) do placedCount = placedCount + 1 end
		print("[DataManager] Saved " .. player.Name .. " ($" .. saveData.coins .. " coins, " .. placedCount .. " placed)")
	end
end

return DataManager
