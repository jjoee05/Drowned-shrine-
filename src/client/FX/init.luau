--!nonstrict
-- Every spark, puff, chip and flash in the game, by name. Owner: core fixes (props).
--   FX.play(name, where, params?) → handle?   where = CFrame (looking the way the thing flies) | Vector3 | BasePart | Attachment. Lasting effects return { stop() }.
--   The server says the same with Net.all("FX", name, where, params). Names and what they are made of: Recipes.luau. Machinery: Engine.luau. An unknown name warns once and does nothing.
--   Common params: color "#hex"|Color3 · size (1 = as designed) · time (seconds; false = until handle.stop()) · power 0..1 · amount · n · dir Vector3
--   FX.quality 1 phone · 2 television console and tablets · 3 everything else. FX.names() → list
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared.Net)
local Engine = require("@self/Engine")
local Recipes = require("@self/Recipes")
local FX = { quality = 3 }
local FAR = 230 -- beyond this nobody can see a spark
local EVERYWHERE = { lightning = true, breathFire = true, breathStorm = true }
-- one name asked for many times in one breath (four players step in the same puddle) is thinned out: name → {times}
local recent = {}
local unknown = {}
local function crowded(name)
	local now, l = os.clock(), recent[name]
	if not l then
		l = {}
		recent[name] = l
	end
	for i = #l, 1, -1 do if now - l[i] > 0.25 then table.remove(l, i) end end
	if #l >= 6 + FX.quality * 3 then return true end
	table.insert(l, now)
	return false
end
-- big blows are felt through the camera, less the further away
function Engine.stir(pos, k)
	local cam = script.Parent:FindFirstChild("Camera")
	local ok, Camera = pcall(function() return cam and require(cam) end)
	local d = Engine.distance(pos)
	if ok and Camera and d < 70 * k then Camera.shake(math.min(0.6, 0.3 * k) * (1 - d / (70 * k)) ^ 1.4, 0.35 + 0.15 * k) end
end
function Engine.sky(color, pos) -- lightning lights the clouds as well: Atmosphere does that, if it is there
	local m = script.Parent:FindFirstChild("Atmosphere")
	local ok, A = pcall(function() return m and require(m) end)
	if ok and A and A.flash then A.flash(color, math.clamp(1.2 - Engine.distance(pos) / 260, 0.25, 1)) end
end
function FX.play(name, where, params)
	local fn = Recipes.list[name]
	if not fn or name == "lasting" then
		if not unknown[tostring(name)] then
			unknown[tostring(name)] = true
			warn("[FX] no effect called " .. tostring(name))
		end
		return nil
	end
	local cf = Engine.where(where)
	if not cf then return nil end
	if not EVERYWHERE[name] and Engine.distance(cf.Position) > FAR then return nil end
	if crowded(name) then return nil end
	local ok, r = pcall(fn, cf, if type(params) == "table" then params else {}, Engine, where)
	if not ok then
		if not unknown[name] then
			unknown[name] = true
			warn(`[FX] {name}: {r}`)
		end
		return nil
	end
	return r
end
function FX.names()
	local l = {}
	for n in Recipes.list do if n ~= "lasting" then table.insert(l, n) end end
	table.sort(l)
	return l
end
function FX.setQuality(q)
	FX.quality = math.clamp(math.floor(q), 1, 3)
	Engine.quality = FX.quality
end
function FX.init()
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local cam = workspace.CurrentCamera
	FX.setQuality(if touch then (if cam and math.min(cam.ViewportSize.X, cam.ViewportSize.Y) > 700 then 2 else 1) elseif GuiService:IsTenFootInterface() then 2 else 3)
	Engine.init()
	Net.on("FX", function(name, where, params) FX.play(name, where, params) end)
end
function FX.start()
	local l = Recipes.layers -- the ones that must not hitch the first time: a cast, a hit, an explosion
	Engine.warm({ l.flash, l.spark, l.sparkAll, l.mote, l.haze, l.sootPuff, l.smoke, l.fleck, l.tongue, l.glint, l.scuff, l.dust, l.murk, l.murkGlow, l.rise })
end
return FX
