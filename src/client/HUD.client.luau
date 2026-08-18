-- =============================================================================
--  HUD.client.luau  —  הממשק שרומי רואה על המסך
--  • ארון בגדים: אייקוני הפריטים של השלב, שנדלקים ככל שאוספים
--  • מונה מטבעות (אייקון + מספר)
--  • נקודות שלב למעלה
--  • חגיגת סיום: קונפטי והבזקי מצלמה
--  אין אף מילה על המסך — רק אייקונים, מספרים, צבעים וצליל.
-- =============================================================================

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local remote = ReplicatedStorage:WaitForChild("WardrobeUpdate")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ---------------------------------------------------------------------------
--  צלילים
--  כולם נגזרים מצליל מובנה של רובלוקס ע"י שינוי גובה — תמיד עובד.
-- ---------------------------------------------------------------------------
local function ping(speed, volume)
	local s = Instance.new("Sound")
	s.SoundId = Config.SOUNDS.Ping
	s.PlaybackSpeed = speed
	s.Volume = volume or 0.6
	s.Parent = playerGui
	s:Play()
	task.delay(3, function()
		s:Destroy()
	end)
end

local sndApplause = Instance.new("Sound")
sndApplause.SoundId = Config.SOUNDS.Applause
sndApplause.Volume = 0.7
sndApplause.Parent = playerGui

-- פנפרה: סולם עולה מתוך אותו צליל מובנה
local function fanfare()
	task.spawn(function()
		for _, speed in ipairs({ 1, 1.25, 1.5, 2 }) do
			ping(speed, 0.75)
			task.wait(0.13)
		end
	end)
	pcall(function()
		sndApplause:Play()
	end)
end

-- ---------------------------------------------------------------------------
--  שכבת ה-HUD
-- ---------------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "RomiHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

-- --- מונה מטבעות (פינה ימנית עליונה) ---
local coinBox = Instance.new("Frame")
coinBox.AnchorPoint = Vector2.new(1, 0)
coinBox.Position = UDim2.new(1, -18, 0, 18)
coinBox.Size = UDim2.new(0, 130, 0, 56)
coinBox.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
coinBox.BackgroundTransparency = 0.25
coinBox.Parent = gui
local coinBoxCorner = Instance.new("UICorner")
coinBoxCorner.CornerRadius = UDim.new(0, 18)
coinBoxCorner.Parent = coinBox

local coinIcon = Instance.new("Frame")
coinIcon.Size = UDim2.new(0, 38, 0, 38)
coinIcon.Position = UDim2.new(0, 10, 0.5, -19)
coinIcon.BackgroundColor3 = Config.COINS.Color
coinIcon.BorderSizePixel = 0
coinIcon.Parent = coinBox
local coinIconCorner = Instance.new("UICorner")
coinIconCorner.CornerRadius = UDim.new(1, 0)
coinIconCorner.Parent = coinIcon

local coinLabel = Instance.new("TextLabel")
coinLabel.Size = UDim2.new(0, 70, 0, 44)
coinLabel.Position = UDim2.new(0, 54, 0.5, -22)
coinLabel.BackgroundTransparency = 1
coinLabel.Text = "0"
coinLabel.TextColor3 = Color3.fromRGB(90, 60, 30)
coinLabel.TextScaled = true
coinLabel.Font = Enum.Font.FredokaOne
coinLabel.TextXAlignment = Enum.TextXAlignment.Left
coinLabel.Parent = coinBox

local coinScale = Instance.new("UIScale")
coinScale.Parent = coinBox

