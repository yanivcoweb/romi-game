-- =============================================================================
--  GameManager.server.luau  —  המוח של המשחק (רץ בשרת)
--  • בונה את העולם, החנות וחדר ההלבשה
--  • פריטי אופנה נאספים ומתלבשים על הדמות בזמן אמת
--  • מטבעות נאספים וקונים איתם פריטים מיוחדים בחנות
--  • משטחי הצבע בחדר ההלבשה צובעים מחדש את כל התלבושת
--  • בסיום תלבושת: תצוגת אופנה עם ריקוד, ואז שלב חדש
-- =============================================================================

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Cosmetics = require(script.Parent:WaitForChild("Cosmetics"))
local WorldBuilder = require(script.Parent:WaitForChild("WorldBuilder"))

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

-- ---------------------------------------------------------------------------
--  מצב המשחק
-- ---------------------------------------------------------------------------
local levelIndex = 1
local celebrating = false
local activeItems = {} -- פריטי אופנה חיים בעולם
local activeCoins = {} -- מטבעות חיים בעולם
local collectedCount = 0

local coins = {} -- [player] = כמה מטבעות יש לה
local purchased = {} -- [player] = { [shape] = color }  (נשמר גם אחרי החייאה)
local outfit = {} -- [player] = { [shape] = color }  (התלבושת של השלב הנוכחי)

-- הצהרה מוקדמת (הפונקציות מוגדרות בהמשך אך נקראות מתוך אירועי מגע)
local GameWin
local NextLevel
local UpdateShopRings

local function currentLevel()
	return Config.LEVELS[levelIndex]
end

local function ensurePlayer(player)
	coins[player] = coins[player] or 0
	purchased[player] = purchased[player] or {}
	outfit[player] = outfit[player] or {}
end

-- ---------------------------------------------------------------------------
--  אפקטים
-- ---------------------------------------------------------------------------
local function sparkleBurst(position, color, amount)
	local host = WorldBuilder.createPart({
		Size = Vector3.new(1, 1, 1),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		Position = position,
	}, worldFolder)
	local em = Cosmetics.sparkleEmitter(color, 0)
	em.Speed = NumberRange.new(6, 12)
	em.Lifetime = NumberRange.new(0.5, 1)
	em.Parent = host
	em:Emit(amount or 40)
	Debris:AddItem(host, 1.4)
end

-- ---------------------------------------------------------------------------
--  בניית העולם
-- ---------------------------------------------------------------------------
local world = WorldBuilder.build(worldFolder)
local swatchPads = WorldBuilder.buildDressingRoom(worldFolder)
local shopStands = WorldBuilder.buildShop(worldFolder)

-- ---------------------------------------------------------------------------
--  פריטי אופנה
-- ---------------------------------------------------------------------------
local function spawnItem(def, spot, index)
	local model = Config.buildModel(def.shape, def.color)
	local root = model.PrimaryPart

	local light = Instance.new("PointLight")
	light.Color = def.color
	light.Range = 12
	light.Brightness = 2.2
	light.Parent = root

	Cosmetics.sparkleEmitter(def.color, 14).Parent = root

	-- תיבת פגיעה נדיבה כדי שקל יהיה "לגעת" בפריט
	local hitbox = Instance.new("Part")
	hitbox.Name = "Hitbox"
	hitbox.Size = Vector3.new(6, 7, 6)
	hitbox.Transparency = 1
	hitbox.CanCollide = false
	hitbox.Anchored = true
	hitbox.CFrame = CFrame.new(0, 0, 0)
	hitbox.Parent = model

	model:PivotTo(CFrame.new(spot))
	model.Parent = itemsFolder

	local rec = { def = def, model = model, base = CFrame.new(spot), phase = index * 0.8, taken = false }
	table.insert(activeItems, rec)

	hitbox.Touched:Connect(function(hit)
		if rec.taken or celebrating then
			return
		end
		local char = hit and hit.Parent
		local player = char and Players:GetPlayerFromCharacter(char)
		if not player then
			return
		end

		rec.taken = true
		ensurePlayer(player)
		local pos = model:GetPivot().Position

		Cosmetics.apply(char, def.shape, def.color)
		outfit[player][def.shape] = def.color
		sparkleBurst(pos, def.color, 45)
		model:Destroy()

		collectedCount += 1
		remote:FireClient(player, "collect", def.shape)

		if collectedCount >= #currentLevel().items then
			task.spawn(function()
				GameWin()
			end)
		end
	end)
