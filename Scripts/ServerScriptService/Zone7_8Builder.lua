
-- Zone7_8Builder: Runs on server start, builds zones 7 & 8
-- Zone 7: Crystal forest, rare spawns, WIDER for hazard dodging
-- Zone 8: Void wasteland, extremely rare spawns, WIDEST

local field = workspace:WaitForChild("Field")

if field:FindFirstChild("Zone7Spawns") then field.Zone7Spawns:Destroy() end
if field:FindFirstChild("Zone8Spawns") then field.Zone8Spawns:Destroy() end
if field:FindFirstChild("BaseFloor2") then field.BaseFloor2:Destroy() end
if field:FindFirstChild("Lava2") then field.Lava2:Destroy() end

local baseFloor = field:FindFirstChild("BaseFloor")
if baseFloor then
	baseFloor.Size = Vector3.new(2048, 2, 200)
	baseFloor.Position = Vector3.new(-1200, 2, -184)
end

local bf2 = Instance.new("Part")
bf2.Name = "BaseFloor2"
bf2.Size = Vector3.new(1500, 2, 200)
bf2.Position = Vector3.new(-2974, 2, -184)
bf2.BrickColor = BrickColor.new("Medium stone grey")
bf2.Material = Enum.Material.Slate
bf2.Anchored = true
bf2.TopSurface = Enum.SurfaceType.Smooth
bf2.BottomSurface = Enum.SurfaceType.Smooth
bf2.Parent = field

local lava = field:FindFirstChild("Lava")
if lava then
	lava.Size = Vector3.new(2048, 1, 200)
	lava.Position = Vector3.new(-1200, 3.5, -184)
end

local lava2 = Instance.new("Part")
lava2.Name = "Lava2"
lava2.Size = Vector3.new(1500, 1, 200)
lava2.Position = Vector3.new(-2974, 3.5, -184)
lava2.Transparency = 1
lava2.CanCollide = false
lava2.Material = Enum.Material.Neon
lava2.Color = Color3.fromRGB(255, 80, 0)
lava2.Anchored = true
lava2.Parent = field

local z78marker = field:FindFirstChild("Zone7_8")
if z78marker then
	z78marker.Position = Vector3.new(-2776, 6, -184)
end

local FLOOR_TOP = 3
local EXTRA_HEIGHT = 3

local function makeRock(parent, name, pos, size, color, material, transparency)
	local originalTop = pos[2] + size[2] / 2
	local newTop = originalTop + EXTRA_HEIGHT
	local newHeight = newTop - FLOOR_TOP
	local newY = FLOOR_TOP + newHeight / 2

	local p = Instance.new("Part")
	p.Name = name
	p.Position = Vector3.new(pos[1], newY, pos[3])
	p.Size = Vector3.new(size[1], newHeight, size[3])
	p.BrickColor = BrickColor.new(color)
	p.Material = Enum.Material[material]
	p.Anchored = true
	p.Transparency = transparency or 0
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
end

local function makeSpawnPlatform(parent, name, pos, size, color, material, transparency)
	local originalTop = pos[2] + size[2] / 2
	local newTop = originalTop + EXTRA_HEIGHT
	local newHeight = newTop - FLOOR_TOP
	local newY = FLOOR_TOP + newHeight / 2

	local model = Instance.new("Model")
	model.Name = name

	local rock = Instance.new("Part")
	rock.Name = "Part"
	rock.Position = Vector3.new(pos[1], newY, pos[3])
	rock.Size = Vector3.new(size[1], newHeight, size[3])
	rock.BrickColor = BrickColor.new(color)
	rock.Material = Enum.Material[material]
	rock.Anchored = true
	rock.Transparency = transparency or 0
	rock.TopSurface = Enum.SurfaceType.Smooth
	rock.BottomSurface = Enum.SurfaceType.Smooth
	rock.Parent = model

	local spawn = Instance.new("Part")
	spawn.Name = "Spawn"
	spawn.Position = Vector3.new(pos[1], newY + newHeight/2 + 0.5, pos[3])
	spawn.Size = Vector3.new(size[1] - 1, 1, size[3] - 1)
	spawn.BrickColor = BrickColor.new(color)
	spawn.Material = Enum.Material[material]
	spawn.Anchored = true
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Parent = model

	model.PrimaryPart = rock
	model.Parent = parent
