--!strict
-- =============================================================================
--  HUD.client.luau  —  הממשק שרומי רואה על המסך (רץ אצל כל שחקן)
--  • "ארון בגדים": שורת אייקונים תלת-מימדיים של הפריטים, שנדלקים ככל שאוספים
--  • בסיום התלבושת: קונפטי, הבזקי מצלמה (פפרצי) וצלילי חגיגה
--  אין אף מילה על המסך — הכול אייקונים, צבעים, אור וצליל.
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
-- ---------------------------------------------------------------------------
local function makeSound(id, volume)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume or 1
	s.Parent = playerGui
	return s
end
local sndCollect = makeSound(Config.SOUNDS.Collect, 0.7)
local sndWin = makeSound(Config.SOUNDS.Win, 0.9)
local sndApplause = makeSound(Config.SOUNDS.Applause, 0.8)

-- ---------------------------------------------------------------------------
--  שכבת ה-HUD
-- ---------------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "RomiHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

-- שורת ארון הבגדים בתחתית המסך
local row = Instance.new("Frame")
row.AnchorPoint = Vector2.new(0.5, 1)
row.Position = UDim2.new(0.5, 0, 1, -18)
row.Size = UDim2.new(0, 100 * #Config.ITEMS, 0, 100)
row.BackgroundTransparency = 1
row.Parent = gui

local layout = Instance.new("UIListLayout")
layout.FillDirection = Enum.FillDirection.Horizontal
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.VerticalAlignment = Enum.VerticalAlignment.Center
layout.Padding = UDim.new(0, 10)
layout.Parent = row

-- מיפוי: מזהה פריט -> רכיבי הסלוט שלו
local slots = {} -- [id] = { overlay, stroke, scale, collected }

local function buildSlot(item)
	local slot = Instance.new("Frame")
	slot.Name = item.id
	slot.Size = UDim2.new(0, 88, 0, 88)
	slot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	slot.BackgroundTransparency = 0.15
	slot.Parent = row

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 16)
	corner.Parent = slot

	local scale = Instance.new("UIScale")
	scale.Scale = 1
	scale.Parent = slot

	-- זוהר בצבע הפריט (מופיע כשאוספים)
	local stroke = Instance.new("UIStroke")
	stroke.Color = item.color
	stroke.Thickness = 4
	stroke.Transparency = 1
	stroke.Parent = slot

	-- אייקון תלת-מימדי של הפריט (אותו מודל כמו בעולם)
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

	local model = Config.buildModel(item)
	model.Parent = vf
	local center, size = model:GetBoundingBox()
	local dist = math.max(size.Magnitude, 3) * 0.95
	cam.CFrame = CFrame.lookAt(
		center.Position + Vector3.new(dist * 0.5, dist * 0.45, dist),
		center.Position
	)

	-- שכבת עמעום (הפריט נראה "כבוי" עד שאוספים אותו)
	local overlay = Instance.new("Frame")
	overlay.Size = UDim2.new(1, 0, 1, 0)
	overlay.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
	overlay.BackgroundTransparency = 0.5
	overlay.BorderSizePixel = 0
	overlay.Parent = slot
	local oCorner = Instance.new("UICorner")
	oCorner.CornerRadius = UDim.new(0, 16)
	oCorner.Parent = overlay

	slots[item.id] = { overlay = overlay, stroke = stroke, scale = scale, collected = false }
end

for _, item in ipairs(Config.ITEMS) do
	buildSlot(item)
end

-- ---------------------------------------------------------------------------
--  הדלקת סלוט כשאוספים פריט
-- ---------------------------------------------------------------------------
local function lightSlot(id)
	local s = slots[id]
	if not s or s.collected then
		return
	end
	s.collected = true

	TweenService:Create(s.overlay, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
	TweenService:Create(s.stroke, TweenInfo.new(0.35), { Transparency = 0 }):Play()

	-- "פופ" קטן ומשמח
	local up = TweenService:Create(s.scale, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.28 })
	up:Play()
	up.Completed:Connect(function()
		TweenService:Create(s.scale, TweenInfo.new(0.14), { Scale = 1 }):Play()
	end)

	sndCollect:Play()
end

local function resetSlots()
	for _, s in pairs(slots) do
		s.collected = false
		TweenService:Create(s.overlay, TweenInfo.new(0.3), { BackgroundTransparency = 0.5 }):Play()
		TweenService:Create(s.stroke, TweenInfo.new(0.3), { Transparency = 1 }):Play()
	end
end

-- ---------------------------------------------------------------------------
--  חגיגת הסיום: קונפטי + הבזקי מצלמה
-- ---------------------------------------------------------------------------
local CONFETTI_COLORS = {
	Color3.fromRGB(255, 120, 170),
	Color3.fromRGB(255, 214, 90),
	Color3.fromRGB(130, 220, 235),
	Color3.fromRGB(190, 150, 240),
	Color3.fromRGB(150, 240, 170),
	Color3.fromRGB(255, 160, 100),
}

local function dropConfetti()
	for i = 1, 70 do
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

local function cameraFlashes()
	task.spawn(function()
		for _ = 1, 6 do
			local flash = Instance.new("Frame")
			flash.Size = UDim2.new(1, 0, 1, 0)
			flash.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			flash.BackgroundTransparency = 0.35
			flash.BorderSizePixel = 0
			flash.ZIndex = 40
			flash.Parent = gui
			local t = TweenService:Create(flash, TweenInfo.new(0.35), { BackgroundTransparency = 1 })
			t:Play()
			t.Completed:Connect(function()
				flash:Destroy()
			end)
			task.wait(math.random(15, 40) / 100)
		end
	end)
end

local function celebrate()
	dropConfetti()
	cameraFlashes()
	sndWin:Play()
	sndApplause:Play()
end

-- ---------------------------------------------------------------------------
--  האזנה לשרת
-- ---------------------------------------------------------------------------
remote.OnClientEvent:Connect(function(action, id)
	if action == "collect" then
		lightSlot(id)
	elseif action == "win" then
		celebrate()
	elseif action == "reset" then
		resetSlots()
	end
end)