end

local function spawnLevelItems()
	local level = currentLevel()
	for i, def in ipairs(level.items) do
		local spot = Config.ITEM_SPOTS[i]
		if spot then
			spawnItem(def, spot, i)
		end
	end
end

-- ---------------------------------------------------------------------------
--  מטבעות
-- ---------------------------------------------------------------------------
local function spawnCoin(spot, index)
	local coin = WorldBuilder.createPart({
		Name = "Coin",
		Size = Vector3.new(2.2, 0.4, 2.2),
		Shape = Enum.PartType.Cylinder,
		Color = Config.COINS.Color,
		Material = Enum.Material.Neon,
		CanCollide = false,
		Position = spot,
	}, itemsFolder)
	-- מסובבים את הגליל כך שהוא נראה כמו מטבע עומד
	coin.CFrame = CFrame.new(spot) * CFrame.Angles(0, 0, math.rad(90))

	local light = Instance.new("PointLight")
	light.Color = Config.COINS.Color
	light.Range = 8
	light.Brightness = 1.4
	light.Parent = coin

	local rec = { part = coin, base = spot, phase = index * 0.55, taken = false }
	table.insert(activeCoins, rec)

	coin.Touched:Connect(function(hit)
		if rec.taken then
			return
		end
		local char = hit and hit.Parent
		local player = char and Players:GetPlayerFromCharacter(char)
		if not player then
			return
		end

		rec.taken = true
		ensurePlayer(player)
		coins[player] += 1
		sparkleBurst(coin.Position, Config.COINS.Color, 18)
		coin:Destroy()
		remote:FireClient(player, "coins", coins[player])
		UpdateShopRings()
	end)
end

local function spawnCoins()
	for i, spot in ipairs(Config.COINS.Spots) do
		spawnCoin(spot, i)
	end
end

-- ---------------------------------------------------------------------------
--  אנימציה: פריטים ומטבעות מרחפים ומסתובבים
-- ---------------------------------------------------------------------------
RunService.Heartbeat:Connect(function()
	local t = os.clock()

	for _, rec in ipairs(activeItems) do
		if not rec.taken and rec.model.Parent then
			local bob = math.sin(t * 2 + rec.phase) * 0.5
			rec.model:PivotTo(rec.base * CFrame.new(0, bob, 0) * CFrame.Angles(0, t * 1.4, 0))
		end
	end

	for _, rec in ipairs(activeCoins) do
		if not rec.taken and rec.part.Parent then
			local bob = math.sin(t * 2.5 + rec.phase) * 0.35
			rec.part.CFrame = CFrame.new(rec.base + Vector3.new(0, bob, 0))
				* CFrame.Angles(0, 0, math.rad(90))
				* CFrame.Angles(t * 2.5, 0, 0)
		end
	end

	-- הפריטים בחנות מסתובבים על הכנים
	for _, stand in ipairs(shopStands) do
		if stand.display and stand.display.Parent then
			local bob = math.sin(t * 1.8) * 0.3
			stand.display:PivotTo(
				CFrame.new(stand.basePosition + Vector3.new(0, 7.5 + bob, 0)) * CFrame.Angles(0, t, 0)
			)
		end
	end
end)