end

local z7 = Instance.new("Folder")
z7.Name = "Zone7Spawns"
z7.Parent = field

local c7 = "Cyan"
local m7 = "Glass"
local t7 = 0.3

makeSpawnPlatform(z7, "Spawn1", {-2150, 12, -240}, {6, 16, 5}, c7, m7, t7)
makeSpawnPlatform(z7, "Spawn2", {-2310, 14, -120}, {5, 19, 4}, c7, m7, t7)
makeSpawnPlatform(z7, "Spawn3", {-2440, 11, -260}, {7, 15, 6}, c7, m7, t7)
makeSpawnPlatform(z7, "Spawn4", {-2550, 15, -140}, {5, 20, 5}, c7, m7, t7)
makeSpawnPlatform(z7, "Spawn5", {-2660, 12, -220}, {6, 16, 5}, c7, m7, t7)
makeSpawnPlatform(z7, "Spawn6", {-2750, 14, -100}, {5, 18, 4}, c7, m7, t7)

local z7Rocks = {
	{"Rock1",  {-2100, 8, -250},   {4, 12, 4}},
	{"Rock2",  {-2115, 6, -110},   {3, 8, 3}},
	{"Rock3",  {-2135, 9, -180},   {5, 13, 3}},
	{"Rock4",  {-2170, 7, -270},   {3, 10, 4}},
	{"Rock5",  {-2195, 10, -130},  {4, 15, 3}},
	{"Rock6",  {-2220, 6, -200},   {3, 8, 5}},
	{"Rock7",  {-2250, 8, -90},    {4, 11, 3}},
	{"Rock8",  {-2275, 11, -260},  {3, 17, 4}},
	{"Rock9",  {-2295, 7, -150},   {5, 9, 3}},
	{"Rock10", {-2330, 9, -270},   {3, 14, 3}},
	{"Rock11", {-2355, 6, -100},   {4, 8, 4}},
	{"Rock12", {-2380, 10, -190},  {3, 15, 3}},
	{"Rock13", {-2405, 7, -95},    {5, 10, 4}},
	{"Rock14", {-2420, 8, -230},   {3, 12, 3}},
	{"Rock15", {-2460, 6, -160},   {4, 8, 5}},
	{"Rock16", {-2485, 9, -275},   {3, 13, 3}},
	{"Rock17", {-2510, 7, -115},   {4, 10, 4}},
	{"Rock18", {-2530, 11, -200},  {3, 16, 3}},
	{"Rock19", {-2570, 6, -260},   {5, 8, 4}},
	{"Rock20", {-2595, 8, -105},   {3, 12, 3}},
	{"Rock21", {-2615, 10, -175},  {4, 14, 3}},
	{"Rock22", {-2640, 7, -270},   {3, 9, 4}},
	{"Rock23", {-2670, 6, -130},   {4, 8, 3}},
	{"Rock24", {-2695, 9, -240},   {3, 13, 4}},
	{"Rock25", {-2710, 7, -90},    {5, 10, 3}},
	{"Rock26", {-2725, 11, -195},  {3, 16, 3}},
	{"Rock27", {-2740, 6, -265},   {4, 8, 4}},
	{"Rock28", {-2760, 8, -125},   {3, 11, 3}},
	{"Rock29", {-2770, 7, -185},   {4, 9, 4}},
}
for _, d in ipairs(z7Rocks) do
	makeRock(z7, d[1], d[2], d[3], c7, m7, t7)
end

local z8 = Instance.new("Folder")
z8.Name = "Zone8Spawns"
z8.Parent = field

