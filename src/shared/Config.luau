-- =============================================================================
--  Config.luau  —  לב המשחק "אופנה וזוהר" 👗✨
--  כאן מוגדר כל התוכן: צורות הפריטים, השלבים, החנות (מטבעות + רובקס),
--  המטבעות, הסגנון בחדר ההלבשה (שיער/פרצוף/תלבושת), הפארקור, השירים והצבעים.
--  רוצים לשנות את המשחק? כמעט הכול נמצא כאן.
-- =============================================================================

local Config = {}

local V3 = Vector3.new
local CF = CFrame.new

-- ---------------------------------------------------------------------------
--  לוח הצבעים
-- ---------------------------------------------------------------------------
local C = {
	pink = Color3.fromRGB(255, 150, 190),
	pinkLight = Color3.fromRGB(255, 198, 220),
	rose = Color3.fromRGB(240, 110, 140),
	magenta = Color3.fromRGB(230, 90, 170),
	lavender = Color3.fromRGB(197, 176, 235),
	violet = Color3.fromRGB(165, 130, 230),
	skyblue = Color3.fromRGB(150, 200, 245),
	cyan = Color3.fromRGB(120, 220, 235),
	turquoise = Color3.fromRGB(90, 210, 195),
	mint = Color3.fromRGB(160, 235, 185),
	gold = Color3.fromRGB(242, 201, 92),
	sun = Color3.fromRGB(255, 225, 120),
	orange = Color3.fromRGB(255, 170, 95),
	coral = Color3.fromRGB(255, 130, 120),
	red = Color3.fromRGB(231, 76, 96),
	white = Color3.fromRGB(250, 250, 255),
	silver = Color3.fromRGB(206, 206, 214),
	-- צבעי שיער
	blonde = Color3.fromRGB(245, 214, 120),
	brown = Color3.fromRGB(120, 78, 50),
	black = Color3.fromRGB(45, 40, 50),
	-- צבעי פנים
	ink = Color3.fromRGB(35, 30, 40),
	blush = Color3.fromRGB(255, 150, 170),
	lips = Color3.fromRGB(220, 70, 100),
}
Config.COLORS = C

-- הבהרה/הכהיה של צבע (משמש כדי שלכל פריט יהיו גוונים מתוך צבע אחד)
function Config.tint(color, shade)
	return Color3.new(
		math.clamp(color.R * shade, 0, 1),
		math.clamp(color.G * shade, 0, 1),
		math.clamp(color.B * shade, 0, 1)
	)
end

-- ---------------------------------------------------------------------------
--  כוונונים כלליים
-- ---------------------------------------------------------------------------
Config.WORLD = {
	FloorSize = V3(150, 2, 150),
	FloorMaterial = Enum.Material.SmoothPlastic,
	SpawnPosition = V3(0, 4, 46),
	ResetDelay = 8, -- כמה שניות נמשכת תצוגת האופנה לפני השלב הבא
}

-- מיקום חדר ההלבשה והחנות (משני צידי נקודת ההופעה)
Config.DRESSING_ROOM = V3(-40, 0, 36)
Config.SHOP_AREA = V3(40, 0, 36)

-- ---------------------------------------------------------------------------
--  צלילים
--  Ping הוא צליל מובנה של רובלוקס — תמיד עובד, בלי תלות בקטלוג.
--  ממנו נגזרים כל צלילי המשחק ע"י שינוי גובה (PlaybackSpeed).
--  Playlist/Applause הם מזהי קטלוג — שיר שלא נטען פשוט מדולג (ראו README).
-- ---------------------------------------------------------------------------
Config.SOUNDS = {
	Ping = "rbxasset://sounds/electronicpingshort.wav",
	-- 🎵 שירים ברקע — מתנגנים אחד אחרי השני בלולאה. אפשר להוסיף/להסיר שורות.
	Playlist = {
		"rbxassetid://1837768517",
		"rbxassetid://1841647093",
		"rbxassetid://1843463175",
		"rbxassetid://1839246711",
		"rbxassetid://1846368430",
	},
	MusicVolume = 0.18,
	Applause = "rbxassetid://131961136", -- מחיאות כפיים (ניתן להחליף)
}

-- אנימציית ריקוד לתצוגת האופנה (אנימציה רשמית של רובלוקס)
Config.ANIMATIONS = {
	Dance = "rbxassetid://507771019",
}

