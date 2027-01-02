--!nocheck
-- lune run tools/tests/away_playerbody : another player gets a real body, his clasp the colour of his rank. Owner: front.
local fs, luau, R = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local n, bad = 0, 0
local function ok(c, m) n += 1 if not c then bad += 1 print("FAIL " .. m) end end
local Looks = require("../../src/shared/Looks")
local way, girth = fs.readFile("src/shared/PeopleWay.luau"), fs.readFile("src/shared/FolkGirth.luau")
for i = 1, 4 do
	local l = Looks.pc(i)
	ok(l.person == "mate" .. i, "coat " .. i .. " has a body: " .. tostring(l.person))
	ok(fs.isFile("assets/people/mate" .. i .. ".glb.xz"), "the body is in the workshop")
	ok(string.find(way, "\tmate" .. i .. " = ") and string.find(girth, "\tmate" .. i .. " = "), "its walk and its girth are known")
end
-- StandIns hands the person on, for players and for nobody else who did not ask
local function load(f, env) return luau.load(fs.readFile(f), { debugName = f, environment = env })() end
local S = load("src/client/StandIns.luau", setmetatable({ require = function(x) return x end, script = setmetatable({}, { __index = function(t) return t end }), game = { GetService = function() return { WaitForChild = function() return { gen = { Models = {} } } end } end }, CFrame = R.CFrame, Vector3 = R.Vector3, Color3 = R.Color3, Enum = R.Enum }, { __index = getfenv() }))
local at = { GetAttribute = function() return 2 end }
local m, look = S.cast("apprentice", Looks.pc(2), at)
ok(m == "customer" and look.person == "mate2" and look.groups.outfit == "coat", "a player is drawn with his own body, and the old kit under it")
local _, none = S.cast("apprentice", nil, at)
ok(none.person == nil and none.groups ~= nil, "without a look: the old kit")
-- the clasp
local parts = { clasp_Metal = { Color = 0 }, waist_Tweed = { Color = 0 } }
local rig = { skin = parts }
local rank = nil
local them = { Character = {}, GetAttribute = function() return rank end }
local me = { Character = {} }
local plain = { Character = {}, GetAttribute = function() return 3 end }
local crowd = {} -- workspace.Actors
local RankLook = load("src/client/UI/RankLook.luau", { Color3 = R.Color3 })
local C = load("src/client/RankClasp.luau", { require = function(x) return if string.find(x, "RankLook") then RankLook else { rigOf = function(c) return if c == them.Character then rig elseif c == plain.Character then {} else nil end } end, script = {}, setmetatable = setmetatable, pairs = pairs, string = string, pcall = pcall, tostring = tostring, warn = print,
	game = { GetService = function(_, s) return if s == "Players" then { LocalPlayer = me, GetPlayers = function() return { me, them, plain } end } else { Heartbeat = { Connect = function() end } } end }, Color3 = R.Color3, workspace = { FindFirstChild = function() return { GetChildren = function() return crowd end } end } })
C.init() C.step(1)
local iron = parts.clasp_Metal.Color
ok(iron ~= 0 and parts.waist_Tweed.Color == 0, "iron without a rank, and only the clasp")
local seen = { iron }
for r = 1, 5 do
	rank = r C.step(1)
	local c = parts.clasp_Metal.Color
	for _, o in seen do ok(math.abs(c.R - o.R) + math.abs(c.G - o.G) + math.abs(c.B - o.B) > 0.1, "rank " .. r .. " looks like another") end
	table.insert(seen, c)
end
do -- a stand-in of the test hall is an actor, and wears his rank like a player
	local m = { Name = "mate_wren", GetAttribute = function() return 4 end }
	local k = { clasp_Metal = { Color = 0, Reflectance = 0 } }
	local was = them.Character
	table.insert(crowd, m)
	them.Character, rig = m, { skin = k } -- rigOf knows him by himself
	C.step(1)
	ok(k.clasp_Metal.Color ~= 0, "a stand-in has a clasp of his rank")
	them.Character = was
end
print(if bad == 0 then `away_playerbody: {n}/{n} all good` else `away_playerbody: {bad} of {n} failed`)
require("@lune/process").exit(if bad == 0 then 0 else 1)