local c8 = "Really black"
local m8 = "SmoothPlastic"
makeSpawnPlatform(z8, "Spawn1", {-2920, 28, -250}, {8, 3, 8}, c8, m8)
makeSpawnPlatform(z8, "Spawn2", {-3150, 32, -110}, {7, 3, 7}, c8, m8)
makeSpawnPlatform(z8, "Spawn3", {-3380, 26, -260}, {8, 3, 8}, c8, m8)
makeSpawnPlatform(z8, "Spawn4", {-3580, 35, -130}, {7, 3, 7}, c8, m8)

local z8Rocks = {
	{"Rock1",  {-2800, 22, -250},  {7, 3, 7}},
	{"Rock2",  {-2830, 25, -110},  {6, 3, 6}},
	{"Rock3",  {-2855, 20, -270},  {8, 3, 8}},
	{"Rock4",  {-2880, 27, -100},  {6, 3, 6}},
	{"Rock5",  {-2900, 23, -240},  {7, 3, 7}},
	{"Rock6",  {-2940, 26, -95},   {6, 3, 6}},
	{"Rock7",  {-2965, 21, -200},  {8, 3, 7}},
	{"Rock8",  {-2990, 29, -130},  {6, 3, 6}},
	{"Rock9",  {-3020, 24, -270},  {7, 3, 7}},
	{"Rock10", {-3050, 27, -105},  {6, 3, 6}},
	{"Rock11", {-3075, 22, -230},  {7, 3, 8}},
	{"Rock12", {-3100, 30, -260},  {6, 3, 6}},
	{"Rock13", {-3125, 25, -95},   {8, 3, 7}},
	{"Rock14", {-3170, 28, -250},  {6, 3, 6}},
	{"Rock15", {-3200, 23, -120},  {7, 3, 7}},
	{"Rock16", {-3230, 31, -190},  {6, 3, 6}},
	{"Rock17", {-3260, 24, -275},  {7, 3, 8}},
	{"Rock18", {-3290, 27, -100},  {6, 3, 6}},
	{"Rock19", {-3315, 22, -210},  {8, 3, 7}},
	{"Rock20", {-3340, 29, -130},  {6, 3, 6}},
	{"Rock21", {-3360, 25, -265},  {7, 3, 7}},
	{"Rock22", {-3400, 33, -105},  {6, 3, 6}},
	{"Rock23", {-3430, 24, -230},  {7, 3, 8}},
	{"Rock24", {-3460, 28, -260},  {6, 3, 6}},
	{"Rock25", {-3485, 22, -115},  {8, 3, 7}},
	{"Rock26", {-3510, 30, -200},  {6, 3, 6}},
	{"Rock27", {-3535, 26, -95},   {7, 3, 7}},
	{"Rock28", {-3560, 34, -260},  {6, 3, 6}},
	{"Rock29", {-3600, 24, -125},  {7, 3, 8}},
	{"Rock30", {-3620, 29, -240},  {6, 3, 6}},
	{"Rock31", {-3640, 27, -270},  {7, 3, 7}},
	{"Rock32", {-3660, 33, -105},  {6, 3, 6}},
	{"Rock33", {-2815, 24, -140},  {7, 3, 6}},
	{"Rock34", {-2950, 22, -265},  {6, 3, 7}},
	{"Rock35", {-3085, 28, -115},  {7, 3, 6}},
	{"Rock36", {-3450, 25, -140},  {6, 3, 7}},
}
for _, d in ipairs(z8Rocks) do
	makeRock(z8, d[1], d[2], d[3], c8, m8)
end

for _, d in ipairs(z8Rocks) do
	makeRock(z8, d[1], d[2], d[3], c8, m8)
end

print("[Zone7_8Builder] Built Zone 7 (6 spawns, 29 rocks) and Zone 8 (4 spawns, 36 rocks)")
print("[Zone7_8Builder] BaseFloor/Lava split into 2 segments (2048 cap), zones widened to 200 studs")
workspace:SetAttribute("Zone7_8Ready", true)