-- ---------------------------------------------------------------------------
--  ספריית הצורות
--  כל צורה מוגדרת פעם אחת ומשמשת בכל השלבים בצבעים שונים.
--    apply = לאיזה חלק גוף הפריט נצמד וכמה להזיז אותו
--    parts = מאילו קוביות/כדורים הוא בנוי
--    shade = כמה בהיר/כהה החלק ביחס לצבע הפריט (1 = בדיוק הצבע)
-- ---------------------------------------------------------------------------
Config.SHAPES = {
	hat = { -- 👒 כובע
		apply = { part = "Head", offset = CF(0, 1.3, 0) },
		parts = {
			{ shape = "block", size = V3(3, 0.35, 3), offset = V3(0, 0, 0), shade = 1 },
			{ shape = "block", size = V3(1.7, 1.4, 1.7), offset = V3(0, 0.85, 0), shade = 0.8 },
		},
	},
	crown = { -- 👑 כתר
		apply = { part = "Head", offset = CF(0, 1.15, 0) },
		parts = {
			{ shape = "block", size = V3(2, 0.6, 2), offset = V3(0, 0, 0), shade = 1, material = Enum.Material.Neon },
			{ shape = "block", size = V3(0.35, 1, 0.35), offset = V3(0, 0.7, 0.75), shade = 1.25 },
			{ shape = "block", size = V3(0.35, 1, 0.35), offset = V3(0.75, 0.7, 0), shade = 1.25 },
			{ shape = "block", size = V3(0.35, 1, 0.35), offset = V3(-0.75, 0.7, 0), shade = 1.25 },
			{ shape = "block", size = V3(0.35, 1, 0.35), offset = V3(0, 0.7, -0.75), shade = 1.25 },
		},
	},
	dress = { -- 👗 שמלה
		apply = { part = "HumanoidRootPart", offset = CF(0, -1.2, 0) },
		parts = {
			{ shape = "block", size = V3(2.9, 1.9, 2.9), offset = V3(0, -0.2, 0), shade = 1 },
			{ shape = "block", size = V3(1.35, 1, 1.35), offset = V3(0, 1.05, 0), shade = 1.3 },
		},
	},
	skirt = { -- 🩱 חצאית
		apply = { part = "HumanoidRootPart", offset = CF(0, -1.4, 0) },
		parts = {
			{ shape = "block", size = V3(3.1, 1.3, 3.1), offset = V3(0, 0, 0), shade = 1 },
			{ shape = "block", size = V3(2.3, 0.4, 2.3), offset = V3(0, 0.8, 0), shade = 0.78 },
		},
	},
	shoes = { -- 👠 נעליים
		apply = { part = "HumanoidRootPart", offset = CF(0, -2.6, 0.1) },
		parts = {
			{ shape = "block", size = V3(0.9, 0.6, 1.9), offset = V3(-0.7, 0, 0.2), shade = 1 },
			{ shape = "block", size = V3(0.9, 0.6, 1.9), offset = V3(0.7, 0, 0.2), shade = 1 },
		},
	},
	boots = { -- 👢 מגפיים
		apply = { part = "HumanoidRootPart", offset = CF(0, -2.3, 0.1) },
		parts = {
			{ shape = "block", size = V3(1, 1.5, 1.9), offset = V3(-0.7, 0, 0.2), shade = 1 },
			{ shape = "block", size = V3(1, 1.5, 1.9), offset = V3(0.7, 0, 0.2), shade = 1 },
			{ shape = "block", size = V3(1.1, 0.3, 2), offset = V3(-0.7, 0.8, 0.2), shade = 1.3 },
			{ shape = "block", size = V3(1.1, 0.3, 2), offset = V3(0.7, 0.8, 0.2), shade = 1.3 },
		},
	},
	makeup = { -- 💄 שפתון
		apply = { part = "Head", offset = CF(0.55, -0.1, -0.35) },
		parts = {
			{ shape = "block", size = V3(0.7, 1.6, 0.7), offset = V3(0, 0, 0), shade = 0.55 },
			{ shape = "block", size = V3(0.62, 0.7, 0.62), offset = V3(0, 1.05, 0), shade = 1 },
		},
	},
	necklace = { -- 💎 תכשיט
		apply = { part = "HumanoidRootPart", offset = CF(0, 0.5, -0.6) },
		parts = {
			{
				shape = "ball",
				size = V3(1.7, 1.7, 1.7),
				offset = V3(0, 0, 0),
				shade = 1,
				material = Enum.Material.Glass,
				reflectance = 0.35,
			},
		},
	},
	earrings = { -- 💠 עגילים
		apply = { part = "Head", offset = CF(0, -0.35, 0) },
		parts = {
			{ shape = "ball", size = V3(0.6, 0.6, 0.6), offset = V3(-1, 0, 0), shade = 1, material = Enum.Material.Neon },
			{ shape = "ball", size = V3(0.6, 0.6, 0.6), offset = V3(1, 0, 0), shade = 1, material = Enum.Material.Neon },
		},
	},
	bag = { -- 👜 תיק
		apply = { part = "HumanoidRootPart", offset = CF(0.75, -0.3, 0.6) },
		parts = {
			{ shape = "block", size = V3(1.9, 1.6, 0.9), offset = V3(0, 0, 0), shade = 1 },
			{ shape = "block", size = V3(1.5, 0.3, 0.35), offset = V3(0, 1, 0), shade = 0.75 },
		},
	},
	-- --- פריטי החנות בלבד ---
	glasses = { -- 🕶️ משקפי שמש
		apply = { part = "Head", offset = CF(0, 0.15, -0.72) },
		parts = {
			{ shape = "block", size = V3(0.85, 0.55, 0.2), offset = V3(-0.45, 0, 0), shade = 1 },
			{ shape = "block", size = V3(0.85, 0.55, 0.2), offset = V3(0.45, 0, 0), shade = 1 },
			{ shape = "block", size = V3(0.3, 0.15, 0.18), offset = V3(0, 0.05, 0), shade = 0.6 },
		},
	},
	wings = { -- 🦋 כנפיים
		apply = { part = "HumanoidRootPart", offset = CF(0, 0.4, 0.75) },
		parts = {
			{ shape = "block", size = V3(2.6, 3, 0.25), offset = V3(-1.6, 0.3, 0), rot = V3(0, 0, 22), shade = 1, material = Enum.Material.Neon },
			{ shape = "block", size = V3(2.6, 3, 0.25), offset = V3(1.6, 0.3, 0), rot = V3(0, 0, -22), shade = 1, material = Enum.Material.Neon },
			{ shape = "block", size = V3(1.6, 1.8, 0.22), offset = V3(-1.5, -1.2, 0), rot = V3(0, 0, 12), shade = 1.25, material = Enum.Material.Neon },
			{ shape = "block", size = V3(1.6, 1.8, 0.22), offset = V3(1.5, -1.2, 0), rot = V3(0, 0, -12), shade = 1.25, material = Enum.Material.Neon },
		},
	},
	halo = { -- ✨ הילה
		apply = { part = "Head", offset = CF(0, 1.7, 0) },
		parts = {
			{
				shape = "cylinder",
				size = V3(0.25, 2.4, 2.4),
				offset = V3(0, 0, 0),
				rot = V3(0, 0, 90),
				shade = 1,
				material = Enum.Material.Neon,
			},
		},
	},

	-- --- פריטי רובקס (Game Pass) — נדירים ונוצצים ---
	tiara = { -- 👸 נזר יהלומים
		apply = { part = "Head", offset = CF(0, 0.85, 0) },
		parts = {
			{ shape = "block", size = V3(1.7, 0.22, 1.7), offset = V3(0, 0, 0), shade = 1, material = Enum.Material.Neon },
			{ shape = "ball", size = V3(0.7, 0.7, 0.7), offset = V3(0, 0.45, -0.75), shade = 1.35, material = Enum.Material.Glass, reflectance = 0.5 },
			{ shape = "ball", size = V3(0.4, 0.4, 0.4), offset = V3(-0.6, 0.28, -0.6), shade = 1.3, material = Enum.Material.Glass, reflectance = 0.5 },
			{ shape = "ball", size = V3(0.4, 0.4, 0.4), offset = V3(0.6, 0.28, -0.6), shade = 1.3, material = Enum.Material.Glass, reflectance = 0.5 },
		},
	},
	cape = { -- 🦸 גלימה
		apply = { part = "HumanoidRootPart", offset = CF(0, 0.3, 0.75) },
		parts = {
			{ shape = "block", size = V3(2.5, 3.6, 0.22), offset = V3(0, -1.5, 0.25), rot = V3(-8, 0, 0), shade = 1 },
			{ shape = "block", size = V3(2.3, 0.35, 0.7), offset = V3(0, 0.35, -0.2), shade = 1.3 },
		},
	},
	unicorn = { -- 🦄 קרן חד-קרן
		apply = { part = "Head", offset = CF(0, 0.75, -0.2) },
		parts = {
			{ shape = "block", size = V3(0.55, 0.55, 0.55), offset = V3(0, 0.2, 0), rot = V3(-15, 45, 0), shade = 1, material = Enum.Material.Neon },
			{ shape = "block", size = V3(0.4, 0.55, 0.4), offset = V3(0, 0.7, -0.13), rot = V3(-15, 45, 0), shade = 1.15, material = Enum.Material.Neon },
			{ shape = "block", size = V3(0.25, 0.55, 0.25), offset = V3(0, 1.2, -0.27), rot = V3(-15, 45, 0), shade = 1.3, material = Enum.Material.Neon },
			{ shape = "ball", size = V3(0.28, 0.28, 0.28), offset = V3(0, 1.5, -0.35), shade = 1.4, material = Enum.Material.Neon },
		},
	},

	-- --- פרסי הפארקור 🧗 — מקבלים אותם בטיפוס על המגדל ---
	bow = { -- 🎀 פפיון לשיער
		apply = { part = "Head", offset = CF(0.55, 0.75, 0.15) },
		parts = {
			{ shape = "block", size = V3(0.9, 0.6, 0.35), offset = V3(-0.5, 0, 0), rot = V3(0, 0, 25), shade = 1 },
			{ shape = "block", size = V3(0.9, 0.6, 0.35), offset = V3(0.5, 0, 0), rot = V3(0, 0, -25), shade = 1 },
			{ shape = "ball", size = V3(0.42, 0.42, 0.42), offset = V3(0, 0, 0), shade = 1.3 },
		},
	},
	wand = { -- ⭐ שרביט קסמים
		apply = { part = "HumanoidRootPart", offset = CF(1.35, -0.2, -0.3) },
		parts = {
			{ shape = "block", size = V3(0.16, 2.2, 0.16), offset = V3(0, 0, 0), shade = 0.7 },
			{ shape = "ball", size = V3(0.7, 0.7, 0.7), offset = V3(0, 1.3, 0), shade = 1.3, material = Enum.Material.Neon },
			{ shape = "ball", size = V3(0.3, 0.3, 0.3), offset = V3(0.45, 1.6, 0), shade = 1.4, material = Enum.Material.Neon },
			{ shape = "ball", size = V3(0.3, 0.3, 0.3), offset = V3(-0.45, 1.6, 0), shade = 1.4, material = Enum.Material.Neon },
		},
	},
	balloon = { -- 🎈 בלון
		apply = { part = "HumanoidRootPart", offset = CF(-1.2, 2.4, 0.5) },
		parts = {
			{ shape = "block", size = V3(0.06, 2.6, 0.06), offset = V3(0, -1.2, 0), shade = 0.35 },
			{ shape = "ball", size = V3(1.5, 1.5, 1.5), offset = V3(0, 0.6, 0), shade = 1, material = Enum.Material.Glass, reflectance = 0.25 },
		},
	},
	rainbow = { -- 🌈 קשת מאחורי הראש
		apply = { part = "Head", offset = CF(0, 0.6, 0.85) },
		parts = {
			{ shape = "cylinder", size = V3(0.18, 3.4, 3.4), offset = V3(0, 0, 0.3), rot = V3(0, 90, 0), color = Color3.fromRGB(240, 90, 110), material = Enum.Material.Neon },
			{ shape = "cylinder", size = V3(0.18, 2.7, 2.7), offset = V3(0, 0, 0.15), rot = V3(0, 90, 0), color = Color3.fromRGB(250, 205, 90), material = Enum.Material.Neon },
			{ shape = "cylinder", size = V3(0.18, 2.0, 2.0), offset = V3(0, 0, 0), rot = V3(0, 90, 0), color = Color3.fromRGB(110, 190, 245), material = Enum.Material.Neon },
			{ shape = "cylinder", size = V3(0.18, 1.3, 1.3), offset = V3(0, 0, -0.15), rot = V3(0, 90, 0), color = Color3.fromRGB(180, 130, 240), material = Enum.Material.Neon },
		},
	},

	-- --- שיער 💇 (category = "hair": בוחרים אחד, והוא מחליף את הקודם) ---
	hairLong = { -- שיער ארוך
		category = "hair",
		apply = { part = "Head", offset = CF(0, 0, 0) },
		parts = {
			{ shape = "block", size = V3(1.45, 0.55, 1.45), offset = V3(0, 0.5, 0.05), shade = 1 },
			{ shape = "block", size = V3(1.45, 2.4, 0.45), offset = V3(0, -0.7, 0.75), shade = 0.92 },
			{ shape = "block", size = V3(0.4, 1.8, 1.2), offset = V3(-0.75, -0.35, 0.2), shade = 0.96 },
			{ shape = "block", size = V3(0.4, 1.8, 1.2), offset = V3(0.75, -0.35, 0.2), shade = 0.96 },
		},
	},
	hairPonytail = { -- קוקו
		category = "hair",
		apply = { part = "Head", offset = CF(0, 0, 0) },
		parts = {
			{ shape = "block", size = V3(1.45, 0.55, 1.45), offset = V3(0, 0.5, 0.05), shade = 1 },
			{ shape = "ball", size = V3(0.75, 0.75, 0.75), offset = V3(0, 0.55, 0.85), shade = 1.1 },
			{ shape = "block", size = V3(0.5, 1.7, 0.5), offset = V3(0, -0.5, 0.95), shade = 0.94 },
			{ shape = "block", size = V3(0.5, 0.25, 0.5), offset = V3(0, 0.15, 0.95), shade = 1.35 }, -- גומייה
		},
	},
	hairBuns = { -- שני קוקואים
		category = "hair",
		apply = { part = "Head", offset = CF(0, 0, 0) },
		parts = {
			{ shape = "block", size = V3(1.45, 0.55, 1.45), offset = V3(0, 0.5, 0.05), shade = 1 },
			{ shape = "ball", size = V3(0.9, 0.9, 0.9), offset = V3(-0.8, 0.8, 0), shade = 1.05 },
			{ shape = "ball", size = V3(0.9, 0.9, 0.9), offset = V3(0.8, 0.8, 0), shade = 1.05 },
		},
	},
	hairBob = { -- קארה קצר
		category = "hair",
		apply = { part = "Head", offset = CF(0, 0, 0) },
		parts = {
			{ shape = "block", size = V3(1.55, 0.6, 1.55), offset = V3(0, 0.45, 0), shade = 1 },
			{ shape = "block", size = V3(0.42, 1.2, 1.55), offset = V3(-0.72, -0.25, 0), shade = 0.94 },
			{ shape = "block", size = V3(0.42, 1.2, 1.55), offset = V3(0.72, -0.25, 0), shade = 0.94 },
			{ shape = "block", size = V3(1.55, 1.2, 0.42), offset = V3(0, -0.25, 0.7), shade = 0.9 },
		},
	},

	-- --- פרצופים 😊 (category = "face": מסתירים את הפרצוף המקורי ומחליפים) ---
	-- העיניים והפה בצבע קבוע (color) — משטחי הצבע לא משנים אותם, רק את הלחיים.
	faceHappy = {
		category = "face",
		hidesFace = true,
		apply = { part = "Head", offset = CF(0, 0, 0) },
		parts = {
			{ shape = "ball", size = V3(0.3, 0.3, 0.3), offset = V3(-0.32, 0.15, -0.58), color = C.ink },
			{ shape = "ball", size = V3(0.3, 0.3, 0.3), offset = V3(0.32, 0.15, -0.58), color = C.ink },
			{ shape = "block", size = V3(0.6, 0.12, 0.12), offset = V3(0, -0.28, -0.6), color = C.lips },
			{ shape = "block", size = V3(0.12, 0.2, 0.12), offset = V3(-0.32, -0.2, -0.6), rot = V3(0, 0, 0), color = C.lips },
			{ shape = "block", size = V3(0.12, 0.2, 0.12), offset = V3(0.32, -0.2, -0.6), color = C.lips },
			{ shape = "ball", size = V3(0.3, 0.3, 0.3), offset = V3(-0.55, -0.1, -0.5), shade = 1 },
			{ shape = "ball", size = V3(0.3, 0.3, 0.3), offset = V3(0.55, -0.1, -0.5), shade = 1 },
		},
	},
	faceWink = {
		category = "face",
		hidesFace = true,
		apply = { part = "Head", offset = CF(0, 0, 0) },
		parts = {
			{ shape = "ball", size = V3(0.3, 0.3, 0.3), offset = V3(-0.32, 0.15, -0.58), color = C.ink },
			{ shape = "block", size = V3(0.34, 0.09, 0.12), offset = V3(0.32, 0.15, -0.6), color = C.ink },
			{ shape = "block", size = V3(0.5, 0.12, 0.12), offset = V3(0.05, -0.28, -0.6), rot = V3(0, 0, 12), color = C.lips },
			{ shape = "ball", size = V3(0.3, 0.3, 0.3), offset = V3(-0.55, -0.1, -0.5), shade = 1 },
			{ shape = "ball", size = V3(0.3, 0.3, 0.3), offset = V3(0.55, -0.1, -0.5), shade = 1 },
		},
	},
	faceStar = {
		category = "face",
		hidesFace = true,
		apply = { part = "Head", offset = CF(0, 0, 0) },
		parts = {
			{ shape = "ball", size = V3(0.38, 0.38, 0.38), offset = V3(-0.32, 0.15, -0.58), color = C.sun, material = Enum.Material.Neon },
			{ shape = "ball", size = V3(0.38, 0.38, 0.38), offset = V3(0.32, 0.15, -0.58), color = C.sun, material = Enum.Material.Neon },
			{ shape = "ball", size = V3(0.28, 0.28, 0.28), offset = V3(0, -0.3, -0.58), color = C.lips },
			{ shape = "ball", size = V3(0.3, 0.3, 0.3), offset = V3(-0.55, -0.1, -0.5), shade = 1 },
			{ shape = "ball", size = V3(0.3, 0.3, 0.3), offset = V3(0.55, -0.1, -0.5), shade = 1 },
		},
	},
	faceHeart = {
		category = "face",
		hidesFace = true,
		apply = { part = "Head", offset = CF(0, 0, 0) },
		parts = {
			{ shape = "ball", size = V3(0.38, 0.38, 0.38), offset = V3(-0.32, 0.15, -0.58), color = C.rose, material = Enum.Material.Neon },
			{ shape = "ball", size = V3(0.38, 0.38, 0.38), offset = V3(0.32, 0.15, -0.58), color = C.rose, material = Enum.Material.Neon },
			{ shape = "block", size = V3(0.6, 0.12, 0.12), offset = V3(0, -0.28, -0.6), color = C.lips },
			{ shape = "block", size = V3(0.12, 0.2, 0.12), offset = V3(-0.32, -0.2, -0.6), color = C.lips },
			{ shape = "block", size = V3(0.12, 0.2, 0.12), offset = V3(0.32, -0.2, -0.6), color = C.lips },
			{ shape = "ball", size = V3(0.3, 0.3, 0.3), offset = V3(-0.55, -0.1, -0.5), shade = 1 },
			{ shape = "ball", size = V3(0.3, 0.3, 0.3), offset = V3(0.55, -0.1, -0.5), shade = 1 },
		},
	},
}

