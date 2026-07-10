--!strict
-- =============================================================================
--  GameManager.server.luau  —  המוח של המשחק (רץ בשרת)
--  • בונה את עולם הבוטיק (רצפה, מסלול תצוגה, פלטפורמות, מדרגות)
--  • יוצר את פריטי האופנה שאפשר לאסוף
--  • כשאוספים פריט — מלביש אותו על הדמות בזמן אמת
--  • כשכל התלבושת הושלמה — חוגג ואז מתחיל מחדש
-- =============================================================================

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

-- ערוץ תקשורת יחיד אל הלקוח (ה-HUD)
local remote = Instance.new("RemoteEvent")
remote.Name = "WardrobeUpdate"
remote.Parent = ReplicatedStorage

-- תיקיות סדר בעולם
local worldFolder = Instance.new("Folder")
worldFolder.Name = "RomiWorld"
worldFolder.Parent = Workspace

local itemsFolder = Instance.new("Folder")
itemsFolder.Name = "RomiItems"
itemsFolder.Parent = Workspace

-- מצב המשחק
local activeItems = {} -- רשומות של הפריטים החיים כרגע
local collectedCount = 0
local runwayTiles = {} -- אריחי מסלול התצוגה (נדלקים בסיום)
local celebrating = false

-- הצהרה מוקדמת (מוגדרות בהמשך, נקראות מתוך אירוע המגע)
local winSequence
local resetGame
local spawnAllItems

