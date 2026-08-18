-- =============================================================================
--  Cosmetics.luau  —  הלבשה, הפשטה וצביעה מחדש של פריטי אופנה על הדמות
-- =============================================================================

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local Cosmetics = {}

local function weld(a, b)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = a
end

local function sparkleEmitter(color, rate)
	local em = Instance.new("ParticleEmitter")
	em.Texture = "rbxasset://textures/particles/sparkles_main.dds" -- מובנה ברובלוקס
	em.Rate = rate
	em.Lifetime = NumberRange.new(0.6, 1.2)
	em.Speed = NumberRange.new(1, 2.5)
	em.SpreadAngle = Vector2.new(180, 180)
	em.Size = NumberSequence.new(0.5)
	em.Color = ColorSequence.new(color)
	em.LightEmission = 0.7
	em.Rotation = NumberRange.new(0, 360)
	return em
end
Cosmetics.sparkleEmitter = sparkleEmitter

-- הפרצוף המקורי של הדמות (Decal בשם "face" על הראש) — מוסתר כשלובשים פרצוף חדש
local function setFaceHidden(character, hidden)
	local head = character:FindFirstChild("Head")
	if not head then
		return
	end
	for _, d in ipairs(head:GetChildren()) do
		if d:IsA("Decal") then
			d.Transparency = hidden and 1 or 0
		end
	end
end

-- האם עדיין לבוש על הדמות פריט שמסתיר את הפרצוף?
local function wearsFaceHider(character)
	for _, child in ipairs(character:GetChildren()) do
		local name = child:GetAttribute("RomiCosmetic")
		local shape = name and Config.SHAPES[name]
		if shape and shape.hidesFace then
			return true
		end
	end
	return false
end

-- מסיר פריט לבוש לפי שם הצורה (כדי שלא יהיו שני כובעים במקביל)
function Cosmetics.remove(character, shapeName)
	for _, child in ipairs(character:GetChildren()) do
		if child:GetAttribute("RomiCosmetic") == shapeName then
			child:Destroy()
		end
	end
	if not wearsFaceHider(character) then
		setFaceHidden(character, false)
	end
end

-- מסיר את כל הפריטים מקטגוריה מסוימת (למשל: כל השיער) — כדי שיהיה רק אחד
function Cosmetics.removeCategory(character, category)
	for _, child in ipairs(character:GetChildren()) do
		local name = child:GetAttribute("RomiCosmetic")
		local shape = name and Config.SHAPES[name]
		if shape and shape.category == category then
			child:Destroy()
		end
	end
	if not wearsFaceHider(character) then
		setFaceHidden(character, false)
	end
end

-- מלביש פריט על הדמות. עובד גם ב-R6 וגם ב-R15.
function Cosmetics.apply(character, shapeName, color)
	local shape = Config.SHAPES[shapeName]
	if not shape then
		return
	end

	local target = character:FindFirstChild(shape.apply.part)
		or character:FindFirstChild("HumanoidRootPart")
		or character:FindFirstChild("Head")
	if not target then
		return
	end

	Cosmetics.remove(character, shapeName)
	if shape.category then
		Cosmetics.removeCategory(character, shape.category)
	end

	local model = Config.buildModel(shapeName, color)
	model:SetAttribute("RomiCosmetic", shapeName)
	model:SetAttribute("RomiColor", color)
	model:PivotTo(target.CFrame * shape.apply.offset)

	local primary = model.PrimaryPart
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = false
			p.CanCollide = false
			p.CanQuery = false
			p.Massless = true
			if p ~= primary then
				weld(p, primary)
			end
		end
	end
	weld(primary, target)

	sparkleEmitter(color, 5).Parent = primary
	model.Parent = character

	if shape.hidesFace then
		setFaceHidden(character, true)
	end
end

-- מוריד את כל התלבושת
function Cosmetics.stripAll(character)
	for _, child in ipairs(character:GetChildren()) do
		if child:GetAttribute("RomiCosmetic") then
			child:Destroy()
		end
	end
	setFaceHidden(character, false)
end

-- צובע מחדש את כל התלבושת בצבע אחד, תוך שמירה על הגוונים של כל חלק
function Cosmetics.recolorAll(character, color)
	local changed = false
	for _, child in ipairs(character:GetChildren()) do
		if child:GetAttribute("RomiCosmetic") then
			child:SetAttribute("RomiColor", color)
			for _, p in ipairs(child:GetDescendants()) do
				if p:IsA("BasePart") then
					local shade = p:GetAttribute("Shade")
					if shade then
						p.Color = Config.tint(color, shade)
						changed = true
					end
				elseif p:IsA("ParticleEmitter") then
					p.Color = ColorSequence.new(color)
				end
			end
		end
	end
	return changed
end

-- מחזיר רשימה של מה שלבוש כרגע: { [shapeName] = color }
function Cosmetics.getWorn(character)
	local worn = {}
	for _, child in ipairs(character:GetChildren()) do
		local shapeName = child:GetAttribute("RomiCosmetic")
		if shapeName then
			worn[shapeName] = child:GetAttribute("RomiColor")
		end
	end
	return worn
end

return Cosmetics
