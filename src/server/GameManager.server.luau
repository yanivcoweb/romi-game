-- =============================================================================
--  GameManager.server.luau  —  המוח של המשחק (רץ בשרת)
--  • בונה את העולם, החנות, חדר ההלבשה והפארקור
--  • פריטי אופנה נאספים ומתלבשים על הדמות בזמן אמת
--  • מטבעות נאספים וקונים איתם פריטים מיוחדים בחנות
--  • פריטי רובקס (Game Pass) — נקנים בכסף אמיתי ונשארים לתמיד
--  • חדר הלבשה: משטחי צבע, שיער, פרצוף ותלבושות
--  • פארקור: מגדל ספירלי, כל כמה פלטפורמות פרס חדש + נקודת ביניים
--  • בסיום תלבושת: תצוגת אופנה עם ריקוד, ואז שלב חדש
--  • הכול נשמר ב-DataStore (Persistence)
-- =============================================================================

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")
local MarketplaceService = game:GetService("MarketplaceService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Cosmetics = require(script.Parent:WaitForChild("Cosmetics"))
local WorldBuilder = require(script.Parent:WaitForChild("WorldBuilder"))
local Persistence = require(script.Parent:WaitForChild("Persistence"))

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

-- לכל שחקנית:
local coins = {} -- [player] = כמה מטבעות יש לה
local wardrobe = {} -- [player] = { [shape] = color } — כל מה שקבוע: חנות, רובקס, פרסים, שיער, פרצוף, תלבושת
local outfitShapes = {} -- [player] = { shape, ... } — הצורות של התלבושת שנבחרה בחדר ההלבשה (כדי להחליף)
local outfit = {} -- [player] = { [shape] = color } — פריטי השלב הנוכחי שנאספו
local checkpoint = {} -- [player] = Vector3 — נקודת הביניים האחרונה בפארקור
local dataLoaded = {} -- [player] = true אם הטעינה מה-DataStore הצליחה (רק אז שומרים חזרה)

-- הצהרה מוקדמת (הפונקציות מוגדרות בהמשך אך נקראות מתוך אירועי מגע)
local GameWin
local NextLevel
local UpdateShopRings

local function currentLevel()
	return Config.LEVELS[levelIndex]
end

local function ensurePlayer(player)
	coins[player] = coins[player] or 0
	wardrobe[player] = wardrobe[player] or {}
	outfitShapes[player] = outfitShapes[player] or {}
	outfit[player] = outfit[player] or {}
end

local function savePlayer(player)
	if not dataLoaded[player] then
		return
	end
	Persistence.save(player, {
		coins = coins[player] or 0,
		wardrobe = wardrobe[player] or {},
		outfitShapes = outfitShapes[player] or {},
	})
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
--  הלבשה מלאה של הדמות לפי המצב השמור: קודם הקבועים, ואז פריטי השלב
-- ---------------------------------------------------------------------------
local function redress(player, character)
	ensurePlayer(player)
	Cosmetics.stripAll(character)
	for shape, color in pairs(wardrobe[player]) do
		Cosmetics.apply(character, shape, color)
	end
	for shape, color in pairs(outfit[player]) do
		Cosmetics.apply(character, shape, color)
	end
end

-- מעניק אביזר קבוע (חנות / רובקס / פרס) — נשמר לתמיד
local function grant(player, shape, color, quiet)
	ensurePlayer(player)
	wardrobe[player][shape] = color
	local char = player.Character
	if char then
		Cosmetics.apply(char, shape, color)
		if not quiet then
			local root = char:FindFirstChild("HumanoidRootPart")
			if root then
				sparkleBurst(root.Position, color, 60)
			end
		end
	end
	savePlayer(player)
end

-- ---------------------------------------------------------------------------
--  בניית העולם
-- ---------------------------------------------------------------------------
local world = WorldBuilder.build(worldFolder)
local dressing = WorldBuilder.buildDressingRoom(worldFolder)
local shop = WorldBuilder.buildShop(worldFolder)
local parkour = WorldBuilder.buildParkour(worldFolder)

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
--  אנימציה: פריטים, מטבעות, כני תצוגה ובובות מרחפים ומסתובבים
-- ---------------------------------------------------------------------------
local function spinDisplays(list, height, t)
	for _, stand in ipairs(list) do
		if stand.display and stand.display.Parent then
			local bob = math.sin(t * 1.8) * 0.3
			stand.display:PivotTo(
				CFrame.new(stand.basePosition + Vector3.new(0, height + bob, 0)) * CFrame.Angles(0, t, 0)
			)
		end
	end
end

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
	spinDisplays(shop.coinStands, 7.5, t)
	spinDisplays(shop.robuxStands, 7.5, t)

	-- פרסי הפארקור מרחפים מעל משטחי הפרס
	for _, pad in ipairs(parkour.rewardPads) do
		if pad.display and pad.display.Parent then
			local bob = math.sin(t * 2 + pad.index) * 0.4
			pad.display:PivotTo(CFrame.new(pad.position + Vector3.new(0, 4.5 + bob, 0)) * CFrame.Angles(0, t * 1.2, 0))
		end
	end

	-- הבובות בחדר ההלבשה מסתובבות לאט
	for _, m in ipairs(dressing.mannequins) do
		if m.model.Parent then
			m.model:PivotTo(m.base * CFrame.Angles(0, t * 0.7 + m.phase, 0))
		end
	end
end)

