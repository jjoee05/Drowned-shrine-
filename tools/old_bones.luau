--!nocheck
-- lune run tools/old_bones <model> : the skeleton the first model had, as JSON { bone = { parent, x, y, z } }. The big beasts get new bodies on their old bones, so every movement written for them still holds. Owner: creatures chat
local fs, process, serde, luau, R = require("@lune/fs"), require("@lune/process"), require("@lune/serde"), require("@lune/luau"), require("@lune/roblox")
local src = fs.readFile("src/shared/gen/Models.luau")
local M = luau.load(src, { environment = setmetatable({ Vector3 = R.Vector3, CFrame = R.CFrame, Color3 = R.Color3, Enum = R.Enum }, { __index = getfenv() }) })()
local d = M[process.args[1]] or (M.models and M.models[process.args[1]])
print(string.sub(serde.encode("json", d.bones or d), 1, tonumber(process.args[2]) or 1e9))
