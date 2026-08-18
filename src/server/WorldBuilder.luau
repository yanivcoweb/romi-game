-- =============================================================================
--  WorldBuilder.luau  —  בונה את עולם הבוטיק מהקוד (בלי לגרור דבר בסטודיו)
--  כולל: רצפה, מסלול תצוגה, קשתות, מדרגות, פלטפורמות נעות,
--         חדר הלבשה עם מראה וגווני צבע, וחנות הבוטיק.
-- =============================================================================

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Cosmetics = require(script.Parent:WaitForChild("Cosmetics"))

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
--  בובת תצוגה 🧍 — "דמות" מינימלית (ראש + גוף שקופים למחצה) שאפשר להלביש
--  עליה פריטים בעזרת Cosmetics.apply, בדיוק כמו על שחקנית אמיתית.
--  headOnly = רק ראש (לשיער ולפרצופים).
-- ---------------------------------------------------------------------------
local function buildMannequin(position, headOnly, parent)
	local model = Instance.new("Model")
	model.Name = "Mannequin"

	local root = createPart({
		Name = "HumanoidRootPart",
		Size = Vector3.new(2, 2, 1),
		Color = Color3.fromRGB(236, 226, 240),
		Transparency = headOnly and 1 or 0.35,
		CanCollide = false,
		CanQuery = false,
		Position = position,
	}, model)
	root.CFrame = CFrame.new(position)

	local head = createPart({
		Name = "Head",
		Size = Vector3.new(1.2, 1.2, 1.2),
		Shape = Enum.PartType.Ball,
		Color = Color3.fromRGB(246, 214, 190),
		CanCollide = false,
		CanQuery = false,
	}, model)
	head.CFrame = CFrame.new(position + Vector3.new(0, headOnly and 0 or 1.6, 0))

	model.PrimaryPart = root
	model.Parent = parent
	return model
end
WorldBuilder.buildMannequin = buildMannequin

-- ---------------------------------------------------------------------------
--  תג מחיר מעל פריט: עיגול (מטבע זהב / רובקס) + מספר. בלי מילים.
--  kind = "coins" | "robux"
-- ---------------------------------------------------------------------------
local function priceTag(adornee, kind, text)
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "Price"
	billboard.Size = UDim2.new(0, 110, 0, 56)
	billboard.StudsOffset = Vector3.new(0, 3.4, 0)
	billboard.AlwaysOnTop = true
	billboard.Adornee = adornee
	billboard.Parent = adornee

	local icon = Instance.new("Frame")
	icon.Size = UDim2.new(0, 40, 0, 40)
	icon.Position = UDim2.new(0, 4, 0.5, -20)
	icon.BackgroundColor3 = kind == "robux" and Color3.fromRGB(70, 200, 120) or Config.COINS.Color
	icon.BorderSizePixel = 0
	icon.Parent = billboard
	local iconCorner = Instance.new("UICorner")
	iconCorner.CornerRadius = UDim.new(1, 0)
	iconCorner.Parent = icon

	if kind == "robux" then
		-- אייקון הרובקס המובנה של רובלוקס
		local img = Instance.new("ImageLabel")
		img.Size = UDim2.new(0.7, 0, 0.7, 0)
		img.Position = UDim2.new(0.15, 0, 0.15, 0)
		img.BackgroundTransparency = 1
		img.Image = "rbxasset://textures/ui/common/robux.png"
		img.ImageColor3 = Color3.fromRGB(255, 255, 255)
		img.Parent = icon
	end

	local label = Instance.new("TextLabel")
	label.Name = "Amount"
	label.Size = UDim2.new(0, 60, 0, 44)
	label.Position = UDim2.new(0, 48, 0.5, -22)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.TextStrokeTransparency = 0
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.Parent = billboard

	return billboard