-- ---------------------------------------------------------------------------
--  מיקומי הפריטים בעולם (6 נקודות קבועות)
--  ארבע הראשונות על הקרקע (קלות), שתי האחרונות בגובה — דורשות טיפוס וקפיצה.
--  שימו לב: המדרגות בעולם נבנו בדיוק לשתי הנקודות הגבוהות האלה.
-- ---------------------------------------------------------------------------
Config.ITEM_SPOTS = {
	V3(-24, 4.5, 18),
	V3(24, 4.5, 18),
	V3(-30, 4.5, -18),
	V3(0, 4.5, -36),
	V3(28, 12.5, -10), -- מדרגות תכלת
	V3(-14, 16, 4), -- מדרגות זהב
}

-- ---------------------------------------------------------------------------
--  השלבים — כל שלב הוא תלבושת שלמה בצבעים אחרים
--  הפריטים ממופים לפי הסדר אל ITEM_SPOTS שלמעלה.
-- ---------------------------------------------------------------------------
Config.LEVELS = {
	{
		id = "glam", -- ✨ זוהר ורוד
		floorColor = Color3.fromRGB(236, 176, 208),
		items = {
			{ shape = "hat", color = C.lavender },
			{ shape = "dress", color = C.pink },
			{ shape = "shoes", color = C.red },
			{ shape = "makeup", color = C.magenta },
			{ shape = "necklace", color = C.cyan },
			{ shape = "bag", color = C.gold },
		},
	},
	{
		id = "princess", -- 👑 נסיכה
		floorColor = Color3.fromRGB(198, 192, 242),
		items = {
			{ shape = "crown", color = C.gold },
			{ shape = "dress", color = C.skyblue },
			{ shape = "boots", color = C.white },
			{ shape = "makeup", color = C.rose },
			{ shape = "necklace", color = C.violet },
			{ shape = "earrings", color = C.pinkLight },
		},
	},
	{
		id = "summer", -- 🌞 קיץ
		floorColor = Color3.fromRGB(246, 214, 152),
		items = {
			{ shape = "hat", color = C.sun },
			{ shape = "skirt", color = C.coral },
			{ shape = "shoes", color = C.turquoise },
			{ shape = "makeup", color = C.orange },
			{ shape = "earrings", color = C.mint },
			{ shape = "bag", color = C.magenta },
		},
	},
}

