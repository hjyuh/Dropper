# Hazard Implementation Guide
## Survive for Brainrots — Next Phase

**Current State:** Lava eruption + overflow streams fully working.  
**Next:** 5 additional stacking hazards that activate based on distance from base.

---

## System Architecture

Hazards use the **same distance-based gradient** as brainrot rarity (no hard zone boundaries). The further a player is from base, the more hazard layers stack on top of each other.

| Activation Distance | Hazard | Behavior |
|---|---|---|
| 0+ studs (everywhere) | **Lava Eruptions** | ✅ DONE — floor erupts on cycle, overflow streams |
| 200+ studs | **Toxic Gas** | Green fog patches drift across field, DOT damage |
| 400+ studs | **Falling Meteors** | Shadow warning → 1.5s → AOE instant kill |
| 700+ studs | **Roaming Monsters** | NPC enemies patrol, touch = instant kill |
| 1100+ studs | **Lightning Strikes** | Random targeted strikes on players, brief flash warning |
| 1600+ studs | **Void Pits** | Ground sections open temporarily, fall = death |

**Key principle:** Hazards STACK, never replace. At 1100 studs a player dodges lava + gas + meteors + monsters + lightning simultaneously.

---

## Implementation Order

### 1. METEORS (Recommended First — Most Dramatic)

**Why first:** Visible from distance (shadows, explosions), great for screenshots/thumbnails, straightforward server-side logic.

**Server-side (Main.lua):**

```lua
-- Constants
local METEOR_MIN_DIST = 400          -- Only spawn 400+ studs from base
local METEOR_CHECK_INTERVAL = 2      -- Check for meteor spawn every 2s
local METEOR_WARNING_TIME = 1.5      -- Shadow visible for 1.5s before impact
local METEOR_AOE_RADIUS = 12         -- Damage radius on impact
local METEOR_DAMAGE = 9999           -- Instant kill
local METEOR_BASE_INTERVAL = 8       -- Seconds between meteors at 400 studs
local METEOR_MIN_INTERVAL = 1.5      -- Seconds between meteors at max distance

-- Core logic:
-- 1. Find all players beyond METEOR_MIN_DIST
-- 2. Pick a random player as target (weighted toward deeper players)
-- 3. Create shadow Part at their position (flat dark circle on ground)
-- 4. Fire MeteorWarning remote to all clients (position, warning time)
-- 5. After METEOR_WARNING_TIME: 
--    a. Spawn meteor visual (Part falling from sky)
--    b. On impact: AOE damage check, explosion VFX
--    c. Destroy shadow + meteor after 0.5s
-- 6. Frequency scales with distance: further = more frequent

-- Frequency formula:
-- interval = METEOR_BASE_INTERVAL - (dist - METEOR_MIN_DIST) / 2000 * (METEOR_BASE_INTERVAL - METEOR_MIN_INTERVAL)
-- Clamped to [METEOR_MIN_INTERVAL, METEOR_BASE_INTERVAL]
```

**Client-side (MeteorWarningHUD.lua):**
- Listen for MeteorWarning remote
- Screen shake on nearby impacts
- Camera shake intensity based on distance to impact point
- Optional: brief "☄️ INCOMING!" flash if meteor targets YOU

**New Remote:** `MeteorWarning` (position: Vector3, warningTime: number)  
**New Remote:** `MeteorImpact` (position: Vector3) — for client VFX

---

### 2. TOXIC GAS

**Server-side:**
```lua
-- Constants
local GAS_MIN_DIST = 200
local GAS_CLOUD_COUNT = 8-12         -- Active clouds at any time
local GAS_CLOUD_SIZE = Vector3.new(15, 4, 15)
local GAS_DRIFT_SPEED = 3-6          -- studs/sec
local GAS_DAMAGE_PER_TICK = 1        -- HP per 0.5s while inside
local GAS_CLOUD_LIFETIME = 20-30     -- seconds before dissolving

-- Core logic:
-- 1. Spawn translucent green Part with ParticleEmitter at random positions 200+ studs out
-- 2. Tween drift in random direction at GAS_DRIFT_SPEED
-- 3. Touch event: damage player GAS_DAMAGE_PER_TICK every 0.5s while overlapping
-- 4. After lifetime: fade out and destroy, spawn replacement
-- 5. More clouds spawn at greater distances (density scales)
```

**VFX:** Neon green Part (Transparency 0.6), ParticleEmitter with green/yellow colors, PointLight green glow. Visible from distance as warning.

**Client HUD:** Optional subtle green tint on screen edges when taking gas damage.

---

### 3. ROAMING MONSTERS