end
WorldBuilder.priceTag = priceTag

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
	local out = { swatches = {}, stylePads = {}, mannequins = {} }

	-- במה
	createPart({
		Name = "DressingFloor",
		Size = Vector3.new(34, 1, 32),
		Color = Color3.fromRGB(240, 198, 224),
		Position = origin + Vector3.new(0, 1, 0),
	}, parent)

	-- מסגרת המראה + זכוכית. החזר האור מתון בכוונה — מראה "מבריקה" מדי
	-- מחזירה את השמיים ומסנוורת.
	createPart({
		Name = "MirrorFrame",
		Size = Vector3.new(18, 15, 1.4),
		Color = Color3.fromRGB(226, 166, 74),
		Material = Enum.Material.SmoothPlastic,
		Position = origin + Vector3.new(0, 8.5, -15),
	}, parent)
	createPart({
		Name = "MirrorGlass",
		Size = Vector3.new(16, 13, 0.6),
		Color = Color3.fromRGB(150, 186, 220),
		Material = Enum.Material.Glass,
		Reflectance = 0.4,
		Position = origin + Vector3.new(0, 8.5, -14.4),
	}, parent)

	-- שורה 1: משטחי הצבע (הכי קרוב למראה)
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
			Position = origin + Vector3.new(startX + (i - 1) * spacing, 1.7, -9),
		}, parent)
		table.insert(out.swatches, { pad = pad, color = color })
	end

	-- שורות 2-4: שיער / פרצוף / תלבושת.
	-- כל משטח = ריבוע צבעוני על הרצפה + בובת תצוגה שמראה בדיוק מה מקבלים.
	local rows = {
		{ kind = "hair", z = -2, list = Config.STYLE.hair, padColor = Color3.fromRGB(250, 214, 150), headOnly = true },
		{ kind = "face", z = 5, list = Config.STYLE.face, padColor = Color3.fromRGB(190, 226, 250), headOnly = true },
		{ kind = "outfit", z = 12, list = Config.STYLE.outfits, padColor = Color3.fromRGB(230, 190, 245), headOnly = false },
	}
	local styleSpacing = 7
	for _, row in ipairs(rows) do
		local count = #row.list
		local sx = -((count - 1) * styleSpacing) / 2

		-- פס צבע לאורך השורה — כדי שרואים "זו שורה של דבר אחד"
		createPart({
			Name = "StyleRowStrip_" .. row.kind,
			Size = Vector3.new(count * styleSpacing, 0.25, 5.4),
			Color = row.padColor,
			Position = origin + Vector3.new(0, 1.62, row.z),
		}, parent)

		for i, entry in ipairs(row.list) do
			local pos = origin + Vector3.new(sx + (i - 1) * styleSpacing, 0, row.z)

			local pad = createPart({
				Name = "StylePad_" .. row.kind .. "_" .. i,
				Size = Vector3.new(4.2, 0.4, 4.2),
				Color = Color3.fromRGB(255, 255, 255),
				Position = pos + Vector3.new(0, 1.85, 0),
			}, parent)

			-- בובת תצוגה מרחפת מעל המשטח
			local mannequin = buildMannequin(pos + Vector3.new(0, row.headOnly and 5 or 5.2, 0), row.headOnly, parent)
			if row.kind == "outfit" then
				for _, item in ipairs(entry.items) do
					Cosmetics.apply(mannequin, item.shape, item.color)
				end
			else
				Cosmetics.apply(mannequin, entry.shape, entry.color)
			end
			table.insert(out.mannequins, { model = mannequin, base = mannequin:GetPivot(), phase = i })

			-- אזור מגע נדיב
			local zone = createPart({
				Name = "StyleZone",
				Size = Vector3.new(4.6, 4, 4.6),
				Transparency = 1,
				CanCollide = false,
				Position = pos + Vector3.new(0, 3.5, 0),
			}, parent)

			table.insert(out.stylePads, { kind = row.kind, entry = entry, pad = pad, zone = zone, position = pos })
		end
	end

	return out
end