-- ---------------------------------------------------------------------------
--  החנות — פריטים מיוחדים שקונים במטבעות
--  המחירים מכוילים כך שבשלב הראשון אפשר כבר לקנות שניים מהם,
--  ובשלב השני להשלים את השלישי. (בעולם יש 12 מטבעות, והם חוזרים בכל שלב.)
-- ---------------------------------------------------------------------------
Config.SHOP = {
	{ shape = "glasses", color = C.violet, price = 3 },
	{ shape = "wings", color = C.cyan, price = 6 },
	{ shape = "halo", color = C.sun, price = 10 },
}

-- ---------------------------------------------------------------------------
--  חנות רובקס 💎 — פריטים שנקנים ב-Game Pass (כסף אמיתי, פעם אחת, לתמיד)
--  ⚠️ gamePassId = 0 אומר "עוד לא הוגדר": הכן מוצג, אבל הקנייה לא תיפתח.
--  איך יוצרים Game Pass ומדביקים כאן את המזהה? ראו README, פרק "אביזרי רובקס".
-- ---------------------------------------------------------------------------
Config.ROBUX_SHOP = {
	{ shape = "tiara", color = C.gold, gamePassId = 0 },
	{ shape = "cape", color = C.magenta, gamePassId = 0 },
	{ shape = "unicorn", color = C.lavender, gamePassId = 0 },
}