-- ---------------------------------------------------------------------------
--  החנות — קנייה במגע
-- ---------------------------------------------------------------------------
UpdateShopRings = function()
	-- הטבעת נדלקת ירוק כשיש מספיק מטבעות (משוב ויזואלי בלי מילים)
	local best = 0
	for _, amount in pairs(coins) do
		best = math.max(best, amount)
	end
	for _, stand in ipairs(shopStands) do
		if best >= stand.entry.price then
			stand.ring.Color = Color3.fromRGB(120, 235, 140)
		else
			stand.ring.Color = Color3.fromRGB(150, 150, 160)
		end
	end
end

local buyDebounce = {}

for _, stand in ipairs(shopStands) do
	stand.zone.Touched:Connect(function(hit)
		local char = hit and hit.Parent
		local player = char and Players:GetPlayerFromCharacter(char)
		if not player then
			return
		end
		ensurePlayer(player)

		local key = tostring(player.UserId) .. stand.entry.shape
		if buyDebounce[key] then
			return
		end
		buyDebounce[key] = true
		task.delay(1.2, function()
			buyDebounce[key] = nil
		end)

		-- כבר נקנה? רק להלביש שוב אם חסר
		if purchased[player][stand.entry.shape] then
			return
		end

		if coins[player] >= stand.entry.price then
			coins[player] -= stand.entry.price
			purchased[player][stand.entry.shape] = stand.entry.color
			Cosmetics.apply(char, stand.entry.shape, stand.entry.color)
			sparkleBurst(stand.basePosition + Vector3.new(0, 7.5, 0), stand.entry.color, 60)
			remote:FireClient(player, "coins", coins[player])
			remote:FireClient(player, "buy", stand.entry.shape)
			UpdateShopRings()
		else
			remote:FireClient(player, "deny")
		end
	end)
end

-- ---------------------------------------------------------------------------
--  חדר ההלבשה — משטח צבע צובע מחדש את כל התלבושת
-- ---------------------------------------------------------------------------
local swatchDebounce = {}

for _, sw in ipairs(swatchPads) do
	sw.pad.Touched:Connect(function(hit)
		local char = hit and hit.Parent
		local player = char and Players:GetPlayerFromCharacter(char)
		if not player then
			return
		end

		local key = tostring(player.UserId)
		if swatchDebounce[key] then
			return
		end
		swatchDebounce[key] = true
		task.delay(0.6, function()
			swatchDebounce[key] = nil
		end)

		ensurePlayer(player)
		if Cosmetics.recolorAll(char, sw.color) then
			-- זוכרים את הצבע החדש כדי שיישמר גם אחרי החייאה
			for shape in pairs(outfit[player]) do
				outfit[player][shape] = sw.color
			end
			for shape in pairs(purchased[player]) do
				purchased[player][shape] = sw.color
			end
			local root = char:FindFirstChild("HumanoidRootPart")
			if root then
				sparkleBurst(root.Position, sw.color, 30)
			end
			remote:FireClient(player, "recolor", sw.color)
		end
	end)
end

-- ---------------------------------------------------------------------------
--  ריקוד על המסלול 💃
--  מנסה להפעיל אנימציה רשמית של רובלוקס; אם לא מסתדר — סיבוב עדין במקום.
-- ---------------------------------------------------------------------------
local function dance(character, duration)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end

	local played = false
	pcall(function()
		local animator = humanoid:FindFirstChildOfClass("Animator")
		if not animator then
			animator = Instance.new("Animator")
			animator.Parent = humanoid
		end
		local anim = Instance.new("Animation")
		anim.AnimationId = Config.ANIMATIONS.Dance
		local track = animator:LoadAnimation(anim)
		track.Looped = true
		track:Play()
		played = true
		task.delay(duration, function()
			pcall(function()
				track:Stop()
			end)
		end)
	end)

	-- גיבוי: סיבוב איטי במקום, כדי שתמיד תהיה "פוזה" על המסלול
	if not played then
		local root = character:FindFirstChild("HumanoidRootPart")
		if not root then
			return
		end
		humanoid.AutoRotate = false
		task.spawn(function()
			local t0 = os.clock()
			while os.clock() - t0 < duration and root.Parent do
				root.CFrame = root.CFrame * CFrame.Angles(0, math.rad(4), 0)
				task.wait(0.03)
			end
			humanoid.AutoRotate = true
		end)
	end