-- ---------------------------------------------------------------------------
--  עוזרים לבנייה
-- ---------------------------------------------------------------------------
local function createPart(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Material = Enum.Material.SmoothPlastic
	for k, v in pairs(props) do
		(p :: any)[k] = v
	end
	return p
end

local function makeSparkles(color)
	local em = Instance.new("ParticleEmitter")
	em.Texture = "rbxasset://textures/particles/sparkles_main.dds" -- מובנה ברובלוקס, תמיד קיים
	em.Rate = 14
	em.Lifetime = NumberRange.new(0.6, 1.2)
	em.Speed = NumberRange.new(1, 2.5)
	em.SpreadAngle = Vector2.new(180, 180)
	em.Size = NumberSequence.new(0.5)
	em.Color = ColorSequence.new(color)
	em.LightEmission = 0.7
	em.Rotation = NumberRange.new(0, 360)
	return em
end

local function sparkleBurst(position, color)
	local host = createPart({
		Size = Vector3.new(1, 1, 1),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CFrame = CFrame.new(position),
		Parent = worldFolder,
	})
	local em = makeSparkles(color)
	em.Rate = 0
	em.Speed = NumberRange.new(6, 12)
	em.Lifetime = NumberRange.new(0.5, 1.0)
	em.Parent = host
	em:Emit(40)
	Debris:AddItem(host, 1.4)
end

-- ---------------------------------------------------------------------------
--  בניית העולם
-- ---------------------------------------------------------------------------
local function buildWorld()
	-- רצפה
	createPart({
		Name = "Floor",
		Size = Config.WORLD.FloorSize,
		Color = Config.WORLD.FloorColor,
		Material = Config.WORLD.FloorMaterial,
		Position = Vector3.new(0, 0, 0),
		Parent = worldFolder,
	})

	-- נקודת הופעה (איפה רומי מתחילה)
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "RomiSpawn"
	spawn.Size = Vector3.new(6, 1, 6)
	spawn.Position = Config.WORLD.SpawnPosition
	spawn.Color = Color3.fromRGB(255, 255, 255)
	spawn.Material = Enum.Material.Neon
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = worldFolder

	-- מסלול תצוגה זוהר (catwalk) לאורך ציר Z, נדלק בסיום
	local tileColors = { Color3.fromRGB(255, 214, 235), Color3.fromRGB(224, 214, 255) }
	local idx = 0
	for z = -34, 34, 8 do
		idx += 1
		local tile = createPart({
			Name = "RunwayTile",
			Size = Vector3.new(10, 0.4, 8),
			Color = tileColors[(idx % 2) + 1],
			Material = Enum.Material.SmoothPlastic,
			Position = Vector3.new(0, 1.2, z),
			Parent = worldFolder,
		})
		tile:SetAttribute("BaseColor", tile.Color)
		table.insert(runwayTiles, tile)
	end

	-- קשתות דקורטיביות צבעוניות משני צידי המסלול
	local archColors = { Color3.fromRGB(255, 170, 200), Color3.fromRGB(180, 200, 255), Color3.fromRGB(200, 255, 210) }
	for i, z in ipairs({ 26, 8, -10, -28 }) do
		local c = archColors[((i - 1) % #archColors) + 1]
		for _, side in ipairs({ -9, 9 }) do
			createPart({
				Name = "ArchPost",
				Size = Vector3.new(1.2, 12, 1.2),
				Color = c,
				Material = Enum.Material.Neon,
				Position = Vector3.new(side, 6, z),
				Parent = worldFolder,
			})
		end
		createPart({
			Name = "ArchTop",
			Size = Vector3.new(20, 1.2, 1.2),
			Color = c,
			Material = Enum.Material.Neon,
			Position = Vector3.new(0, 12, z),
			Parent = worldFolder,
		})
	end

	-- מדרגות טיפוס אל הפריטים הגבוהים (תכשיט ותיק) — קפיצות עדינות לגיל 6-8
	local function stairs(list, color)
		for _, s in ipairs(list) do
			createPart({
				Name = "Step",
				Size = Vector3.new(6, 1, 6),
				Color = color,
				Material = Enum.Material.SmoothPlastic,
				Position = s,
				Parent = worldFolder,
			})
		end
	end
	-- אל התכשיט ב-(28, 12.5, -10)
	stairs({
		Vector3.new(28, 4, 2),
		Vector3.new(28, 6.5, -2),
		Vector3.new(28, 9, -6),
		Vector3.new(28, 11, -10),
	}, Color3.fromRGB(190, 225, 255))
	-- אל התיק ב-(-10, 16, 4)
	stairs({
		Vector3.new(-10, 4, 16),
		Vector3.new(-10, 7, 12),
		Vector3.new(-10, 10, 9),
		Vector3.new(-10, 13, 6),
		Vector3.new(-10, 15, 4),
	}, Color3.fromRGB(255, 235, 190))

	-- פלטפורמות נעות (כיף + אתגר). נעות הלוך-ושוב עם TweenService.
	local function movingPlatform(startPos, endPos, color, time)
		local plat = createPart({
			Name = "MovingPlatform",
			Size = Vector3.new(7, 1, 7),
			Color = color,
			Material = Enum.Material.Neon,
			Position = startPos,
			Parent = worldFolder,
		})
		local goal = { Position = endPos }
		local info = TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		TweenService:Create(plat, info, goal):Play()
	end
	movingPlatform(Vector3.new(12, 5, -20), Vector3.new(12, 10, -20), Color3.fromRGB(255, 200, 150), 3)
	movingPlatform(Vector3.new(-24, 6, -2), Vector3.new(-16, 6, -2), Color3.fromRGB(200, 170, 255), 3.5)
end

-- ---------------------------------------------------------------------------
--  הלבשת פריט על הדמות (עובד גם ב-R6 וגם ב-R15)
-- ---------------------------------------------------------------------------
local function weld(a, b)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = a
end

local function applyCosmetic(character, item)
	local target = character:FindFirstChild(item.apply.bodyPart)
		or character:FindFirstChild("HumanoidRootPart")
		or character:FindFirstChild("Head")
	if not target then
		return
	end

	local model = Config.buildModel(item)
	model:SetAttribute("RomiCosmetic", true)
	model:PivotTo(target.CFrame * item.apply.offset)

	local primary = model.PrimaryPart
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = false
			p.CanCollide = false
			p.CanQuery = false
			p.Massless = true
			if p ~= primary then
				weld(p, primary)
			end
		end
	end
	weld(primary, target)

	-- נצנוץ קטן על הפריט הלבוש
	local em = makeSparkles(item.color)
	em.Rate = 5
	em.Parent = primary

	model.Parent = character
end

local function stripCosmetics(character)
	for _, child in ipairs(character:GetChildren()) do
		if child:GetAttribute("RomiCosmetic") then
			child:Destroy()
		end
	end
end

-- ---------------------------------------------------------------------------
--  פריטי האופנה שאפשר לאסוף
-- ---------------------------------------------------------------------------
local function spawnItem(item, index)
	local model = Config.buildModel(item)
	local root = model.PrimaryPart :: BasePart

	local light = Instance.new("PointLight")
	light.Color = item.color
	light.Range = 12
	light.Brightness = 2.2
	light.Parent = root

	makeSparkles(item.color).Parent = root

	-- תיבת פגיעה נדיבה כדי שקל יהיה "לגעת" בפריט
	local hitbox = createPart({
		Name = "Hitbox",
		Size = Vector3.new(6, 7, 6),
		Transparency = 1,
		CanCollide = false,
		CFrame = CFrame.new(0, 0, 0),
		Parent = model,
	})

	model:PivotTo(CFrame.new(item.world))
	model.Parent = itemsFolder

	local rec = {
		item = item,
		model = model,
		base = CFrame.new(item.world),
		phase = index * 0.8,
		collected = false,
	}
	table.insert(activeItems, rec)

	hitbox.Touched:Connect(function(hit)
		if rec.collected or celebrating then
			return
		end
		local char = hit and hit.Parent
		local humanoid = char and char:FindFirstChildOfClass("Humanoid")
		local player = humanoid and Players:GetPlayerFromCharacter(char)
		if not player then
			return
		end

		rec.collected = true
		local pos = model:GetPivot().Position
		applyCosmetic(char, item)
		sparkleBurst(pos, item.color)
		model:Destroy()

		collectedCount += 1
		remote:FireClient(player, "collect", item.id)

		if collectedCount >= #Config.ITEMS then
			winSequence()
		end
	end)
end

function spawnAllItems()
	for i, item in ipairs(Config.ITEMS) do
		spawnItem(item, i)
	end
end

-- אנימציה: כל הפריטים מרחפים ומסתובבים
RunService.Heartbeat:Connect(function()
	local t = os.clock()
	for _, rec in ipairs(activeItems) do
		if not rec.collected and rec.model.Parent then
			local bob = math.sin(t * 2 + rec.phase) * 0.5
			rec.model:PivotTo(rec.base * CFrame.new(0, bob, 0) * CFrame.Angles(0, t * 1.4, 0))
		end
	end
end)

-- ---------------------------------------------------------------------------
--  ניצחון ואיפוס
-- ---------------------------------------------------------------------------
winSequence = function()
	if celebrating then
		return
	end
	celebrating = true

	-- הדלקת מסלול התצוגה
	for _, tile in ipairs(runwayTiles) do
		tile.Material = Enum.Material.Neon
		local burst = makeSparkles(Color3.fromRGB(255, 240, 180))
		burst.Rate = 0
		burst.Parent = tile
		burst:Emit(15)
		Debris:AddItem(burst, 2)
	end

	remote:FireAllClients("win")

	task.delay(Config.WORLD.ResetDelay, resetGame)
end

resetGame = function()
	-- ניקוי פריטים שנותרו (אם יש) ואיפוס המונה
	for _, rec in ipairs(activeItems) do
		if rec.model and rec.model.Parent then
			rec.model:Destroy()
		end
	end
	activeItems = {}
	collectedCount = 0

	-- החזרת המסלול לצבע רגיל
	for _, tile in ipairs(runwayTiles) do
		tile.Material = Enum.Material.SmoothPlastic
		local base = tile:GetAttribute("BaseColor")
		if base then
			tile.Color = base
		end
	end

	-- הורדת התלבושת מכל השחקנים
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr.Character then
			stripCosmetics(plr.Character)
		end
	end

	celebrating = false
	spawnAllItems()
	remote:FireAllClients("reset")
end

-- ---------------------------------------------------------------------------
--  הפעלה
-- ---------------------------------------------------------------------------
buildWorld()
spawnAllItems()