-- --- נקודות שלב (מרכז עליון) ---
local pipRow = Instance.new("Frame")
pipRow.AnchorPoint = Vector2.new(0.5, 0)
pipRow.Position = UDim2.new(0.5, 0, 0, 22)
pipRow.Size = UDim2.new(0, 30 * #Config.LEVELS, 0, 22)
pipRow.BackgroundTransparency = 1
pipRow.Parent = gui

local pipLayout = Instance.new("UIListLayout")
pipLayout.FillDirection = Enum.FillDirection.Horizontal
pipLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
pipLayout.VerticalAlignment = Enum.VerticalAlignment.Center
pipLayout.Padding = UDim.new(0, 8)
pipLayout.Parent = pipRow

local pips = {}
for i = 1, #Config.LEVELS do
	local pip = Instance.new("Frame")
	pip.Size = UDim2.new(0, 18, 0, 18)
	pip.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	pip.BackgroundTransparency = 0.6
	pip.LayoutOrder = i
	pip.Parent = pipRow
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = pip
	pips[i] = pip
end

local function setLevelPips(index)
	for i, pip in ipairs(pips) do
		if i == index then
			pip.BackgroundColor3 = Color3.fromRGB(255, 205, 90)
			pip.BackgroundTransparency = 0
			pip.Size = UDim2.new(0, 22, 0, 22)
		else
			pip.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			pip.BackgroundTransparency = 0.6
			pip.Size = UDim2.new(0, 18, 0, 18)
		end
	end
end

-- --- ארון הבגדים (תחתית המסך) ---
local row = Instance.new("Frame")
row.AnchorPoint = Vector2.new(0.5, 1)
row.Position = UDim2.new(0.5, 0, 1, -18)
row.Size = UDim2.new(0, 100 * 6, 0, 100)
row.BackgroundTransparency = 1
row.Parent = gui

local layout = Instance.new("UIListLayout")
layout.FillDirection = Enum.FillDirection.Horizontal
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.VerticalAlignment = Enum.VerticalAlignment.Center
layout.Padding = UDim.new(0, 10)
layout.Parent = row

local slots = {} -- [shapeName] = { overlay, stroke, scale, collected }

local function buildSlot(def, order)
	local slot = Instance.new("Frame")
	slot.Name = def.shape
	slot.Size = UDim2.new(0, 88, 0, 88)
	slot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	slot.BackgroundTransparency = 0.15
	slot.LayoutOrder = order
	slot.Parent = row

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 16)
	corner.Parent = slot

	local scale = Instance.new("UIScale")
	scale.Parent = slot

	local stroke = Instance.new("UIStroke")
	stroke.Color = def.color
	stroke.Thickness = 4
	stroke.Transparency = 1
	stroke.Parent = slot

	-- אייקון תלת-מימדי — אותו מודל בדיוק כמו בעולם
	local vf = Instance.new("ViewportFrame")
	vf.Size = UDim2.new(1, -10, 1, -10)
	vf.Position = UDim2.new(0, 5, 0, 5)
	vf.BackgroundTransparency = 1
	vf.Ambient = Color3.fromRGB(220, 220, 220)
	vf.LightColor = Color3.fromRGB(255, 255, 255)
	vf.LightDirection = Vector3.new(-0.4, -1, -0.6)
	vf.Parent = slot

	local cam = Instance.new("Camera")
	cam.Parent = vf
	vf.CurrentCamera = cam

	local model = Config.buildModel(def.shape, def.color)
	model.Parent = vf
	local center, size = model:GetBoundingBox()
	local dist = math.max(size.Magnitude, 3) * 0.95
	cam.CFrame = CFrame.lookAt(center.Position + Vector3.new(dist * 0.5, dist * 0.45, dist), center.Position)

	-- שכבת עמעום: הפריט "כבוי" עד שאוספים אותו
	local overlay = Instance.new("Frame")
	overlay.Size = UDim2.new(1, 0, 1, 0)
	overlay.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
	overlay.BackgroundTransparency = 0.5
	overlay.BorderSizePixel = 0
	overlay.Parent = slot
	local oCorner = Instance.new("UICorner")
	oCorner.CornerRadius = UDim.new(0, 16)
	oCorner.Parent = overlay

	slots[def.shape] = { overlay = overlay, stroke = stroke, scale = scale, collected = false }
end

