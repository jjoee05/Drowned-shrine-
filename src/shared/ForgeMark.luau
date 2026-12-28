--!nocheck
-- The rune that was burnt at the furnace, on any wand anywhere: in the hand, on the maker's board, on the counter, in a customer's fist. Owner: forge.
--   local look = ForgeMark.look(wand)         -> { rune, metal, neat } to put into a Look table, or nil for a plain stick
--   ForgeMark.dress(rig, look)                call once after Rig.new. The mark then follows rig:apply and goes with rig:destroy. Returns how many parts it added
--   look.near = true                          adds the browned wood round the burn (close-ups only; one more part per stroke)
-- The strokes sit on the real wood (ForgeGrip) with the same maths as the furnace, so it is the same mark in the same place.
local Show, Grip, Heat = require("./ForgeShow"), require("./ForgeGrip"), require("./ForgeHeat")
local Items = require("./Items")
local CF, V3 = CFrame.new, Vector3.new
local Mark = {}

function Mark.look(wand)
	if type(wand) ~= "table" or not wand.rune or wand.rune == "none" then return nil end
	local pat = wand.pattern and Items.pattern and Items.pattern[wand.pattern]
	local grip = wand.handle or (pat and pat.grip)
	return { rune = wand.rune, metal = grip == "brass" or grip == "carved", neat = wand.scores and wand.scores.bind or 1 }
end

-- the strokes as frames relative to the wand's own root: pure, so it can be tested. { cf, len, u }
function Mark.strokes(model, runeId, scale, neat)
	local grip, glyph = Grip[model] or Grip[(string.gsub(model, "_fine$", ""))], nil
	for _, r in Items.runes do if r.id == runeId then glyph = r.glyph end end
	if not grip or not glyph or runeId == "none" then return {} end
	local on = setmetatable({ S = scale, o = { grip = grip } }, Show)
	local shake = math.clamp(1 - (neat or 1), 0, 1) * 0.055 -- a hurried hand shows
	local function at(p, i) return on:onGrip(p[1] + math.sin(i * 5.1 + 1) * shake, p[2] + math.sin(i * 7.7) * shake, 0.006) end
	local out, i = {}, 0
	local path = Show.pathOf(glyph)
	for k, s in path do
		local a, b = at(s.a, i), at(s.b, if k == #path then 0 else i + 1)
		i += 1
		local mid, d = a:Lerp(b, 0.5), b.Position - a.Position
		table.insert(out, { cf = CFrame.lookAt(mid.Position, mid.Position + d, mid.UpVector), len = d.Magnitude, u = s.u })
	end
	return out
end

local function part(parent, name, color, mat, size, trans)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Name, p.Color, p.Material, p.Size, p.Transparency = name, color, Enum.Material[mat], size, trans or 0
	p.Parent = parent
	return p
end

function Mark.dress(rig, look)
	if not rig or not look or not look.rune then return 0 end
	local S = rig.scale or 1
	local strokes = Mark.strokes(rig.name, look.rune, S, look.neat)
	if #strokes == 0 then return 0 end
	local r, g, b = Heat.brass(0)
	local gold = Color3.new(r, g, b):Lerp(Color3.new(1, 0.77, 0.34), 0.7)
	local parts, offs, w = {}, {}, 0.026 * S
	local function add(p, cf) table.insert(parts, p) table.insert(offs, cf) end
	for i, s in strokes do
		if look.near then
			add(part(rig.model, "Scorch", Color3.new(0.07, 0.035, 0.02), "SmoothPlastic", V3(w * (2.3 + 0.7 * math.sin(i * 2.4)), 0.003 * S, s.len + w * 1.9), 0.62), s.cf * CF(0, -0.0012 * S, 0))
		end
		add(part(rig.model, "Burn", Color3.new(0.085, 0.045, 0.028), "SmoothPlastic", V3(w, 0.006 * S, s.len + w * 0.75)), s.cf)
		if look.metal then
			add(part(rig.model, "Inlay", gold, "Foil", V3(0.0185 * S, 0.011 * S, s.len + w * 0.75 - 0.008 * S)), s.cf * CF(0, 0.0012 * S, 0))
		end
	end
	local apply, cfs = rig.apply, table.create(#parts)
	function rig.apply(self, root)
		apply(self, root)
		for i, o in offs do cfs[i] = root * o end
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	return #parts
end
return Mark
