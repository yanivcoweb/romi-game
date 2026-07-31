-- =============================================================================
--  Music.client.luau  —  מוזיקת רקע 🎵
--  מנגן בלולאה בעוצמה עדינה. אם מזהה הצליל לא נטען (קורה לפעמים עם
--  מזהי קטלוג), המשחק פשוט ממשיך בשקט — בלי שגיאה. איך להחליף? ראו README.
-- =============================================================================

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local id = Config.SOUNDS.Music
if not id or id == "" then
	return -- מוזיקה כבויה בכוונה
end

local music = Instance.new("Sound")
music.Name = "BackgroundMusic"
music.SoundId = id
music.Looped = true
music.Volume = 0 -- מתחילים בשקט ועולים בהדרגה
music.Parent = SoundService

-- מנגנים רק אם הצליל באמת נטען, כדי שלא תופיע שגיאה אם המזהה לא זמין
task.spawn(function()
	local loaded = music.IsLoaded
	if not loaded then
		local ok = false
		local conn
		conn = music.Loaded:Connect(function()
			ok = true
		end)
		local t0 = os.clock()
		while not ok and os.clock() - t0 < 8 do
			task.wait(0.25)
		end
		conn:Disconnect()
		loaded = ok or music.IsLoaded
	end

	if not loaded then
		music:Destroy()
		return
	end

	music:Play()
	-- העלאת עוצמה הדרגתית ונעימה
	for i = 1, 20 do
		music.Volume = 0.18 * (i / 20)
		task.wait(0.1)
	end
end)