**Server-side:**
```lua
-- Constants  
local MONSTER_MIN_DIST = 700
local MONSTER_SPEED = 12-18           -- WalkSpeed range
local MONSTER_DAMAGE = 9999           -- Instant kill on touch
local MONSTER_PATROL_RADIUS = 80      -- Wander radius from spawn point
local MONSTER_COUNT_BASE = 3          -- At 700 studs
local MONSTER_COUNT_MAX = 10          -- At 2000+ studs

-- Core logic:
-- 1. Spawn NPC models at fixed patrol points 700+ studs out
-- 2. Simple AI: pick random point within MONSTER_PATROL_RADIUS, walk to it, repeat
-- 3. Touch = instant kill (same damagePlayer(player, 9999) pattern)
-- 4. Visible red glowing eyes / highlight for visibility
-- 5. More monsters at greater distances
-- 6. Faster movement speed at greater distances

-- Patrol AI (simple):
-- while true do
--   local target = spawnPoint + Vector3.new(rand(-R, R), 0, rand(-R, R))
--   humanoid:MoveTo(target)
--   humanoid.MoveToFinished:Wait()
--   wait(1-3) -- brief pause
-- end
```

**Models:** Use existing brainrot models with red Highlight + glowing eyes, or simple geometric monsters. Keep it simple — the threat is the touch hitbox, not the visual fidelity.

---

### 4. LIGHTNING STRIKES

**Server-side:**
```lua
-- Constants
local LIGHTNING_MIN_DIST = 1100
local LIGHTNING_WARNING_TIME = 0.8    -- Shorter than meteors — harder to dodge
local LIGHTNING_DAMAGE = 9999
local LIGHTNING_AOE_RADIUS = 6        -- Smaller than meteors but harder warning
local LIGHTNING_BASE_INTERVAL = 6
local LIGHTNING_MIN_INTERVAL = 1.0

-- Core logic:
-- 1. Target a random player beyond 1100 studs
-- 2. Flash warning: bright circle on ground at player's CURRENT position
-- 3. After 0.8s: lightning bolt visual (thin bright Part from sky to ground)
-- 4. AOE damage at strike point
-- 5. Key difference from meteors: shorter warning = harder to dodge
```

**Client VFX:** Brief white screen flash, electric crackling sound, blue/white particles at strike point.

**New Remote:** `LightningWarning` (position: Vector3)  
**New Remote:** `LightningStrike` (position: Vector3)

---

### 5. VOID PITS

**Server-side:**
```lua
-- Constants
local VOID_MIN_DIST = 1600
local VOID_PIT_SIZE = Vector3.new(20, 1, 20)
local VOID_WARNING_TIME = 2.0         -- Ground cracks for 2s
local VOID_OPEN_TIME = 4.0            -- Pit stays open 4s
local VOID_DAMAGE = 9999              -- Fall in = death
local VOID_BASE_INTERVAL = 10
local VOID_MIN_INTERVAL = 4

-- Core logic:
-- 1. Pick random position 1600+ studs from base
-- 2. Create "cracking" Part at that position (warning phase)
-- 3. Fire VoidWarning remote to clients
-- 4. After 2s: Part becomes CanCollide = false, Transparency = 0.8
--    Kill volume below catches falling players
-- 5. After 4s: close pit (CanCollide = true, restore appearance)
-- 6. Players who fall through take instant kill damage
```

---

## Integration Pattern

All hazards follow the same code pattern established by the lava system:

```lua
-- 1. Constants at top of Main.lua (after lava constants)
-- 2. Setup function: setupMeteorHazard(), setupGasHazard(), etc.
-- 3. Called after setupLavaHazard() at bottom of hazard section
-- 4. Each runs its own task.spawn() loop
-- 5. Damage uses existing damagePlayer(player, amount) function
-- 6. New RemoteEvents created via existing ensureRemoteEvent() helper
-- 7. Client HUD scripts in StarterPlayerScripts (one per hazard type)
```

## Distance Calculation

All hazards use the same distance check:
```lua
local basePos = baseSpawnPart.Position
local playerPos = hrp.Position  
local dist = ((playerPos.X - basePos.X)^2 + (playerPos.Z - basePos.Z)^2)^0.5
```

## Performance Notes

- **Meteors/Lightning:** Ephemeral — create Part, wait, destroy. No persistent objects.
- **Gas clouds:** Persistent but capped count (8-12 max). Recycle when expired.
- **Monsters:** Persistent NPCs. Cap at ~10 total. Use simple MoveTo patrol, not pathfinding.
- **Void pits:** Ephemeral like meteors but longer duration.
- **All hazards are server-authoritative.** Clients only receive VFX/warning remotes.

## Testing Checklist

For each hazard:
- [ ] Only activates at correct distance threshold
- [ ] Visual warning is clear and gives fair reaction time
- [ ] Damage correctly triggers death + loot drop
- [ ] Stacks properly with all other active hazards
- [ ] Performance acceptable with 10 players on server
- [ ] Client HUD warning displays correctly
- [ ] Hazard frequency increases with distance
