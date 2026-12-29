--!nocheck
-- the weave: a pale thread is clear, a dark one is black and never quite solid; the picture suits the distance and does not flicker on the line. Owner: people chat
local fs, luau = require("@lune/fs"), require("@lune/luau")
local src = fs.readFile("src/client/PeopleCloth.luau")
local G = { GetService = function(_, n) return { TouchEnabled = false, IsTenFootInterface = function() return true end, WaitForChild = function() return { gen = { AssetIds = "ids" } } end } end }
local M = luau.load(src, { environment = setmetatable({ game = G, require = function() return { textures = {} } end, workspace = {}, Enum = {}, task = { spawn = function() end } }, { __index = getfenv() }) })()
local b = buffer.create(16)
for i, v in { 230, 255, 115, 0 } do buffer.fill(b, (i - 1) * 4, v, 3) buffer.writeu8(b, (i - 1) * 4 + 3, 255) end
M.veil(b, 4, 1)
local a = {} for i = 0, 3 do assert(buffer.readu8(b, i * 4) == 0 and buffer.readu8(b, i * 4 + 1) == 0 and buffer.readu8(b, i * 4 + 2) == 0, "black") a[i + 1] = buffer.readu8(b, i * 4 + 3) end
assert(a[1] == 0 and a[2] == 0 and math.abs(a[3] - 128) <= 1 and a[4] == 217, table.concat(a, " "))
assert(M.level(5) == 1 and M.level(15) == 2 and M.level(30) == 3 and M.level(90) == 4 and M.level(9.5, 1) == 1 and M.level(9.5, 2) == 2)
print("away_cloth: all good")
