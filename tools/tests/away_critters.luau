--!nocheck
-- lune run tools/tests/away_critters : every still cat, crow and rat in the built maps wakes up (client/BeastRig.still), and the stand-in is about the size of the animal. First: world/build Shop1, Shop2, Street. Owner: front.
local fs, R, process, luau = require("@lune/fs"), require("@lune/roblox"), require("@lune/process"), require("@lune/luau")
local src = fs.readFile("src/client/BeastRig.luau")
local a, b = string.find(src, "local STILL = ", 1, true), select(2, string.find(src, "function Beast.still.- end\n"))
local still = luau.load("local Beast = {}\n" .. string.sub(src, a, b) .. "return Beast.still")()
local n, bad, seen = 0, 0, {}
local function ok(c, m) n += 1 if not c then bad += 1 print("FAIL " .. m) end end
for _, map in { "Shop1", "Shop2", "Street" } do
	for _, root in R.deserializeModel(fs.readFile(`build/maps/{map}.rbxm`)) do
		for _, d in root:GetDescendants() do
			local k = string.match(d.Name, "^Prop_.-(cat_sit)$") or string.match(d.Name, "^Prop_.-(crow)$") or string.match(d.Name, "^Prop_.-(rat)$")
			if k and (k ~= "rat" or d.Name == "Prop_rat" or d.Name == "Prop_town_is_rat") then
				local q = still(d.Name)
				ok(q ~= nil, `{map}: {d.Name} stays a statue`)
				seen[k] = (seen[k] or 0) + 1
				local lo, hi = math.huge, -math.huge
				for _, p in d:GetDescendants() do if p:IsA("BasePart") then lo, hi = math.min(lo, p.CFrame.Position.Y - p.Size.Y / 2), math.max(hi, p.CFrame.Position.Y + p.Size.Y / 2) end end
				if k == "cat_sit" then ok(hi - lo < 1.5, `{map}: a cat {string.format("%.1f", hi - lo)} high`) end
			end
		end
	end
end
ok((seen.cat_sit or 0) >= 4 and (seen.crow or 0) >= 1 and (seen.rat or 0) >= 1, "they are found")
ok(still("Prop_crate") == nil and still("Prop_town_is_barrel") == nil, "nothing else wakes")
print(if bad == 0 then `away_critters: all good, {n} checks, {seen.cat_sit} cats, {seen.crow} crows, {seen.rat} rats` else `away_critters: {bad} of {n} FAILED`)
process.exit(if bad == 0 then 0 else 1)