-- ---------------------------------------------------------------------------
--  חנות הבוטיק 💎
--  שלושה כנים, כל אחד עם פריט מסתובב ותג מחיר (אייקון מטבע + מספר).
--  מחזיר רשימת רשומות לחיבור אירועי מגע.
-- ---------------------------------------------------------------------------
--  שורה קדמית: פריטים במטבעות. שורה אחורית: פריטי רובקס (Game Pass).
--  מחזיר { coinStands = {...}, robuxStands = {...} }
function WorldBuilder.buildShop(parent)
	local origin = Config.SHOP_AREA
	local out = { coinStands = {}, robuxStands = {} }

	createPart({
		Name = "ShopFloor",
		Size = Vector3.new(28, 1, 28),
		Color = Color3.fromRGB(224, 206, 242),
		Position = origin + Vector3.new(0, 1, 0),
	}, parent)

	-- גג/שלט של החנות
	createPart({
		Name = "ShopRoof",
		Size = Vector3.new(28, 1.2, 2),
		Color = Color3.fromRGB(236, 96, 156),
		Material = Enum.Material.Neon,
		Position = origin + Vector3.new(0, 12, -13),
	}, parent)
	for _, side in ipairs({ -13, 13 }) do
		createPart({
			Name = "ShopPost",
			Size = Vector3.new(1, 12, 1),
			Color = Color3.fromRGB(228, 138, 186),
			Material = Enum.Material.SmoothPlastic,
			Position = origin + Vector3.new(side, 6.5, -13),
		}, parent)
	end

	-- כן תצוגה יחיד. kind = "coins" | "robux"
	local function buildStand(entry, base, kind, priceText)
		local isRobux = kind == "robux"
		local podium = createPart({
			Name = "Podium_" .. entry.shape,
			Size = Vector3.new(5, 3, 5),
			Color = isRobux and Color3.fromRGB(226, 196, 120) or Color3.fromRGB(206, 190, 228),
			Position = base + Vector3.new(0, 3, 0),
		}, parent)

		-- טבעת זוהר: ירוקה כשאפשר לקנות, אפורה כשאין מספיק מטבעות.
		-- בכני הרובקס: סגול-רובקס, וזהב אחרי שנקנה.
		local ring = createPart({
			Name = "Ring",
			Size = Vector3.new(5.4, 0.3, 5.4),
			Color = isRobux and Color3.fromRGB(150, 110, 240) or Color3.fromRGB(126, 122, 140),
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

		local tag = priceTag(display.PrimaryPart, kind, priceText)

		-- אזור מגע נדיב סביב הכן
		local zone = createPart({
			Name = "BuyZone",
			Size = Vector3.new(6.5, 8, 6.5),
			Transparency = 1,
			CanCollide = false,
			Position = base + Vector3.new(0, 6, 0),
		}, parent)

		return {
			entry = entry,
			podium = podium,
			ring = ring,
			display = display,
			tag = tag,
			zone = zone,
			basePosition = base,
		}
	end

	local spacing = 8

	-- שורה קדמית — מטבעות
	local startX = -((#Config.SHOP - 1) * spacing) / 2
	for i, entry in ipairs(Config.SHOP) do
		local base = origin + Vector3.new(startX + (i - 1) * spacing, 0, 5)
		table.insert(out.coinStands, buildStand(entry, base, "coins", tostring(entry.price)))
	end

	-- שורה אחורית — רובקס. המחיר נשלף מרובלוקס אח"כ (GameManager); בינתיים ריק.
	startX = -((#Config.ROBUX_SHOP - 1) * spacing) / 2
	for i, entry in ipairs(Config.ROBUX_SHOP) do
		local base = origin + Vector3.new(startX + (i - 1) * spacing, 0, -5)
		table.insert(out.robuxStands, buildStand(entry, base, "robux", ""))
	end

	return out
end

-- ---------------------------------------------------------------------------
--  פארקור 🧗 — מגדל ספירלי
--  פלטפורמות צבעוניות שעולות בסיבוב. כל RewardEvery פלטפורמות: משטח פרס
--  גדול עם אביזר מרחף מעליו. חלק מהפלטפורמות הרגילות מרחפות למעלה-למטה.
--  מחזיר { rewardPads = { {entry, index, zone, display, position} }, top = Vector3 }
-- ---------------------------------------------------------------------------
function WorldBuilder.buildParkour(parent)
	local P = Config.PARKOUR
	local center = P.Center
	local out = { rewardPads = {}, top = nil }

	-- משטח התחלה גדול ליד הבסיס
	local startAngle = 0
	local startPos = center + Vector3.new(math.cos(startAngle) * P.Radius, 2, math.sin(startAngle) * P.Radius)
	createPart({
		Name = "ParkourStart",
		Size = Vector3.new(9, 1, 9),
		Color = Color3.fromRGB(120, 226, 190),
		Position = startPos,
	}, parent)

	-- עמוד מרכזי — נותן תחושת "מגדל" ועוזר להתמצא
	local totalHeight = P.Platforms * P.StepHeight + 6
	createPart({
		Name = "ParkourPole",
		Size = Vector3.new(2.5, totalHeight, 2.5),
		Color = Color3.fromRGB(236, 200, 232),
		Position = center + Vector3.new(0, totalHeight / 2, 0),
	}, parent)

	local rewardIdx = 0
	for i = 1, P.Platforms do
		local angle = math.rad(startAngle + i * P.AngleStep)
		local pos = center + Vector3.new(math.cos(angle) * P.Radius, 2 + i * P.StepHeight, math.sin(angle) * P.Radius)
		local color = P.Colors[((i - 1) % #P.Colors) + 1]
		local isReward = (i % P.RewardEvery == 0)

		if isReward then
			rewardIdx += 1
			local entry = P.Rewards[rewardIdx]

			local pad = createPart({
				Name = "RewardPad_" .. i,
				Size = Vector3.new(9, 1, 9),
				Color = Color3.fromRGB(255, 232, 150),
				Position = pos,
			}, parent)
			-- טבעת ניאון סביב משטח הפרס
			createPart({
				Name = "RewardRing",
				Size = Vector3.new(9.4, 0.3, 9.4),
				Color = Color3.fromRGB(255, 190, 90),
				Material = Enum.Material.Neon,
				Position = pos + Vector3.new(0, 0.5, 0),
			}, parent)

			local display, zone
			if entry then
				display = Config.buildModel(entry.shape, entry.color)
				display:PivotTo(CFrame.new(pos + Vector3.new(0, 4.5, 0)))
				display.Parent = parent
				local light = Instance.new("PointLight")
				light.Color = entry.color
				light.Range = 14
				light.Brightness = 2
				light.Parent = display.PrimaryPart
				Cosmetics.sparkleEmitter(entry.color, 10).Parent = display.PrimaryPart
			end
			zone = createPart({
				Name = "RewardZone",
				Size = Vector3.new(9, 6, 9),
				Transparency = 1,
				CanCollide = false,
				Position = pos + Vector3.new(0, 3.5, 0),
			}, parent)

			table.insert(out.rewardPads, {
				entry = entry,
				index = rewardIdx,
				pad = pad,
				zone = zone,
				display = display,
				position = pos,
			})
			if i == P.Platforms then
				out.top = pos
			end
		else
			local plat = createPart({
				Name = "ParkourStep_" .. i,
				Size = P.PlatformSize,
				Color = color,
				Position = pos,
			}, parent)
			-- כל פלטפורמה רביעית מרחפת למעלה-למטה (אתגר תזמון קטן)
			if i % 4 == 2 then
				local info = TweenInfo.new(2.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
				plat.Material = Enum.Material.Neon
				TweenService:Create(plat, info, { Position = pos + Vector3.new(0, 1.4, 0) }):Play()
			end
		end
	end

	-- אם הפלטפורמה האחרונה לא הייתה פרס — הוסיפו משטח פסגה
	if not out.top then
		local angle = math.rad(startAngle + (P.Platforms + 1) * P.AngleStep)
		local pos = center + Vector3.new(math.cos(angle) * P.Radius, 2 + (P.Platforms + 1) * P.StepHeight, math.sin(angle) * P.Radius)
		createPart({ Name = "ParkourTop", Size = Vector3.new(9, 1, 9), Color = Color3.fromRGB(255, 232, 150), Position = pos }, parent)
		out.top = pos
	end

	-- כוכב ניאון על הפסגה 🌟
	local star = createPart({
		Name = "TopStar",
		Size = Vector3.new(3, 3, 3),
		Shape = Enum.PartType.Ball,
		Color = Color3.fromRGB(255, 220, 110),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Position = center + Vector3.new(0, totalHeight + 3, 0),
	}, parent)
	local starLight = Instance.new("PointLight")
	starLight.Color = Color3.fromRGB(255, 220, 110)
	starLight.Range = 30
	starLight.Brightness = 2
	starLight.Parent = star

	return out
end

return WorldBuilder
