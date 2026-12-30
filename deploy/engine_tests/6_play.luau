-- the hand games of the bench (Shared/CraftPlay) with the real engine's own types: each is played blind for a while and drawn. Owner: people chat.
local RS = game:GetService("ReplicatedStorage")
local ok, err = pcall(function()
	local Play, Walk, Rig = require(RS.Shared.CraftPlay), require(RS.Shared.CraftWalk), require(RS.Shared.Rig)
	for _, n in { "craft_hammer", "craft_die", "craft_bird", "craft_wing" } do if not Rig.exists(n) then print("FAULT play: no " .. n) end end
	local walk = Walk.new(CFrame.new(-10000, 60, 4000), CFrame.new(-9906, 62, 4000), 4)
	local n = 0
	for kind in Play.KIND do
		local g = Play.new(kind, { walk = walk, level = 6, core = "phoenix", seed = 4, color = "#ff8a3c" })
		for i = 1, 600 do
			g:step(1 / 30, { sx = math.sin(i / 9), sy = -math.abs(math.cos(i / 9)), press = i % 17 == 0 })
			if g.done then break end
			local o = Play.show(walk, { props = {}, flames = {} }, g:picture())
			for _, e in o.extra do n += 1 if e.cf.X ~= e.cf.X then error(kind .. ": a piece is nowhere") end end
			if o.right.wrist.X ~= o.right.wrist.X then error(kind .. ": the hand is nowhere") end
		end
		local s = g:score()
		if s ~= s or s < 0 or s > 1 then error(kind .. " scores " .. tostring(s)) end
	end
	print("play: all eight hand games run, pieces drawn", n)
end)
if not ok then print("FAULT play", err) end
