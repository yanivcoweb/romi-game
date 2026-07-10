--!strict
-- =============================================================================
--  Config.luau  —  לב המשחק "אופנה וזוהר" 👗✨
--  כאן מוגדרים כל פריטי האופנה, הצבעים, המיקומים, הצלילים והכוונונים.
--  רוצים לשנות את המשחק? כמעט הכול נמצא כאן. אין צורך לגעת בשאר הקבצים.
-- =============================================================================

local Config = {}

-- ---------------------------------------------------------------------------
--  כוונונים כלליים
-- ---------------------------------------------------------------------------
Config.WORLD = {
	FloorSize = Vector3.new(130, 2, 130), -- גודל רצפת הבוטיק
	FloorColor = Color3.fromRGB(255, 226, 240), -- ורוד פסטל
	FloorMaterial = Enum.Material.SmoothPlastic,
	SpawnPosition = Vector3.new(0, 4, 46), -- איפה רומי מופיעה
	ResetDelay = 6, -- כמה שניות חוגגים לפני שהמשחק מתחיל מחדש
}

-- מזהי צלילים (rbxassetid). המשוב העיקרי הוא ויזואלי, אז גם בלי צליל המשחק מהנה.
-- אם לא שומעים צליל — אפשר להחליף את המזהים כאן (איך? כתוב ב-README).
Config.SOUNDS = {
	Collect = "rbxassetid://607665037", -- צליל נעים באיסוף פריט
	Win = "rbxassetid://1837768517", -- פנפרה בסיום התלבושת
	Applause = "rbxassetid://131961136", -- מחיאות כפיים
}

-- ---------------------------------------------------------------------------
--  צבעים (פסטל, מתאים לתמה)
-- ---------------------------------------------------------------------------
local LAVENDER = Color3.fromRGB(197, 176, 235)
local LAVENDER_DARK = Color3.fromRGB(170, 148, 214)
local PINK = Color3.fromRGB(255, 150, 190)
local PINK_LIGHT = Color3.fromRGB(255, 190, 214)
local RED = Color3.fromRGB(231, 76, 96)
local CYAN = Color3.fromRGB(120, 220, 235)
local MAGENTA = Color3.fromRGB(230, 90, 170)
local SILVER = Color3.fromRGB(206, 206, 214)
local GOLD = Color3.fromRGB(242, 201, 92)
local GOLD_DARK = Color3.fromRGB(214, 172, 70)

-- ---------------------------------------------------------------------------
--  פריטי האופנה
--  לכל פריט:
--    id      = מזהה ייחודי
--    color   = צבע הזוהר / הבהוב ה-HUD
--    world   = מיקום הפריט בעולם (Vector3)
--    apply   = איך הוא מתלבש על הדמות { bodyPart, offset }
--    parts   = מתוך אילו חלקים בנוי המודל (shape/size/offset/color)
-- ---------------------------------------------------------------------------
Config.ITEMS = {
	{
		id = "hat", -- 👒 כובע
		color = LAVENDER,
		world = Vector3.new(-24, 4.5, 18),
		apply = { bodyPart = "Head", offset = CFrame.new(0, 1.3, 0) },
		parts = {
			{ shape = "block", size = Vector3.new(3, 0.35, 3), offset = Vector3.new(0, 0, 0), color = LAVENDER },
			{ shape = "block", size = Vector3.new(1.7, 1.4, 1.7), offset = Vector3.new(0, 0.85, 0), color = LAVENDER_DARK },
		},
	},
	{
		id = "dress", -- 👗 שמלה
		color = PINK,
		world = Vector3.new(24, 4.5, 18),
		apply = { bodyPart = "HumanoidRootPart", offset = CFrame.new(0, -1.2, 0) },
		parts = {
			{ shape = "block", size = Vector3.new(2.9, 1.9, 2.9), offset = Vector3.new(0, -0.2, 0), color = PINK },
			{ shape = "block", size = Vector3.new(1.35, 1.0, 1.35), offset = Vector3.new(0, 1.05, 0), color = PINK_LIGHT },
		},
	},
	{
		id = "shoes", -- 👠 נעליים
		color = RED,
		world = Vector3.new(-30, 4.5, -18),
		apply = { bodyPart = "HumanoidRootPart", offset = CFrame.new(0, -2.6, 0.1) },
		parts = {
			{ shape = "block", size = Vector3.new(0.9, 0.6, 1.9), offset = Vector3.new(-0.7, 0, 0.2), color = RED },
			{ shape = "block", size = Vector3.new(0.9, 0.6, 1.9), offset = Vector3.new(0.7, 0, 0.2), color = RED },
		},
	},
	{
		id = "makeup", -- 💄 איפור (שפתון)
		color = MAGENTA,
		world = Vector3.new(0, 4.5, -36),
		apply = { bodyPart = "Head", offset = CFrame.new(0.55, -0.1, -0.35) },
		parts = {
			{ shape = "block", size = Vector3.new(0.7, 1.6, 0.7), offset = Vector3.new(0, 0, 0), color = SILVER },
			{ shape = "block", size = Vector3.new(0.62, 0.7, 0.62), offset = Vector3.new(0, 1.05, 0), color = MAGENTA },
		},
	},
	{
		id = "necklace", -- 💎 תכשיט (יהלום) — מוגבה, דורש קפיצה
		color = CYAN,
		world = Vector3.new(28, 12.5, -10),
		apply = { bodyPart = "HumanoidRootPart", offset = CFrame.new(0, 0.5, -0.6) },
		parts = {
			{ shape = "ball", size = Vector3.new(1.7, 1.7, 1.7), offset = Vector3.new(0, 0, 0), color = CYAN, reflectance = 0.35, material = Enum.Material.Glass },
		},
	},
	{
		id = "bag", -- 👜 תיק — הכי גבוה, דורש טיפוס
		color = GOLD,
		world = Vector3.new(-10, 16, 4),
		apply = { bodyPart = "HumanoidRootPart", offset = CFrame.new(0.75, -0.3, 0.6) },
		parts = {
			{ shape = "block", size = Vector3.new(1.9, 1.6, 0.9), offset = Vector3.new(0, 0, 0), color = GOLD },
			{ shape = "block", size = Vector3.new(1.5, 0.3, 0.35), offset = Vector3.new(0, 1.0, 0), color = GOLD_DARK },
		},
	},
}

-- ---------------------------------------------------------------------------
--  buildModel  —  בונה מודל תלת-מימדי של פריט מתוך תיאור החלקים.
--  משמש גם את השרת (פריטים בעולם + הלבשה על הדמות)
--  וגם את הלקוח (אייקונים ב-HUD). מקור אמת אחד לצורת כל פריט.
-- ---------------------------------------------------------------------------
function Config.buildModel(item)
	local model = Instance.new("Model")
	model.Name = item.id

	-- חלק שורש בלתי-נראה במרכז, כדי ש-PivotTo יעבוד בצורה צפויה
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(0.2, 0.2, 0.2)
	root.Transparency = 1
	root.CanCollide = false
	root.CanQuery = false
	root.Anchored = true
	root.CFrame = CFrame.new(0, 0, 0)
	root.Parent = model
	model.PrimaryPart = root

	for _, d in ipairs(item.parts) do
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.Size = d.size
		p.Color = d.color
		p.Material = d.material or Enum.Material.SmoothPlastic
		p.Reflectance = d.reflectance or 0
		if d.shape == "ball" then
			p.Shape = Enum.PartType.Ball
		end
		p.CFrame = CFrame.new(d.offset)
		p.Parent = model
	end

	return model
end

return Config
