-- lune run tools/tests/night_sky : no evening or night of the game may hand the engine an hour at which it blackens the sky, and never an afternoon without our own sky hanging. Owner: nights.
local R, fs = require("@lune/roblox"), require("@lune/fs")
local n = 0
local function ok(v, why) n += 1; if not v then error("night_sky: " .. why, 2) end end
local function signal() local f = {}; return { Connect = function(_, g) table.insert(f, g); return { Disconnect = function() end } end, Fire = function(_, ...) for _, g in f do g(...) end end } end
local kids, attrs, added, removed = {}, {}, signal(), signal()
local function thing(class)
	local p = { ClassName = class, Name = class }
	return setmetatable({}, { __index = p, __newindex = function(s, k, v)
		if k == "Parent" then
			local i = table.find(kids, s)
			if v and not i then table.insert(kids, s); p.Parent = v; added:Fire(s) elseif not v and i then table.remove(kids, i); p.Parent = nil; removed:Fire(s) end
		else p[k] = v end
	end })
end
local L = { ChildAdded = added, ChildRemoved = removed }
function L:GetAttribute(k) return attrs[k] end
function L:SetAttribute(k, v) attrs[k] = v end
function L:GetAttributeChangedSignal() return signal() end
function L:FindFirstChild(x) for _, c in kids do if c.Name == x then return c end end return nil end
function L:FindFirstChildOfClass(x) for _, c in kids do if c.ClassName == x then return c end end return nil end
local Moods = require("../../src/shared/Moods")
local function load(images)
	table.clear(kids); table.clear(attrs)
	local shared = { Moods = Moods, gen = { AssetIds = { images = images } }, vendor = { spr = "spr" }, LightPlan = { indoors = function() return false end }, Signal = { new = signal }, Net = {} }
	local state, step, tele = { data = { phase = "Title", customersLeft = 0 }, changed = signal() }, nil, nil
	local gs = { Lighting = L, RunService = { BindToRenderStep = function(_, _, _, f) step = f end }, Players = {}, UserInputService = { TouchEnabled = true, KeyboardEnabled = false }, GuiService = { IsTenFootInterface = function() return false end } }
	gs.ReplicatedStorage = { WaitForChild = function(_, k) return shared end, Shared = shared }
	local mods = { ["./ClientState"] = state }
	shared.Net.on = function(k, f) if k == "Teleported" then tele = f end end
	local parent = setmetatable({ WaitForChild = function(_, k) return k end }, { __index = function(_, k) return k end })
	local src = fs.readFile("src/client/Atmosphere.luau")
	local env = setmetatable({ script = { Parent = parent }, game = { GetService = function(_, k) return gs[k] or {} end }, workspace = { CurrentCamera = nil, FindFirstChild = function() end, GetAttribute = function() end, ChildAdded = signal(), ChildRemoved = signal() }, Instance = { new = thing }, Color3 = R.Color3, Vector3 = R.Vector3, CFrame = R.CFrame, Enum = R.Enum, warn = function() end,
		task = { defer = function(f) f() end, spawn = function() end, delay = function() end, wait = function() end }, typeof = typeof, require = function(k) return if type(k) == "string" then mods[k] or {} else k end }, { __index = getfenv and getfenv() or _G })
	for _, k in { "math", "string", "table", "pcall", "tostring", "tonumber", "type", "assert", "error", "setmetatable", "ipairs", "pairs", "select", "os", "print", "next" } do rawset(env, k, ({ math = math, string = string, table = table, pcall = pcall, tostring = tostring, tonumber = tonumber, type = type, assert = assert, error = error, setmetatable = setmetatable, ipairs = ipairs, pairs = pairs, select = select, os = os, print = print, next = next })[k]) end
	local A = require("@lune/luau").load(src, { debugName = "Atmosphere", environment = env })()
	A.init()
	return A, state, function(k) tele(k) end, function(p, full) for k, v in p do state.data[k] = v end state.changed:Fire(p, full) end
end
local function skies() local c = 0 for _, k in kids do if k.ClassName == "Sky" then c += 1 end end return c end
local IDS = { sky_ft = 1, sky_lf = 2, sky_bk = 3, sky_rt = 4, sky_up = 5, sky_dn = 6 }
local A, _, go, patch = load(IDS)
for key, m in Moods.list do
	A.set(key, 0)
	ok(L.ClockTime > 6 and L.ClockTime < 17, `{key}: the engine is told {L.ClockTime} and paints the sky black`)
	ok(attrs.Hour == m.clock, key .. ": the real hour is lost")
	if Moods.dark(m.clock) then
		ok(skies() == 1, key .. ": an afternoon without our own sky is bright blue")
		ok(L.Brightness <= m.bright * 0.5, key .. ": the sun is not turned down")
	end
end
A.set("Area_wood", 0)
local own = thing("Sky"); own.Name = "NightHeaven"; own.Parent = L
ok(skies() == 1 and L:FindFirstChildOfClass("Sky") == own, "a night's own sky goes before the dusk")
own.Parent = nil
ok(skies() == 1, "and the dusk comes back after it")
A.set(nil, 0)
-- the first screen stands on the forest road and must have the forest road's light, whichever word comes first
patch({ phase = "Demo", stage = 1, day = 1 }, true); ok(A.key == "Area_road", "the first screen has " .. tostring(A.key))
go("Area_road"); patch({ phase = "Demo", stage = 1 }, true); ok(A.key == "Area_road", "the first screen, the road told first: " .. tostring(A.key))
-- without our pictures: the old way
A = load({})
A.set("Area_wood", 0)
ok(L.ClockTime == Moods.list.Area_wood.clock and skies() == 0, "without a sky of ours the clock must stay in the night")
print(`night_sky: all good, {n} checks`)
