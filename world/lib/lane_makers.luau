--!nocheck
-- The thirteen old wandmakers' signs over Lantern Lane (owner: day; Shared/DayMakers has the places). An iron arm, a small board lettered on both sides (lib/town turns the planks into real signs), a dead lamp, and what was left behind.
local luau, fs = require("@lune/luau"), require("@lune/fs")
return function(kit, Kit)
	local V, CF, A = Kit.V, Kit.CF, Kit.A
	local R = require("@lune/roblox")
	local M = luau.load(fs.readFile("src/shared/DayMakers.luau"), { environment = { CFrame = R.CFrame, Vector3 = R.Vector3 } })()
	for i, m in M.LIST do
		local at = M.at(i)
		local g = kit:prop("day_maker_arm", at)
		local q = kit:prop("day_left_" .. i, at * CF(0, -3.06, -1.75), nil, 1.7)
		for _, k in { g, q } do for _, p in k:GetDescendants() do if p:IsA("BasePart") then p.CanCollide = false end end end
		for s = -1, 1, 2 do kit:text(at * CF(s * 0.075, -2.02, -1.75) * A(0, -90 * s, 0) * A(0, 0, (i % 3 - 1) * 1.2), V(2.6, 2.0, 0.08), m.sign, { back = "#5c5338" }) end
		kit:marker("Maker" .. i, at * CF(M.LOOK))
	end
end