-- ---------------------------------------------------------------------------
--  החנות — קנייה במטבעות במגע
-- ---------------------------------------------------------------------------
UpdateShopRings = function()
	-- הטבעת נדלקת ירוק כשיש מספיק מטבעות (משוב ויזואלי בלי מילים)
	local best = 0
	for _, amount in pairs(coins) do
		best = math.max(best, amount)
	end
	for _, stand in ipairs(shop.coinStands) do
		if best >= stand.entry.price then
			stand.ring.Color = Color3.fromRGB(80, 210, 110)
		else
			stand.ring.Color = Color3.fromRGB(126, 122, 140)
		end
	end
	-- כני הרובקס: זהב אם מישהי כבר קנתה
	for _, stand in ipairs(shop.robuxStands) do
		local owned = false
		for _, w in pairs(wardrobe) do
			if w[stand.entry.shape] then
				owned = true
			end
		end
		stand.ring.Color = owned and Color3.fromRGB(255, 200, 90) or Color3.fromRGB(150, 110, 240)
	end
end

local buyDebounce = {}
local function debounced(key, seconds)
	if buyDebounce[key] then
		return true
	end
	buyDebounce[key] = true
	task.delay(seconds, function()
		buyDebounce[key] = nil
	end)
	return false
end

for _, stand in ipairs(shop.coinStands) do
	stand.zone.Touched:Connect(function(hit)
		local char = hit and hit.Parent
		local player = char and Players:GetPlayerFromCharacter(char)
		if not player then
			return
		end
		ensurePlayer(player)
		if debounced(tostring(player.UserId) .. stand.entry.shape, 1.2) then
			return
		end

		-- כבר נקנה? כלום
		if wardrobe[player][stand.entry.shape] then
			return
		end

		if coins[player] >= stand.entry.price then
			coins[player] -= stand.entry.price
			grant(player, stand.entry.shape, stand.entry.color, true)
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
--  חנות רובקס 💎 — Game Passes
-- ---------------------------------------------------------------------------
-- שליפת מחיר מרובלוקס לתג שמעל הכן (רק אם המזהה הוגדר)
task.spawn(function()
	for _, stand in ipairs(shop.robuxStands) do
		local id = stand.entry.gamePassId
		local label = stand.tag:FindFirstChild("Amount")
		if id and id > 0 then
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfo(id, Enum.InfoType.GamePass)
			end)
			if ok and info and info.PriceInRobux then
				label.Text = tostring(info.PriceInRobux)
			else
				label.Text = "?"
			end
		else
			label.Text = "?" -- עוד לא הוגדר Game Pass (ראו README)
		end
	end
end)

local function ownsPass(player, id)
	local ok, owns = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, id)
	end)
	return ok and owns
end