-- בונה מחדש את שורת הארון לפי השלב הנוכחי
local function buildWardrobe(levelIndex)
	for _, child in ipairs(row:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	slots = {}

	local level = Config.LEVELS[levelIndex] or Config.LEVELS[1]
	row.Size = UDim2.new(0, 100 * #level.items, 0, 100)
	for i, def in ipairs(level.items) do
		buildSlot(def, i)
	end
end

-- ---------------------------------------------------------------------------
--  משוב על אירועים
-- ---------------------------------------------------------------------------
local function popScale(uiScale, peak)
	local up = TweenService:Create(
		uiScale,
		TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Scale = peak }
	)
	up:Play()
	up.Completed:Connect(function()
		TweenService:Create(uiScale, TweenInfo.new(0.14), { Scale = 1 }):Play()
	end)
end

local function lightSlot(shapeName)
	local s = slots[shapeName]
	if not s or s.collected then
		return
	end
	s.collected = true
	TweenService:Create(s.overlay, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
	TweenService:Create(s.stroke, TweenInfo.new(0.35), { Transparency = 0 }):Play()
	popScale(s.scale, 1.28)
	ping(1, 0.7)
end

local function setCoins(amount)
	coinLabel.Text = tostring(amount)
	popScale(coinScale, 1.2)
end

-- ---------------------------------------------------------------------------
--  חגיגת הסיום
-- ---------------------------------------------------------------------------
local CONFETTI_COLORS = {
	Color3.fromRGB(255, 120, 170),
	Color3.fromRGB(255, 214, 90),
	Color3.fromRGB(130, 220, 235),
	Color3.fromRGB(190, 150, 240),
	Color3.fromRGB(150, 240, 170),
	Color3.fromRGB(255, 160, 100),
}

local function dropConfetti(count)
	for _ = 1, count do
		local piece = Instance.new("Frame")
		piece.Size = UDim2.new(0, math.random(8, 16), 0, math.random(10, 20))
		local startX = math.random(0, 100) / 100
		piece.Position = UDim2.new(startX, 0, 0, -30)
		piece.BackgroundColor3 = CONFETTI_COLORS[math.random(1, #CONFETTI_COLORS)]
		piece.BorderSizePixel = 0
		piece.Rotation = math.random(0, 360)
		piece.ZIndex = 50
		piece.Parent = gui

		local fallTime = 2 + math.random() * 2
		local sway = (math.random() - 0.5) * 0.25
		local tween = TweenService:Create(
			piece,
			TweenInfo.new(fallTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = UDim2.new(startX + sway, 0, 1, 60), Rotation = piece.Rotation + math.random(-360, 360) }
		)
		tween:Play()
		tween.Completed:Connect(function()
			piece:Destroy()
		end)
	end
end

local function flashScreen(color, transparency, duration)
	local flash = Instance.new("Frame")
	flash.Size = UDim2.new(1, 0, 1, 0)
	flash.BackgroundColor3 = color
	flash.BackgroundTransparency = transparency
	flash.BorderSizePixel = 0
	flash.ZIndex = 40
	flash.Parent = gui
	local t = TweenService:Create(flash, TweenInfo.new(duration), { BackgroundTransparency = 1 })
	t:Play()
	t.Completed:Connect(function()
		flash:Destroy()
	end)
end

local function celebrate()
	dropConfetti(90)
	fanfare()
	task.spawn(function()
		for _ = 1, 8 do -- הבזקי מצלמות (פפרצי)
			flashScreen(Color3.fromRGB(255, 255, 255), 0.35, 0.35)
			task.wait(math.random(15, 40) / 100)
		end
	end)
	task.delay(2, function()
		dropConfetti(50)
	end)
end

-- ---------------------------------------------------------------------------
--  האזנה לשרת
-- ---------------------------------------------------------------------------
remote.OnClientEvent:Connect(function(action, a)
	if action == "collect" then
		lightSlot(a)
	elseif action == "coins" then
		setCoins(a)
	elseif action == "buy" then
		ping(0.8, 0.8)
		flashScreen(Color3.fromRGB(255, 240, 170), 0.6, 0.4)
		dropConfetti(25)
	elseif action == "deny" then
		ping(0.45, 0.5) -- צליל נמוך = אין מספיק מטבעות
		flashScreen(Color3.fromRGB(255, 120, 120), 0.75, 0.35)
	elseif action == "recolor" then
		ping(1.4, 0.5)
	elseif action == "style" then
		-- שיער / פרצוף / תלבושת הוחלפו: שני צלילים קצרים + הבזק רך
		ping(1.2, 0.5)
		task.delay(0.1, function()
			ping(1.6, 0.5)
		end)
		flashScreen(Color3.fromRGB(255, 240, 220), 0.7, 0.3)
	elseif action == "reward" then
		-- פרס מהפארקור: חגיגה גדולה
		fanfare()
		flashScreen(Color3.fromRGB(255, 240, 170), 0.5, 0.5)
		dropConfetti(70)
	elseif action == "checkpoint" then
		ping(1.8, 0.45)
		flashScreen(Color3.fromRGB(150, 230, 255), 0.75, 0.3)
	elseif action == "teleport" then
		ping(2.2, 0.5)
		flashScreen(Color3.fromRGB(150, 230, 255), 0.5, 0.45)
	elseif action == "win" then
		celebrate()
	elseif action == "level" then
		buildWardrobe(a)
		setLevelPips(a)
	end
end)

-- מצב התחלתי
buildWardrobe(1)
setLevelPips(1)