end

-- ---------------------------------------------------------------------------
--  ניצחון ומעבר שלב
-- ---------------------------------------------------------------------------
GameWin = function()
	if celebrating then
		return
	end
	celebrating = true

	-- המסלול נדלק
	for _, tile in ipairs(world.runwayTiles) do
		tile.Material = Enum.Material.Neon
		local burst = Cosmetics.sparkleEmitter(Color3.fromRGB(255, 240, 180), 0)
		burst.Parent = tile
		burst:Emit(15)
		Debris:AddItem(burst, 2)
	end

	-- כולם רוקדים
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			dance(player.Character, Config.WORLD.ResetDelay - 1)
		end
	end

	remote:FireAllClients("win", levelIndex)

	task.delay(Config.WORLD.ResetDelay, NextLevel)
end

NextLevel = function()
	-- ניקוי פריטים ומטבעות שנותרו
	for _, rec in ipairs(activeItems) do
		if rec.model and rec.model.Parent then
			rec.model:Destroy()
		end
	end
	for _, rec in ipairs(activeCoins) do
		if rec.part and rec.part.Parent then
			rec.part:Destroy()
		end
	end
	activeItems = {}
	activeCoins = {}
	collectedCount = 0

	-- החזרת המסלול לצבע רגיל
	for _, tile in ipairs(world.runwayTiles) do
		tile.Material = Enum.Material.SmoothPlastic
		local base = tile:GetAttribute("BaseColor")
		if base then
			tile.Color = base
		end
	end

	-- מעבר לשלב הבא (מסתובב במעגל)
	levelIndex = (levelIndex % #Config.LEVELS) + 1
	world.floor.Color = currentLevel().floorColor

	-- מורידים את התלבושת הישנה, משאירים את מה שנקנה בחנות
	for _, player in ipairs(Players:GetPlayers()) do
		ensurePlayer(player)
		outfit[player] = {}
		local char = player.Character
		if char then
			Cosmetics.stripAll(char)
			for shape, color in pairs(purchased[player]) do
				Cosmetics.apply(char, shape, color)
			end
		end
	end

	celebrating = false
	spawnLevelItems()
	spawnCoins()
	UpdateShopRings()
	remote:FireAllClients("level", levelIndex)
end

-- ---------------------------------------------------------------------------
--  שחקנים: החייאה מחזירה את מה שכבר נאסף/נקנה
-- ---------------------------------------------------------------------------
local function onCharacterAdded(player, character)
	ensurePlayer(player)
	character:WaitForChild("Humanoid")
	task.wait(0.35) -- נותנים לדמות להיטען לגמרי

	for shape, color in pairs(purchased[player]) do
		Cosmetics.apply(character, shape, color)
	end
	for shape, color in pairs(outfit[player]) do
		Cosmetics.apply(character, shape, color)
	end
end

Players.PlayerAdded:Connect(function(player)
	ensurePlayer(player)
	player.CharacterAdded:Connect(function(character)
		task.spawn(onCharacterAdded, player, character)
	end)
	if player.Character then
		task.spawn(onCharacterAdded, player, player.Character)
	end
	-- מסנכרנים את מצב ה-HUD אצל שחקן שנכנס
	task.delay(1, function()
		remote:FireClient(player, "level", levelIndex)
		remote:FireClient(player, "coins", coins[player] or 0)
	end)
	UpdateShopRings()
end)

Players.PlayerRemoving:Connect(function(player)
	coins[player] = nil
	purchased[player] = nil
	outfit[player] = nil
end)

-- ---------------------------------------------------------------------------
--  הפעלה
-- ---------------------------------------------------------------------------
spawnLevelItems()
spawnCoins()
UpdateShopRings()
