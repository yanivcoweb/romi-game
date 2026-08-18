-- =============================================================================
--  Music.client.luau  —  שירים ברקע 🎵
--  מנגן את Config.SOUNDS.Playlist שיר אחרי שיר בלולאה, בעוצמה עדינה.
--  שיר שלא נטען (קורה עם מזהי קטלוג) מדולג בשקט. כפתור 🎵 בפינה מדלג לשיר הבא.
--  איך מוסיפים/מחליפים שירים? ראו README.
-- =============================================================================

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local playlist = Config.SOUNDS.Playlist or {}
if #playlist == 0 then
	return -- מוזיקה כבויה בכוונה
end

local targetVolume = Config.SOUNDS.MusicVolume or 0.18

local music = Instance.new("Sound")
music.Name = "BackgroundMusic"
music.Looped = false
music.Volume = 0
music.Parent = SoundService

local index = 0
local generation = 0 -- מזהה "ניסיון נגינה" — כדי שדילוג מהיר לא יבלבל את הלולאה

-- מנסה לטעון שיר; מחזיר true אם נטען תוך זמן סביר
local function tryLoad(id)
	music:Stop()
	music.SoundId = id
	if music.IsLoaded then
		return true
	end
	local ok = false
	local conn = music.Loaded:Connect(function()
		ok = true
	end)
	local t0 = os.clock()
	while not ok and not music.IsLoaded and os.clock() - t0 < 6 do
		task.wait(0.2)
	end
	conn:Disconnect()
	return ok or music.IsLoaded
end

local function fadeTo(volume, seconds)
	TweenService:Create(music, TweenInfo.new(seconds), { Volume = volume }):Play()
end

local playNext -- הצהרה מוקדמת

local loading = false

playNext = function()
	generation += 1
	local myGen = generation
	loading = true

	-- מנסים עד #playlist שירים ברצף; אם אף אחד לא נטען — מוותרים בשקט
	for _ = 1, #playlist do
		index = (index % #playlist) + 1
		local id = playlist[index]
		if tryLoad(id) then
			if myGen ~= generation then
				return -- בינתיים לחצו "הבא"
			end
			music.Volume = 0
			music:Play()
			fadeTo(targetVolume, 2)
			loading = false
			return
		end
		if myGen ~= generation then
			return
		end
	end
	loading = false
end

-- כשהשיר נגמר — לשיר הבא (מתעלמים מעצירות שאנחנו יזמנו בזמן טעינה/דילוג)
music.Ended:Connect(function()
	if loading then
		return
	end
	task.spawn(playNext)
end)

-- ---------------------------------------------------------------------------
--  כפתור 🎵 (פינה שמאלית עליונה) — דילוג לשיר הבא
-- ---------------------------------------------------------------------------
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "RomiMusic"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = playerGui

local button = Instance.new("TextButton")
button.Name = "NextSong"
button.AnchorPoint = Vector2.new(0, 0)
button.Position = UDim2.new(0, 18, 0, 18)
button.Size = UDim2.new(0, 56, 0, 56)
button.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
button.BackgroundTransparency = 0.25
button.Text = "🎵"
button.TextScaled = true
button.Font = Enum.Font.FredokaOne
button.TextColor3 = Color3.fromRGB(120, 80, 160)
button.AutoButtonColor = true
button.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(1, 0)
corner.Parent = button
local scale = Instance.new("UIScale")
scale.Parent = button

-- תו קטן שקופץ כשמדלגים
local skipping = false
button.Activated:Connect(function()
	if skipping then
		return
	end
	skipping = true
	local up = TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.25 })
	up:Play()
	up.Completed:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.12), { Scale = 1 }):Play()
	end)
	fadeTo(0, 0.4)
	task.delay(0.45, function()
		playNext()
		skipping = false
	end)
end)

-- התחלה
task.spawn(playNext)
