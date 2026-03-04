# SPEC: Claiming vs Owning Economy Gate
# Priority: HIGH — This creates the entire economic tension the game needs
# Target: Sonnet implements, Opus reviews

## CONTEXT
Currently brainrots auto-place for free when player returns to base.
This removes all economic tension. The GDD says grabbing only CLAIMS a brainrot —
player must BUY it with coins at base to place it on a pedestal.

Claim cost = GetFinalIncome(name, mutation) × rarity costMultiplier
A common brainrot earning 15/sec costs 15 × 5 = 75 coins.
An epic earning 25,000/sec costs 25,000 × 8 = 200,000 coins.
A MidnightBlue mythic earning 500,000/sec costs 500,000 × 5 × 10 = 5,000,000 coins.

This single change means: you can GRAB a mythic in chunk 9, but you need millions
to actually OWN it. That tension drives the entire economy.

## DATA MODEL CHANGES

### playerData (runtime) — add:
```lua
unclaimed = {},  -- { {name=string, mutation=string}, ... } grabbed but not bought
```

### DataStore schema — add:
```lua
unclaimed = { {name="Burguro", mutation="Normal"}, ... }
```

### BrainrotConfig — add new helper:
```lua
function BrainrotConfig.GetClaimCost(brainrotName, mutation)
    local data = BrainrotConfig.Brainrots[brainrotName]
    if not data then return 0 end
    local rarityData = BrainrotConfig.Rarities[data.rarity]
    if not rarityData then return 0 end
    local finalIncome = BrainrotConfig.GetFinalIncome(brainrotName, mutation)
    return finalIncome * rarityData.costMultiplier
end
```

## SERVER CHANGES (Main.lua)

### 1. initPlayerData — add unclaimed field
```lua
unclaimed = base.unclaimed or {},
```

### 2. Replace placeAllClaims with processClaims
When player hits floor and teleports to base:
- Move all pendingClaims into unclaimed list
- DO NOT auto-place anything
- Fire RemoteEvent to client: "ShowClaimUI" with unclaimed list + costs

```lua
local function processClaims(player)
    local data = playerData[player]
    if not data then return end
    
    -- Move pending → unclaimed
    for _, claim in ipairs(data.pendingClaims) do
        table.insert(data.unclaimed, {
            name = claim.name,
            mutation = claim.mutation,
        })
    end
    data.pendingClaims = {}
    
    -- Notify client to show purchase UI
    local remotes = game.ReplicatedStorage:FindFirstChild("Remotes")
    local showUI = remotes and remotes:FindFirstChild("ShowClaimUI")
    if showUI then
        local claimData = buildClaimData(player)
        showUI:FireClient(player, claimData, math.floor(data.coins))
    end
end
```

### 3. Helper: buildClaimData (reused in multiple places)
```lua
local function buildClaimData(player)
    local data = playerData[player]
    if not data then return {} end
    local claimData = {}
    for i, item in ipairs(data.unclaimed) do
        local brainrotData = BrainrotConfig.Brainrots[item.name]
        if brainrotData then
            table.insert(claimData, {
                index = i,
                name = item.name,
                mutation = item.mutation,
                displayName = BrainrotConfig.GetDisplayName(item.name, item.mutation),
                cost = BrainrotConfig.GetClaimCost(item.name, item.mutation),
                rarity = brainrotData.rarity,
                income = BrainrotConfig.GetFinalIncome(item.name, item.mutation),
            })
        end
    end
    return claimData
end
```

### 4. New RemoteEvent handler: BuyBrainrot
Client sends index of unclaimed brainrot to buy.
Server validates: enough coins? valid index? empty slot?

```lua
-- RemoteEvent: game.ReplicatedStorage.Remotes.BuyBrainrot
buyBrainrotEvent.OnServerEvent:Connect(function(player, unclaimedIndex)
    local data = playerData[player]
    if not data then return end
    
    -- Validate index
    if type(unclaimedIndex) ~= "number" then return end
    local item = data.unclaimed[unclaimedIndex]
    if not item then return end
    
    local cost = BrainrotConfig.GetClaimCost(item.name, item.mutation)
    if data.coins < cost then return end
    
    local slotEntry = findEmptySlot(player)
    if not slotEntry then return end
    
    -- PURCHASE: deduct coins, remove from unclaimed, place in slot
    data.coins = data.coins - cost
    updateCoinDisplay(player)
    
    -- Reserve slot immediately
    data.placed[slotEntry.slotNumber] = {
        name = item.name,
        mutation = item.mutation,
        model = nil,
    }
    
    -- Remove from unclaimed
    table.remove(data.unclaimed, unclaimedIndex)
    
    -- Place with slam animation
    placeInSlot(player, slotEntry, item.name, item.mutation)
    
    -- Send refreshed UI data back to client
    local showUI = game.ReplicatedStorage.Remotes:FindFirstChild("ShowClaimUI")
    if showUI then
        showUI:FireClient(player, buildClaimData(player), math.floor(data.coins))
    end
end)
```

### 5. Modified floor.Touched handler
Replace:
```lua
if #data.pendingClaims > 0 then
    placeAllClaims(player)
end
```
With:
```lua
if #data.pendingClaims > 0 then
    processClaims(player)
end
```

### 6. DataManager changes

**buildSaveTable** — add:
```lua
saveData.unclaimed = runtimeData.unclaimed or {}
```

**getDefaults** — add:
```lua
unclaimed = {},
```

