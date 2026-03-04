# Stat Upgrades Shop — Implementation Spec

## Overview
Player walks up to the NPC shopkeeper at `game.Workspace.Shop.theobbyiest`, triggers the ProximityPrompt named `Shop`, and a stat upgrade UI opens. Three stats: Health, Speed, Grab. 10 tiers each, exponential cost curve.

## What Each Stat Does
- **Health**: Extra hits before death in dropper. Tier 0 = 1 hit kill. Each tier adds +1 hit point. Tier 10 = 11 hits before death.
- **Speed**: Lateral movement control while falling. Tier 0 = base. Each tier adds +10% move speed. Tier 10 = 2x base speed.
- **Grab**: Claim radius for brainrots in the dropper. Tier 0 = base touch range. Each tier adds +8% grab range. Tier 10 = 1.8x base range.

## Cost Curve (Exponential)
From GDD: total to max one stat ≈ $36,665,500. 10 tiers.

| Tier | Cost to Upgrade | Cumulative |
|------|----------------|------------|
| 1    | 500            | 500        |
| 2    | 2,500          | 3,000      |
| 3    | 10,000         | 13,000     |
| 4    | 50,000         | 63,000     |
| 5    | 200,000        | 263,000    |
| 6    | 750,000        | 1,013,000  |
| 7    | 2,500,000      | 3,513,000  |
| 8    | 7,500,000      | 11,013,000 |
| 9    | 15,000,000     | 26,013,000 |
| 10   | 35,000,000     | 61,013,000 |

Total to max all three: ~$183M (stretched goal over weeks of play).

## Data Model
Already exists in playerData:
```lua
stats = { health = 0, speed = 0, grab = 0 }  -- tier number, 0-10
```
Already saved/loaded in DataManager (part of the defaults).

## Config Addition (BrainrotConfig.lua or inline)
Add a `StatUpgrades` table to BrainrotConfig:

```lua
BrainrotConfig.StatUpgrades = {
    Health = {
        description = "Extra hits before death",
        maxTier = 10,
        costs = {500, 2500, 10000, 50000, 200000, 750000, 2500000, 7500000, 15000000, 35000000},
        icon = "❤️",
    },
    Speed = {
        description = "Faster lateral movement",
        maxTier = 10,
        costs = {500, 2500, 10000, 50000, 200000, 750000, 2500000, 7500000, 15000000, 35000000},
        icon = "⚡",
    },
    Grab = {
        description = "Wider brainrot grab range",
        maxTier = 10,
        costs = {500, 2500, 10000, 50000, 200000, 750000, 2500000, 7500000, 15000000, 35000000},
        icon = "🧲",
    },
}
```

Helper:
```lua
function BrainrotConfig.GetUpgradeCost(statName, currentTier)
    local stat = BrainrotConfig.StatUpgrades[statName]
    if not stat then return nil end
    if currentTier >= stat.maxTier then return nil end  -- already maxed
    return stat.costs[currentTier + 1]
end
```

## New RemoteEvents (in ReplicatedStorage.Remotes)
Auto-created by server at boot (same pattern as ShowClaimUI):
- **OpenStatShop** (server → client): sends `{statData, coinBalance}`
  - statData = { Health = {tier=2, cost=10000, maxTier=10, desc, icon}, Speed = {...}, Grab = {...} }
- **BuyStat** (client → server): sends statName (string: "Health", "Speed", or "Grab")

## Server Changes (Main.lua)

### 1. Remote setup (near existing ensureRemoteEvent calls)
```lua
local openStatShopEvent = ensureRemoteEvent("OpenStatShop")
local buyStatEvent = ensureRemoteEvent("BuyStat")
```

### 2. Helper to build stat shop payload
```lua
local function buildStatShopData(player)
    local data = playerData[player]
    if not data then return {}, 0 end
    local statData = {}
    for statName, config in pairs(BrainrotConfig.StatUpgrades) do
        local tier = data.stats[statName:lower()] or 0
        statData[statName] = {
            tier = tier,
            maxTier = config.maxTier,
            cost = BrainrotConfig.GetUpgradeCost(statName, tier),  -- nil if maxed
            description = config.description,
            icon = config.icon,
        }
    end
    return statData, math.floor(data.coins)
end
```

