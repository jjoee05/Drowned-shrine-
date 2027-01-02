--!nocheck
-- lune run tools/tests/away_till : the till shows what is in it (client/TillCount, world/lib/till_count). Owner: front.
local fs, luau, process, R = require("@lune/fs"), require("@lune/luau"), require("@lune/process"), require("@lune/roblox")
local n, bad = 0, 0
local function ok(c, m) n += 1 if not c then bad += 1 print("FAIL " .. m) end end
local data = { coins = 12 }
local cards = {}
for i = 1, 4 do
	local l = { Text = "" }
	local g = { FindFirstChildWhichIsA = function() return l end }
	cards[i] = { l = l, GetAttribute = function() return i end, FindFirstChildWhichIsA = function() return g end }
end
local M = luau.load(fs.readFile("src/client/TillCount.luau"), { debugName = "TillCount", environment = setmetatable({ UDim2 = R.UDim2, require = function() return { data = data } end,
	game = { GetService = function(_, s) return if s == "CollectionService" then { GetTagged = function() return cards end } else { Heartbeat = { Connect = function() end } } end } }, { __index = getfenv() }) })()
local function says() local s = "" for i = 1, 4 do s ..= if cards[i].l.Text == "" then "_" else cards[i].l.Text end return s end
local function run(t) for _ = 1, t * 60 do M.step(1 / 60) end end
M.step(1 / 60) ok(says() == "__12", "says at once what is in it: " .. says())
data.coins = 21 M.step(1 / 60) ok(says() == "__12", "it turns, it does not jump")
run(1) ok(says() == "__21", "twenty-one: " .. says())
ok(cards[3].l.Size.Y.Scale == 1 and cards[3].l.Position.Y.Scale == 0, "the card hangs straight again")
data.coins = 105 run(1) ok(says() == "_105", says())
data.coins = 3 run(1) ok(says() == "___3", "spent: " .. says())
for _ = 1, 30 do data.coins = math.random(0, 9999) run(0.1) end
data.coins = 9 run(1) ok(says() == "___9", "many sales one after the other: it ends right: " .. says())
ok(table.concat(M.cards(123456)) == "9999" and table.concat(M.cards(nil)) == "0" and table.concat(M.cards(-4)) == "0", "never more than four cards, never nothing")
ok(not string.find(fs.readFile("art/models/props_hero.mjs"), "'7031'", 1, true), "no number is carved into the model")
for _, f in { "road", "wagon_pitch", "shop_one" } do
	local s = fs.readFile(`world/lib/{f}.luau`) local _, a = string.gsub(s, 'prop%("till"', "") local _, b = string.gsub(s, 'till_count"%)%.place', "")
	ok(a == b and a > 0, f .. ": every till has its cards")
end
print(if bad == 0 then `away_till: all good, {n} checks` else `away_till: {bad} of {n} FAILED`)
process.exit(if bad == 0 then 0 else 1)