-- ---------------------------------------------------------------------------
--  סגנון אישי בחדר ההלבשה 💇😊👗
--  כל שורה היא שורת משטחים בחדר. דריכה על משטח מחליפה שיער / פרצוף / תלבושת.
--  שיער ופרצוף: אחד בכל פעם (מחליף את הקודם). תלבושת: סט שלם של פריטים.
-- ---------------------------------------------------------------------------
Config.STYLE = {
	hair = {
		{ shape = "hairLong", color = C.blonde },
		{ shape = "hairPonytail", color = C.brown },
		{ shape = "hairBuns", color = C.pink },
		{ shape = "hairBob", color = C.black },
	},
	face = {
		{ shape = "faceHappy", color = C.blush },
		{ shape = "faceWink", color = C.blush },
		{ shape = "faceStar", color = C.blush },
		{ shape = "faceHeart", color = C.blush },
	},
	outfits = {
		{ -- 💗 ורוד מנצנץ
			items = { { shape = "dress", color = C.pink }, { shape = "shoes", color = C.magenta }, { shape = "hat", color = C.pinkLight } },
		},
		{ -- 💙 נסיכת הקרח
			items = { { shape = "dress", color = C.skyblue }, { shape = "boots", color = C.white }, { shape = "crown", color = C.silver } },
		},
		{ -- 💜 מלכת הלילה
			items = { { shape = "dress", color = C.violet }, { shape = "boots", color = C.black }, { shape = "necklace", color = C.gold } },
		},
		{ -- 🌈 קיץ שמח
			items = { { shape = "skirt", color = C.coral }, { shape = "shoes", color = C.turquoise }, { shape = "bag", color = C.sun } },
		},
	},
}

