-- =============================================================================
--  WorldBuilder.luau  —  בונה את עולם הבוטיק מהקוד (בלי לגרור דבר בסטודיו)
--  כולל: רצפה, מסלול תצוגה, קשתות, מדרגות, פלטפורמות נעות,
--         חדר הלבשה עם מראה וגווני צבע, וחנות הבוטיק.
-- =============================================================================

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local WorldBuilder = {}

local function createPart(props, parent)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Material = Enum.Material.SmoothPlastic
	for k, v in pairs(props) do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end
WorldBuilder.createPart = createPart

-- ---------------------------------------------------------------------------
--  בניית העולם הראשי. מחזיר טבלה עם החלקים שצריך לגעת בהם בהמשך.
-- ---------------------------------------------------------------------------
function WorldBuilder.build(parent)
	local out = { runwayTiles = {}, floor = nil }

	-- רצפה
	out.floor = createPart({
		Name = "Floor",
		Size = Config.WORLD.FloorSize,
		Color = Config.LEVELS[1].floorColor,
		Material = Config.WORLD.FloorMaterial,
		Position = Vector3.new(0, 0, 0),
	}, parent)

	-- נקודת הופעה
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "RomiSpawn"
	spawn.Size = Vector3.new(6, 1, 6)
	spawn.Position = Config.WORLD.SpawnPosition
	spawn.Color = Color3.fromRGB(120, 226, 190) -- ירקרק רך, לא לבן מסנוור
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = parent

	-- מסלול תצוגה (נדלק בסיום התלבושת)
	local tileColors = { Color3.fromRGB(238, 168, 208), Color3.fromRGB(190, 176, 238) }
	local idx = 0
	for z = -34, 34, 8 do
		idx += 1
		local tile = createPart({
			Name = "RunwayTile",
			Size = Vector3.new(10, 0.4, 8),
			Color = tileColors[(idx % 2) + 1],
			Position = Vector3.new(0, 1.2, z),
		}, parent)
		tile:SetAttribute("BaseColor", tile.Color)
		table.insert(out.runwayTiles, tile)
	end

	-- קשתות ניאון משני צידי המסלול.
	-- חשוב: ניאון בצבע פסטל בהיר נראה כמו לבן מסנוור — לכן הצבעים כאן רוויים.
	local archColors = {
		Color3.fromRGB(232, 92, 152),
		Color3.fromRGB(104, 148, 240),
		Color3.fromRGB(96, 208, 140),
	}
	for i, z in ipairs({ 26, 8, -10, -28 }) do
		local c = archColors[((i - 1) % #archColors) + 1]
		for _, side in ipairs({ -9, 9 }) do
			createPart({
				Name = "ArchPost",
				Size = Vector3.new(1.2, 12, 1.2),
				Color = c,
				Material = Enum.Material.Neon,
				Position = Vector3.new(side, 6, z),
			}, parent)
		end
		createPart({
			Name = "ArchTop",
			Size = Vector3.new(20, 1.2, 1.2),
			Color = c,
			Material = Enum.Material.Neon,
			Position = Vector3.new(0, 12, z),
		}, parent)
	end

	-- מדרגות טיפוס אל שני הפריטים הגבוהים
	local function stairs(list, color)
		for _, s in ipairs(list) do
			createPart({
				Name = "Step",
				Size = Vector3.new(6, 1, 6),
				Color = color,
				Position = s,
			}, parent)
		end
	end
	-- אל הפריט ב-(28, 12.5, -10)
	stairs({
		Vector3.new(28, 4, 2),
		Vector3.new(28, 6.5, -2),
		Vector3.new(28, 9, -6),
		Vector3.new(28, 11, -10),
	}, Color3.fromRGB(138, 190, 244))
	-- אל הפריט ב-(-14, 16, 4)
	stairs({
		Vector3.new(-14, 4, 16),
		Vector3.new(-14, 7, 12),
		Vector3.new(-14, 10, 9),
		Vector3.new(-14, 13, 6),
		Vector3.new(-14, 15, 4),
	}, Color3.fromRGB(244, 202, 116))

	-- פלטפורמות נעות (אתגר קפיצה)
	local function movingPlatform(startPos, endPos, color, time)
		local plat = createPart({
			Name = "MovingPlatform",
			Size = Vector3.new(7, 1, 7),
			Color = color,
			Material = Enum.Material.Neon,
			Position = startPos,
		}, parent)
		local info = TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		TweenService:Create(plat, info, { Position = endPos }):Play()
	end
	movingPlatform(Vector3.new(12, 5, -20), Vector3.new(12, 10, -20), Color3.fromRGB(250, 150, 70), 3)
	movingPlatform(Vector3.new(-24, 6, -2), Vector3.new(-16, 6, -2), Color3.fromRGB(158, 112, 240), 3.5)

	return out
end

-- ---------------------------------------------------------------------------
--  חדר ההלבשה 🪞
--  מראה גדולה + משטחי צבע. דריכה על משטח צובעת מחדש את כל התלבושת.
--  מחזיר רשימת { pad = Part, color = Color3 }
-- ---------------------------------------------------------------------------
function WorldBuilder.buildDressingRoom(parent)
	local origin = Config.DRESSING_ROOM
	local pads = {}

	-- במה
	createPart({
		Name = "DressingFloor",
		Size = Vector3.new(24, 1, 20),
		Color = Color3.fromRGB(240, 198, 224),
		Position = origin + Vector3.new(0, 1, 0),
	}, parent)

	-- מסגרת המראה + זכוכית. החזר האור מתון בכוונה — מראה "מבריקה" מדי
	-- מחזירה את השמיים ומסנוורת.
	createPart({
		Name = "MirrorFrame",
		Size = Vector3.new(16, 15, 1.4),
		Color = Color3.fromRGB(226, 166, 74),
		Material = Enum.Material.SmoothPlastic,
		Position = origin + Vector3.new(0, 8.5, -9),
	}, parent)
	createPart({
		Name = "MirrorGlass",
		Size = Vector3.new(14, 13, 0.6),
		Color = Color3.fromRGB(150, 186, 220),
		Material = Enum.Material.Glass,
		Reflectance = 0.4,
		Position = origin + Vector3.new(0, 8.5, -8.4),
	}, parent)

	-- משטחי הצבע
	local n = #Config.SWATCHES
	local spacing = 3.2
	local startX = -((n - 1) * spacing) / 2
	for i, color in ipairs(Config.SWATCHES) do
		-- המשטח בצבע המדויק שיוחל על התלבושת. פלסטיק ולא ניאון —
		-- משטח ניאון לבן על הרצפה מסנוור.
		local pad = createPart({
			Name = "Swatch_" .. i,
			Size = Vector3.new(2.8, 0.4, 2.8),
			Color = color,
			Material = Enum.Material.SmoothPlastic,
			Position = origin + Vector3.new(startX + (i - 1) * spacing, 1.7, 2),
		}, parent)
		table.insert(pads, { pad = pad, color = color })
	end

	return pads
end

-- ---------------------------------------------------------------------------
--  חנות הבוטיק 💎
--  שלושה כנים, כל אחד עם פריט מסתובב ותג מחיר (אייקון מטבע + מספר).
--  מחזיר רשימת רשומות לחיבור אירועי מגע.
-- ---------------------------------------------------------------------------
function WorldBuilder.buildShop(parent)
	local origin = Config.SHOP_AREA
	local stands = {}

	createPart({
		Name = "ShopFloor",
		Size = Vector3.new(26, 1, 20),
		Color = Color3.fromRGB(224, 206, 242),
		Position = origin + Vector3.new(0, 1, 0),
	}, parent)

	-- גג/שלט של החנות
	createPart({
		Name = "ShopRoof",
		Size = Vector3.new(26, 1.2, 2),
		Color = Color3.fromRGB(236, 96, 156),
		Material = Enum.Material.Neon,
		Position = origin + Vector3.new(0, 12, -9),
	}, parent)
	for _, side in ipairs({ -12, 12 }) do
		createPart({
			Name = "ShopPost",
			Size = Vector3.new(1, 12, 1),
			Color = Color3.fromRGB(228, 138, 186),
			Material = Enum.Material.SmoothPlastic,
			Position = origin + Vector3.new(side, 6.5, -9),
		}, parent)
	end

	local spacing = 8
	local startX = -((#Config.SHOP - 1) * spacing) / 2

	for i, entry in ipairs(Config.SHOP) do
		local base = origin + Vector3.new(startX + (i - 1) * spacing, 0, 0)

		local podium = createPart({
			Name = "Podium_" .. entry.shape,
			Size = Vector3.new(5, 3, 5),
			Color = Color3.fromRGB(206, 190, 228),
			Position = base + Vector3.new(0, 3, 0),
		}, parent)

		-- טבעת זוהר: ירוקה כשאפשר לקנות, אפורה כשאין מספיק מטבעות
		local ring = createPart({
			Name = "Ring",
			Size = Vector3.new(5.4, 0.3, 5.4),
			Color = Color3.fromRGB(126, 122, 140),
			Material = Enum.Material.Neon,
			Position = base + Vector3.new(0, 4.6, 0),
		}, parent)

		-- הפריט עצמו, מרחף מעל הכן
		local display = Config.buildModel(entry.shape, entry.color)
		display:PivotTo(CFrame.new(base + Vector3.new(0, 7.5, 0)))
		display.Parent = parent

		local light = Instance.new("PointLight")
		light.Color = entry.color
		light.Range = 12
		light.Brightness = 1.6
		light.Parent = display.PrimaryPart

		-- תג מחיר: עיגול זהב + מספר (בלי מילים)
		local billboard = Instance.new("BillboardGui")
		billboard.Name = "Price"
		billboard.Size = UDim2.new(0, 110, 0, 56)
		billboard.StudsOffset = Vector3.new(0, 3.4, 0)
		billboard.AlwaysOnTop = true
		billboard.Adornee = display.PrimaryPart
		billboard.Parent = display.PrimaryPart

		local coin = Instance.new("Frame")
		coin.Size = UDim2.new(0, 40, 0, 40)
		coin.Position = UDim2.new(0, 4, 0.5, -20)
		coin.BackgroundColor3 = Config.COINS.Color
		coin.BorderSizePixel = 0
		coin.Parent = billboard
		local coinCorner = Instance.new("UICorner")
		coinCorner.CornerRadius = UDim.new(1, 0)
		coinCorner.Parent = coin

		local priceLabel = Instance.new("TextLabel")
		priceLabel.Size = UDim2.new(0, 60, 0, 44)
		priceLabel.Position = UDim2.new(0, 48, 0.5, -22)
		priceLabel.BackgroundTransparency = 1
		priceLabel.Text = tostring(entry.price)
		priceLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
		priceLabel.TextStrokeTransparency = 0
		priceLabel.TextScaled = true
		priceLabel.Font = Enum.Font.FredokaOne
		priceLabel.Parent = billboard

		-- אזור מגע נדיב סביב הכן
		local zone = createPart({
			Name = "BuyZone",
			Size = Vector3.new(7, 8, 7),
			Transparency = 1,
			CanCollide = false,
			Position = base + Vector3.new(0, 6, 0),
		}, parent)

		table.insert(stands, {
			entry = entry,
			podium = podium,
			ring = ring,
			display = display,
			zone = zone,
			basePosition = base,
		})
	end

	return stands
end

return WorldBuilder
