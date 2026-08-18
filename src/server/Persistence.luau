-- =============================================================================
--  Persistence.luau  —  שמירה וטעינה של ההתקדמות (DataStore)
--  נשמר: מטבעות, כל האביזרים הקבועים (חנות, פרסי פארקור, שיער, פרצוף, תלבושת).
--  אם ה-DataStore לא זמין (למשל בסטודיו בלי הרשאת API) — המשחק ממשיך בלי
--  שמירה, בלי שגיאות. איך מפעילים בסטודיו? ראו README.
-- =============================================================================

local DataStoreService = game:GetService("DataStoreService")

local Persistence = {}

local STORE_NAME = "RomiGame_v1"
local store = nil
pcall(function()
	store = DataStoreService:GetDataStore(STORE_NAME)
end)

local function key(player)
	return "player_" .. tostring(player.UserId)
end

-- Color3 → טבלה שאפשר לשמור, ובחזרה
local function packColor(c)
	return { math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) }
end
local function unpackColor(t)
	if type(t) == "table" and #t == 3 then
		return Color3.fromRGB(t[1], t[2], t[3])
	end
	return nil
end

-- data = { coins = number, wardrobe = { [shape] = Color3 }, outfitShapes = { shape, ... } }
function Persistence.pack(data)
	local wardrobe = {}
	for shape, color in pairs(data.wardrobe or {}) do
		wardrobe[shape] = packColor(color)
	end
	return {
		coins = data.coins or 0,
		wardrobe = wardrobe,
		outfitShapes = data.outfitShapes or {},
	}
end

function Persistence.unpack(raw)
	local data = { coins = 0, wardrobe = {}, outfitShapes = {} }
	if type(raw) ~= "table" then
		return data
	end
	data.coins = tonumber(raw.coins) or 0
	for shape, packed in pairs(raw.wardrobe or {}) do
		local color = unpackColor(packed)
		if color then
			data.wardrobe[shape] = color
		end
	end
	if type(raw.outfitShapes) == "table" then
		data.outfitShapes = raw.outfitShapes
	end
	return data
end

-- מחזיר את הנתונים השמורים (או ריקים), ודגל האם הטעינה הצליחה
function Persistence.load(player)
	if not store then
		return Persistence.unpack(nil), false
	end
	local ok, raw = pcall(function()
		return store:GetAsync(key(player))
	end)
	if not ok then
		warn("[Romi] טעינת נתונים נכשלה עבור", player.Name, raw)
		return Persistence.unpack(nil), false
	end
	return Persistence.unpack(raw), true
end

function Persistence.save(player, data)
	if not store then
		return false
	end
	local packed = Persistence.pack(data)
	local ok, err = pcall(function()
		store:SetAsync(key(player), packed)
	end)
	if not ok then
		warn("[Romi] שמירת נתונים נכשלה עבור", player.Name, err)
	end
	return ok
end

return Persistence