-- ---------------------------------------------------------------------------
--  פארקור 🧗 — מגדל ספירלי של פלטפורמות שעולות למעלה
--  כל RewardEvery פלטפורמות יש משטח פרס גדול עם אביזר חדש (נשמר לתמיד).
--  נגיעה במשטח פרס גם שומרת נקודת ביניים: מי שנופלת דורכת על משטח ההתחלה
--  הזוהר וקופצת ישר חזרה לשם — לא צריך לטפס הכול מהתחלה.
-- ---------------------------------------------------------------------------
Config.PARKOUR = {
	Center = V3(-46, 0, -44), -- מרכז המגדל
	Radius = 11, -- רדיוס הספירלה
	Platforms = 24, -- כמה פלטפורמות
	StepHeight = 3.2, -- כמה כל פלטפורמה גבוהה מהקודמת
	AngleStep = 45, -- כמה מעלות בין פלטפורמה לפלטפורמה
	PlatformSize = V3(5.5, 1, 5.5),
	RewardEvery = 6,
	Rewards = { -- לפי הסדר: פרס 1 בפלטפורמה 6, פרס 2 ב-12, וכן הלאה
		{ shape = "bow", color = C.rose },
		{ shape = "wand", color = C.sun },
		{ shape = "balloon", color = C.coral },
		{ shape = "rainbow", color = C.white },
	},
	Colors = {
		Color3.fromRGB(240, 120, 170),
		Color3.fromRGB(150, 130, 240),
		Color3.fromRGB(110, 190, 245),
		Color3.fromRGB(100, 210, 160),
		Color3.fromRGB(250, 200, 90),
		Color3.fromRGB(255, 150, 100),
	},
}

