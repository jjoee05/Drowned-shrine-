--!nocheck
-- lune run tools/maker_echo_shot : build/maps/EchoRest.json and EchoMove.json, the Lane with every maker's lamp lit, the keepsakes hanging still and in the middle of their piece. Then tools/render.mjs map EchoMove ... Owner: front.
local fs, serde, luau, R = require("@lune/fs"), require("@lune/serde"), require("@lune/luau"), require("@lune/roblox")
local function pure(f) return luau.load(fs.readFile(f), { environment = { CFrame = R.CFrame, Vector3 = R.Vector3 } })() end
local Echo, Plan = pure("src/shared/MakerEcho.luau"), pure("src/shared/DayMakers.luau")
local AT = { 1.55, 0.7, 0.35, 1.4, 3.2, 2.5, 1.05, 0.38, 1.4, 2.1, 1.3, 1.05, 2.4 }
for _, name in { "EchoRest", "EchoMove" } do
	local j = serde.decode("json", fs.readFile("build/maps/Street.json"))
	j.name = name
	for _, p in j.parts do
		local i = tonumber(string.match(p.e or "", "^day_left_(%d+)__"))
		if i and name == "EchoMove" then
			local nod, turn, sway, lift = Echo.pose(i, AT[i])
			local h = Plan.at(i) * R.CFrame.new(0, -3.06, -1.75)
			p.c = { (h * R.CFrame.new(0, lift, 0) * R.CFrame.Angles(0, turn, 0) * R.CFrame.Angles(nod, 0, sway) * h:Inverse() * R.CFrame.new(table.unpack(p.c))):GetComponents() }
		end
	end
	for i in Plan.LIST do
		local l = (Plan.at(i) * R.CFrame.new(Plan.LAMP + R.Vector3.new(1.15, -0.27, 0.35))).Position
		table.insert(j.lights, { a = 0, b = 2.1, d = { 0, 0, -1 }, k = "ffb86c", kind = "PointLight", n = "Lamp", p = { l.X, l.Y, l.Z }, r = 7.5, sh = false })
	end
	fs.writeFile(`build/maps/{name}.json`, serde.encode("json", j))
end