### 3. ProximityPrompt connection
```lua
local shopNPC = Workspace:WaitForChild("Shop"):WaitForChild("theobbyiest")
local shopPrompt = shopNPC:WaitForChild("Shop")

shopPrompt.Triggered:Connect(function(player)
    local statData, coins = buildStatShopData(player)
    openStatShopEvent:FireClient(player, statData, coins)
end)
```

### 4. BuyStat handler
```lua
buyStatEvent.OnServerEvent:Connect(function(player, statName)
    local data = playerData[player]
    if not data then return end
    if type(statName) ~= "string" then return end
    
    -- Normalize: "Health" -> "health" for playerData lookup
    local key = statName:lower()
    if not data.stats[key] and data.stats[key] ~= 0 then return end
    
    local currentTier = data.stats[key] or 0
    local cost = BrainrotConfig.GetUpgradeCost(statName, currentTier)
    if not cost then return end  -- maxed
    if data.coins < cost then return end
    
    data.coins = data.coins - cost
    data.stats[key] = currentTier + 1
    updateCoinDisplay(player)
    
    print(player.Name .. " upgraded " .. statName .. " to tier " .. (currentTier + 1) .. " for $" .. cost)
    
    -- Refresh the shop UI with updated data
    local statData, coins = buildStatShopData(player)
    openStatShopEvent:FireClient(player, statData, coins)
end)
```

## Client: New StatShopUI.lua (StarterPlayerScripts)

### Behavior
- Listen for `OpenStatShop` RemoteEvent
- Build/show a centered panel (similar dark style to ClaimUI)
- Title: "STAT UPGRADES"
- Coin balance at top: "YOUR COINS: $X"
- Three rows, one per stat:
  - Icon + stat name + description
  - Progress bar: filled squares for current tier, empty for remaining (10 total)
  - Tier label: "TIER 3/10"
  - UPGRADE button (green if affordable, grey if not, "MAXED" if tier 10)
  - Cost label below button
- Clicking UPGRADE fires `BuyStat` with stat name
- Server sends back refreshed data → UI rebuilds
- Close button (X) hides panel

### Visual spec
- Panel: 360×380px, centered, dark bg (20,20,30), rounded corners, white border
- Stat rows: 340×90px each, darker bg (30,30,44), rarity-bar-style left accent
  - Health = red accent, Speed = yellow accent, Grab = blue accent
- Progress pips: 10 small squares, filled = accent color, empty = dark grey
- FredokaOne font throughout
- UPGRADE button: 80×32px, green (45,170,65) when affordable
- Close hides UI, prompt re-triggers to reopen

## Files to modify
1. **BrainrotConfig.lua** — add `StatUpgrades` table + `GetUpgradeCost` helper
2. **Main.lua** — add remote setup, ProximityPrompt handler, BuyStat handler, buildStatShopData
3. **StatShopUI.lua** — NEW client LocalScript

## Edge cases
- Player at tier 10 sees "MAXED" button, no cost shown
- Player can't afford: grey button, cost shown in red
- Spam-clicking upgrade: server validates every time, stale UI impossible since server sends fresh data back
- ProximityPrompt fires while UI open: refreshes data (updates coin balance if changed)
- Stats persist via DataManager (already in save/load schema)

## Testing checklist
- [ ] Walk to NPC, prompt appears, press E → shop UI opens
- [ ] Coin balance matches actual coins
- [ ] Buy tier 1 Health ($500) → coins deduct, progress bar fills 1 pip, cost updates to tier 2
- [ ] Can't buy when coins insufficient → button grey
- [ ] Buy all 10 tiers → button shows MAXED
- [ ] Close and reopen → state preserved
- [ ] Disconnect and rejoin → stat tiers restored from DataStore
- [ ] Stats actually affect gameplay (future — not wired yet, just stored)