-- ---------------------------------------------------------------------------
--  מטבעות — פזורים בעולם, נאספים כדי לקנות בחנות
-- ---------------------------------------------------------------------------
Config.COINS = {
	Color = C.gold,
	Spots = {
		V3(-8, 3.5, 30),
		V3(8, 3.5, 30),
		V3(-16, 3.5, 6),
		V3(16, 3.5, 6),
		V3(-4, 3.5, -14),
		V3(6, 3.5, -26),
		V3(28, 6.5, 2), -- על המדרגות התכלת
		V3(28, 11.5, -6),
		V3(-14, 9.5, 12), -- על מדרגות הזהב
		V3(-14, 15.5, 6),
		V3(-34, 3.5, -8),
		V3(34, 3.5, -20),
	},
}

-- ---------------------------------------------------------------------------
--  גווני חדר ההלבשה — לחיצה על משטח צובעת מחדש את כל התלבושת
-- ---------------------------------------------------------------------------
Config.SWATCHES = {
	C.pink,
	C.lavender,
	C.skyblue,
	C.mint,
	C.sun,
	C.coral,
	C.white,
}

-- ---------------------------------------------------------------------------
--  buildModel  —  בונה מודל תלת-מימדי של פריט מתוך שם צורה + צבע.
--  משמש את השרת (פריטים בעולם + הלבשה) ואת הלקוח (אייקונים ב-HUD).
--  מקור אמת אחד לצורת כל פריט.
-- ---------------------------------------------------------------------------
function Config.buildModel(shapeName, color)
	local shape = Config.SHAPES[shapeName]
	if not shape then
		error("Config.buildModel: אין צורה בשם " .. tostring(shapeName))
	end

	local model = Instance.new("Model")
	model.Name = shapeName

	-- חלק שורש בלתי-נראה במרכז, כדי ש-PivotTo יעבוד בצורה צפויה
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = V3(0.2, 0.2, 0.2)
	root.Transparency = 1
	root.CanCollide = false
	root.CanQuery = false
	root.Anchored = true
	root.CFrame = CF(0, 0, 0)
	root.Parent = model
	model.PrimaryPart = root

	for _, d in ipairs(shape.parts) do
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.Size = d.size
		if d.color then
			p.Color = d.color -- צבע קבוע (למשל עיניים) — לא מושפע מצביעה מחדש
		else
			p.Color = Config.tint(color, d.shade or 1)
		end
		p.Material = d.material or Enum.Material.SmoothPlastic
		p.Reflectance = d.reflectance or 0

		if d.shape == "ball" then
			p.Shape = Enum.PartType.Ball
		elseif d.shape == "cylinder" then
			p.Shape = Enum.PartType.Cylinder
		end

		local cf = CF(d.offset)
		if d.rot then
			cf = cf * CFrame.Angles(math.rad(d.rot.X), math.rad(d.rot.Y), math.rad(d.rot.Z))
		end
		p.CFrame = cf

		-- נשמר כדי שחדר ההלבשה יוכל לצבוע מחדש ולשמור על הגוונים
		-- (חלקים בצבע קבוע לא מקבלים Shade ולכן לא נצבעים מחדש)
		if not d.color then
			p:SetAttribute("Shade", d.shade or 1)
		end
		p.Parent = model
	end

	return model
end

return Config
