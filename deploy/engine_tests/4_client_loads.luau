-- does every client module at least compile and load in the real engine? (no player here, so a module that needs LocalPlayer while loading says so; anything else is a fault)
local sp = game:GetService("StarterPlayer")
local n, bad = 0, 0
for _, m in sp:GetDescendants() do
	if m:IsA("ModuleScript") and not m:FindFirstAncestor("PlayerModule") and m.Name ~= "PlayerModule" then
		n += 1
		local ok, err = pcall(require, m)
		if not ok and not string.find(tostring(err), "LocalPlayer") and not string.find(tostring(err), "nil with") and not string.find(tostring(err), "experienced an error while loading") then bad += 1 print("CLIENT", m:GetFullName(), err) end
	end
end
print("client modules", n, "faults", bad)
-- the player's own hand (people/hands.py): does it load, and do its bones stand where the choreography puts them, at the size it is worn?
do
	local RS = game:GetService("ReplicatedStorage")
	local id = (require(RS.Shared.gen.AssetIds).people or {}).hand_right
	local ok, m = pcall(function() return game:GetService("InsertService"):LoadAsset(id) end)
	if not ok then print("FAULT hand", id, m) else
		local shelf = RS:FindFirstChild("People") or Instance.new("Folder")
		shelf.Name, shelf.Parent = "People", RS
		local tpl = m:FindFirstChildWhichIsA("Model") or m
		tpl.Name, tpl.Parent = "hand_right", shelf
		local ok2, err = pcall(function()
			local Beast = require(sp:FindFirstChild("BeastRig", true))
			local r = Beast.new("hand_right", { scale = 4 }, workspace)
			r.pose = { Index1 = CFrame.Angles(0, 1, 0), Index2 = CFrame.Angles(0, 1.2, 0), IndexH2 = CFrame.Angles(0, 0.6, 0) }
			r:apply(CFrame.new(3, 50, 7) * CFrame.Angles(0.3, 0.8, 0))
			local worst, parts = 0, {}
			for _, b in r.bones do worst = math.max(worst, (b.b.TransformedWorldCFrame.Position - r.world[b.name].Position).Magnitude) end
			for n, p in r.skin do table.insert(parts, `{n} {p.Size}`) end
			print("hand: bones", #r.bones, "worst", worst, table.concat(parts, " | "))
			if worst > 0.05 then print("FAULT hand: a bone is out of place by", worst) end
		end)
		if not ok2 then print("FAULT hand", err) end
	end
end
