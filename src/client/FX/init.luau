--!nonstrict
-- Effects, by name. Owner: look. Names are fixed in docs/MODULES.md; what they look like is in Recipes.luau; the machinery is Engine.luau.
--   FX.play(name, where, params?) → handle   where = CFrame | Vector3 | BasePart | Attachment. An Instance is followed by the effects that last.
--        params: color ("#hex" or Color3), size, small, amount, power, time (seconds, for the ones that can last), dir, n, to, from. All optional
--        handle.stop() ends a lasting effect early; it is always there and always safe to call
--   FX.has(name) → bool
-- The server plays one for everybody with Net.all("FX", name, cframe, params). A name nobody drew warns once and does nothing.
local Engine = require("@self/Engine")
local Recipes = require("@self/Recipes")
local FX = {}
local FAR, FAR_BIG = 170, 420 -- studs past which nobody would see it
local BIG = { lightning = true, breathFire = true, breathStorm = true, explodeWand = true }
local told, ready = {}, false

function FX.has(name) return Recipes.list[name] ~= nil end
function FX.play(name, where, params)
	local handles, over = {}, false
	local handle = { stop = function()
		over = true
		for _, h in handles do pcall(h.stop) end
		table.clear(handles)
	end }
	local draw = Recipes.list[name]
	if not draw then
		if not told[name] then
			told[name] = true
			warn("[FX] no effect called " .. tostring(name))
		end
		return handle
	end
	if not ready then return handle end
	local cf = Engine.where(where)
	if not cf then return handle end
	local p = if type(params) == "table" then table.clone(params) else {}
	if typeof(where) == "Instance" and p.follow == nil then p.follow = where end
	local size = if type(p.size) == "number" then p.size else 1
	p.size = size
	if Engine.distance(cf.Position) > (if BIG[name] or size >= 2 then FAR_BIG else FAR) then return handle end
	local ok, err = pcall(draw, Engine, cf, p, function(h)
		if not h then return end
		if over then h.stop() else table.insert(handles, h) end
	end)
	if not ok then warn(`[FX] {name}: {err}`) end
	return handle
end
function FX.init()
	local touch = game:GetService("UserInputService").TouchEnabled
	local sofa = game:GetService("GuiService"):IsTenFootInterface()
	Engine.quality = if sofa then 2 elseif touch then 1 else 3 -- a Series S sits in the middle until somebody has measured one
	Engine.init()
	ready = true
	local specs = {}
	for _, s in Recipes.layers do table.insert(specs, s) end
	Engine.warm(specs)
	require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Net).on("FX", FX.play)
end
return FX