**applyDefaults** handles this automatically since unclaimed is a table.

### 7. On login: if player has existing unclaimed, show the UI
After restoreSavedBrainrots, add:
```lua
if data.unclaimed and #data.unclaimed > 0 then
    local showUI = game.ReplicatedStorage.Remotes:FindFirstChild("ShowClaimUI")
    if showUI then
        task.delay(2, function()  -- delay so splash screen finishes first
            showUI:FireClient(player, buildClaimData(player), math.floor(data.coins))
        end)
    end
end
```

### 8. Keep placeAllClaims as internal function (renamed to forcePlace)
Keep the old auto-place logic around but only call it for future Auto-Buy game pass.
Rename to `forcePlaceAll` and gate behind gamepass check later.

## NEW REMOTEEVENTS (create in ReplicatedStorage.Remotes)
- **ShowClaimUI** (server → client): sends {claimData, coinBalance}
- **BuyBrainrot** (client → server): sends unclaimedIndex (number)

## CLIENT: ClaimUI LocalScript
Location: game.StarterPlayer.StarterPlayerScripts.ClaimUI

### Behavior:
1. Listen for ShowClaimUI RemoteEvent
2. Create/update a ScreenGui with unclaimed brainrot list
3. Each row shows:
   - Rarity color bar (left edge, 4px wide)
   - Display name (mutation prefix + name)
   - Income/sec in green text
   - Cost in coins
   - [BUY] button — green if affordable, grey+dimmed if not
4. Header: "UNCLAIMED BRAINROTS" + "YOUR COINS: $X"
5. Clicking BUY fires BuyBrainrot RemoteEvent with item index
6. When ShowClaimUI fires again (after purchase), rebuild entire list
7. Close button (X) in top-right hides the GUI
8. If list becomes empty after buying all, auto-close with "ALL CLAIMED!" text flash

### HUD Unclaimed Counter:
- Persistent small button bottom-right of screen: "📦 3 UNCLAIMED"
- Visible only when unclaimed count > 0
- Clicking reopens the claim UI by firing ShowClaimUI locally
   - Wait, can't fire server event from client for this...
   - Instead: cache the last claimData received, reshow from cache
- Update count whenever ShowClaimUI fires
- Hide when count reaches 0

### Visual style:
- Frame: 320×400px, center-right (AnchorPoint 1,0.5, Position 0.98,0,0.5,0)
- Background: Color3(20,20,30) at 0.05 transparency
- UICorner radius 12
- UIStroke: white, 1px
- Title: FredokaOne, 18pt, white
- Coin display: FredokaOne, 16pt, Color3(85,255,85)
- Each item row: 300×70px frame
  - Left color bar: 4px wide, rarity color
  - Name: FredokaOne 14pt, white (or dimmed if unaffordable)
  - Income: "⚡ 25,000/sec" in green, 12pt
  - Cost: "$200,000" in white, 14pt
  - Buy button: 70×30, green background, "BUY" in white FredokaOne
  - If unaffordable: button grey, text "NEED $X"
- ScrollingFrame if >4 items
- Close button: top-right, "✕", 24×24

### Rarity colors (match BrainrotConfig):
```
Common    = (200, 200, 200)
Uncommon  = (0, 200, 0)
Rare      = (0, 120, 255)
Epic      = (180, 0, 255)
Legendary = (255, 200, 0)
Mythic    = (255, 50, 50)
```

## EDGE CASES
- Player grabs 4 brainrots but has 0 coins: all go to unclaimed, UI shows all greyed out
- Player buys one, earns coins from placed brainrots, can now afford another: 
  UI refreshes on next ShowClaimUI fire (after each purchase)
- Player disconnects with unclaimed brainrots: saved to DataStore, restored on rejoin
- Player has no empty slots: BUY button shows "NO SLOTS" instead of price
- Race condition: player spam-clicks Buy — server validates each time, second click
  finds item already removed from unclaimed, returns silently
- Player walks through portal while claim UI open: UI stays open (fine, closes on X)
- Index shift after table.remove: client always gets fresh indices from server
  after each purchase, so stale indices are impossible

## FILE CHANGES SUMMARY
1. **BrainrotConfig.lua** — add GetClaimCost function
2. **Main.lua** — add unclaimed field, processClaims, BuyBrainrot handler, modify floor handler
3. **DataManager.lua** — add unclaimed to save/load
4. **ClaimUI.lua** — NEW client script (StarterPlayerScripts)
5. **ReplicatedStorage.Remotes** — add ShowClaimUI, BuyBrainrot RemoteEvents

## TESTING CHECKLIST
- [ ] Grab brainrot, return to base — does NOT auto-place, claim UI appears
- [ ] Claim UI shows correct name, mutation, income, cost, rarity color
- [ ] Click Buy with enough coins — coins deduct, brainrot slam-places, UI refreshes
- [ ] Click Buy without enough coins — button is grey, nothing happens
- [ ] Grab multiple, buy some, leave rest — unclaimed persist in UI
- [ ] Close UI, click HUD button — UI reopens with same unclaimed list
- [ ] Disconnect and rejoin — unclaimed brainrots restored, UI shows them
- [ ] Fill all slots then try to buy — shows "NO SLOTS" on button
- [ ] Earn coins passively (collect zone), reopen UI — costs now affordable
- [ ] Cost math: Common 15/sec brainrot = 15 × 5 = $75
- [ ] Cost math: Gold Epic 25000 × 1.5 = 37,500/sec × 8 = $300,000