for _, stand in ipairs(shop.robuxStands) do
	stand.zone.Touched:Connect(function(hit)
		local char = hit and hit.Parent
		local player = char and Players:GetPlayerFromCharacter(char)
		if not player then
			return
		end
		ensurePlayer(player)
		if debounced(tostring(player.UserId) .. "pass" .. stand.entry.shape, 3) then
			return
		end
		if wardrobe[player][stand.entry.shape] then
			return -- כבר שלה
		end
		local id = stand.entry.gamePassId
		if not id or id == 0 then
			remote:FireClient(player, "deny") -- לא הוגדר עדיין
			return
		end
		if ownsPass(player, id) then
			grant(player, stand.entry.shape, stand.entry.color)
			remote:FireClient(player, "buy", stand.entry.shape)
			UpdateShopRings()
			return
		end
		pcall(function()
			MarketplaceService:PromptGamePassPurchase(player, id)
		end)
	end)
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, wasPurchased)
	if not wasPurchased then
		return
	end
	for _, entry in ipairs(Config.ROBUX_SHOP) do
		if entry.gamePassId == passId then
			ensurePlayer(player)
			grant(player, entry.shape, entry.color)
			remote:FireClient(player, "buy", entry.shape)
			UpdateShopRings()
		end
	end
end)

-- ---------------------------------------------------------------------------
--  חדר ההלבשה — משטח צבע צובע מחדש את כל התלבושת
-- ---------------------------------------------------------------------------
for _, sw in ipairs(dressing.swatches) do
	sw.pad.Touched:Connect(function(hit)
		local char = hit and hit.Parent
		local player = char and Players:GetPlayerFromCharacter(char)
		if not player then
			return
		end
		if debounced(tostring(player.UserId) .. "swatch", 0.6) then
			return
		end

		ensurePlayer(player)
		if Cosmetics.recolorAll(char, sw.color) then
			-- זוכרים את הצבע החדש כדי שיישמר גם אחרי החייאה
			for shape in pairs(outfit[player]) do
				outfit[player][shape] = sw.color
			end
			for shape in pairs(wardrobe[player]) do
				wardrobe[player][shape] = sw.color
			end
			local root = char:FindFirstChild("HumanoidRootPart")
			if root then
				sparkleBurst(root.Position, sw.color, 30)
			end
			remote:FireClient(player, "recolor", sw.color)
			savePlayer(player)
		end
	end)
end

-- ---------------------------------------------------------------------------
--  חדר ההלבשה — שיער / פרצוף / תלבושת
-- ---------------------------------------------------------------------------
local function setStyle(player, char, kind, entry)
	ensurePlayer(player)
	local w = wardrobe[player]

	if kind == "hair" or kind == "face" then
		-- מורידים כל פריט אחר מאותה קטגוריה (רק שיער אחד / פרצוף אחד)
		for shape in pairs(w) do
			local def = Config.SHAPES[shape]
			if def and def.category == kind then
				w[shape] = nil
			end
		end
		w[entry.shape] = entry.color
		Cosmetics.apply(char, entry.shape, entry.color) -- מטפל בעצמו בהסרת הקודם
	elseif kind == "outfit" then
		-- מורידים את התלבושת הקודמת שנבחרה כאן
		for _, shape in ipairs(outfitShapes[player]) do
			w[shape] = nil
			Cosmetics.remove(char, shape)
		end
		outfitShapes[player] = {}
		for _, item in ipairs(entry.items) do
			w[item.shape] = item.color
			outfit[player][item.shape] = nil -- התלבושת החדשה גוברת על פריט השלב מאותו סוג
			Cosmetics.apply(char, item.shape, item.color)
			table.insert(outfitShapes[player], item.shape)
		end
	end

	local root = char:FindFirstChild("HumanoidRootPart")
	if root then
		sparkleBurst(root.Position + Vector3.new(0, 1, 0), Color3.fromRGB(255, 240, 200), 35)
	end
	remote:FireClient(player, "style", kind)
	savePlayer(player)
end

for _, sp in ipairs(dressing.stylePads) do
	sp.zone.Touched:Connect(function(hit)
		local char = hit and hit.Parent
		local player = char and Players:GetPlayerFromCharacter(char)
		if not player then
			return
		end
		if debounced(tostring(player.UserId) .. "style", 0.8) then
			return
		end
		setStyle(player, char, sp.kind, sp.entry)
	end)
end

