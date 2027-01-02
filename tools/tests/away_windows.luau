--!nocheck
-- lune run tools/tests/away_windows : the lamps of a shop, seen from the street. The evening light hangs over the pavement and shines in: it must be out while nobody is inside (client/Windows). Owner: front
local fs, serde = require("@lune/fs"), require("@lune/serde")
local Stub = require("../uishot/stub")
local bad, n = 0, 0
local function ok(c, what) n += 1 if not c then bad += 1 print("FAIL " .. what) end end
local W = Stub.new({ device = "gamepad", images = false })
local cam = { CFrame = W.env.CFrame.new() }
local ws = W.inst("Folder")
rawset(ws, "CurrentCamera", cam)
W.env.workspace = ws
local Windows, Plan = W.require("src/client/Windows"), W.require("src/shared/LightPlan")
local V3, CF = W.env.Vector3, W.env.CFrame
local function shop(name)
	local m = W.inst("Model")
	m.Name = name
	local list = {}
	for _, l in serde.decode("json", fs.readFile(`build/maps/{name}.json`)).lights do
		local p = W.inst("Part") p.Name, p.CFrame, p.Parent = l.n == "Evening" and "Evening" or l.n, CF.new(l.p[1], l.p[2], l.p[3]), m
		if l.n == "WindowLamp" then p:SetAttribute("Street", true) end -- the lamp in our biggest window stays lit for the street
		local q = W.inst(l.kind) q.Brightness, q.Parent = l.b, p
		table.insert(list, { l = q, n = l.n, b = l.b, inside = Plan.indoors(V3.new(l.p[1], l.p[2], l.p[3])) })
	end
	m.Parent = ws
	return m, list
end
local function go()
for _, name in { "Shop3", "Shop4", "Shop6" } do
	local m, list = shop(name)
	Windows._.bind(m)
	cam.CFrame = CF.new(4, 5, -24) Windows._.step(1)
	local dusk = 0
	for _, q in list do
		if q.n == "Evening" then dusk += 1 ok(q.l.Brightness == 0, `{name}: the evening light burns outside`) elseif q.n == "WindowLamp" then ok(q.l.Brightness == q.b, `{name}: the lamp in the big window is out`) elseif q.inside then ok(q.l.Brightness <= q.b * Plan.outside + 1e-6, `{name}: {q.n} shines through the wall`) else ok(q.l.Brightness == q.b, `{name}: {q.n} is the street's, leave it`) end
	end
	ok(dusk >= 1, name .. " has no evening light")
	cam.CFrame = CF.new(4, 5, 18) Windows._.step(1)
	for _, q in list do ok(math.abs(q.l.Brightness - q.b) < 1e-6, `{name}: {q.n} is not back when one comes in`) end
	m.Parent = nil
end
end
local co = coroutine.create(go)
while coroutine.status(co) ~= "dead" do local fine, e = coroutine.resume(co) if not fine then bad += 1 print("FAIL " .. tostring(e)) end end
print(if bad == 0 then `away_windows: all good, {n} checks` else `away_windows: {bad} of {n} failed`)
if bad > 0 then error("failed", 0) end