-- ---------------------------------------------------------------------------
--  פארקור 🧗 — פרסים ונקודות ביניים
-- ---------------------------------------------------------------------------
for _, pad in ipairs(parkour.rewardPads) do
	pad.zone.Touched:Connect(function(hit)
		local char = hit and hit.Parent
		local player = char and Players:GetPlayerFromCharacter(char)
		if not player then
			return
		end
		ensurePlayer(player)

		-- נקודת ביניים: מכאן ממשיכים אחרי נפילה
		local isNew = checkpoint[player] ~= pad.position
		checkpoint[player] = pad.position
		if isNew then
			remote:FireClient(player, "checkpoint", pad.index)
			pad.pad.Material = Enum.Material.Neon
			task.delay(1.2, function()
				pad.pad.Material = Enum.Material.SmoothPlastic
			end)
		end

		-- פרס חדש (פעם אחת, לתמיד)
		if pad.entry and not wardrobe[player][pad.entry.shape] then
			grant(player, pad.entry.shape, pad.entry.color)
			sparkleBurst(pad.position + Vector3.new(0, 4.5, 0), pad.entry.color, 80)
			remote:FireClient(player, "reward", pad.entry.shape)
		end
	end)
end

-- משטח ההתחלה: דריכה עליו מקפיצה לנקודת הביניים האחרונה (אם יש)
local startPad = worldFolder:FindFirstChild("ParkourStart")
if startPad then
	startPad.Material = Enum.Material.Neon
	startPad.Touched:Connect(function(hit)
		local char = hit and hit.Parent
		local player = char and Players:GetPlayerFromCharacter(char)
		if not player then
			return
		end
		local target = checkpoint[player]
		if not target then
			return
		end
		if debounced(tostring(player.UserId) .. "tp", 2) then
			return
		end
		local root = char:FindFirstChild("HumanoidRootPart")
		if root then
			sparkleBurst(root.Position, Color3.fromRGB(150, 230, 255), 40)
		end
		char:PivotTo(CFrame.new(target + Vector3.new(0, 4, 0)))
		task.defer(function()
			local r = char:FindFirstChild("HumanoidRootPart")
			if r then
				sparkleBurst(r.Position, Color3.fromRGB(150, 230, 255), 40)
			end
		end)
		remote:FireClient(player, "teleport")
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

	-- מורידים את תלבושת השלב, משאירים את כל מה שקבוע (חנות/רובקס/פרסים/סגנון)
	for _, player in ipairs(Players:GetPlayers()) do
		ensurePlayer(player)
		outfit[player] = {}
		if player.Character then
			redress(player, player.Character)
		end
	end

	celebrating = false
	spawnLevelItems()
	spawnCoins()
	UpdateShopRings()
	remote:FireAllClients("level", levelIndex)
end

-- ---------------------------------------------------------------------------
--  שחקנים: טעינה מה-DataStore, החייאה מחזירה את כל מה שנאסף/נקנה
-- ---------------------------------------------------------------------------
local function onCharacterAdded(player, character)
	ensurePlayer(player)
	character:WaitForChild("Humanoid")
	task.wait(0.35) -- נותנים לדמות להיטען לגמרי
	redress(player, character)
end

Players.PlayerAdded:Connect(function(player)
	ensurePlayer(player)

	-- טעינת ההתקדמות השמורה
	local data, ok = Persistence.load(player)
	dataLoaded[player] = ok
	coins[player] = data.coins
	for shape, color in pairs(data.wardrobe) do
		if Config.SHAPES[shape] then
			wardrobe[player][shape] = color
		end
	end
	outfitShapes[player] = data.outfitShapes

	-- פריטי רובקס: בודקים מול רובלוקס מה כבר בבעלותה
	task.spawn(function()
		for _, entry in ipairs(Config.ROBUX_SHOP) do
			if entry.gamePassId and entry.gamePassId > 0 and not wardrobe[player][entry.shape] then
				if ownsPass(player, entry.gamePassId) then
					wardrobe[player][entry.shape] = entry.color
					if player.Character then
						Cosmetics.apply(player.Character, entry.shape, entry.color)
					end
				end
			end
		end
		UpdateShopRings()
	end)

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
	savePlayer(player)
	coins[player] = nil
	wardrobe[player] = nil
	outfitShapes[player] = nil
	outfit[player] = nil
	checkpoint[player] = nil
	dataLoaded[player] = nil
end)

-- שמירה אוטומטית כל דקה וחצי, ושמירה אחרונה כשהשרת נסגר
task.spawn(function()
	while true do
		task.wait(90)
		for _, player in ipairs(Players:GetPlayers()) do
			savePlayer(player)
		end
	end
end)

game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		savePlayer(player)
	end
end)

-- ---------------------------------------------------------------------------
--  הפעלה
-- ---------------------------------------------------------------------------
spawnLevelItems()
spawnCoins()
UpdateShopRings()
