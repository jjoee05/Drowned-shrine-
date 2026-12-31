--!nonstrict
-- NOTHING POPS IN. Owner: hands. Jamie, 31 Dec: "would rather have loading screens than loading in textures / lighting".
-- A screen (ReplicatedFirst LoadScreen) lies over the game at the start and at every change of place. It lifts when every piece of the place has arrived, every shape and picture of it is in memory,
-- the real surfaces are painted on round the camera, and it has all lain still for a moment; or after CAP seconds, whatever happens. The server's half: server/LoadGate.
--   Loading.busy() → bool     Loading.clear() yields until the screen is gone     Loading.changed:Connect(fn(up))
local ContentProvider = game:GetService("ContentProvider")
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local ClientState = require("./ClientState")
local Loading = { changed = Signal.new() }
local CAP, BOOT = 20, 45 -- seconds: a change of place; the start, where the server itself may still be fetching
local Screen, Real
local run = nil -- { id, title, born }
local had = {} -- [content id] = true: already asked for once
local function opt(n)
	local m = script.Parent:FindFirstChild(n)
	local ok, r = pcall(require, m)
	return m and ok and r or nil
end
local function place(m) return m:IsA("Model") and (m.Name == "Street" or string.match(m.Name, "^Shop%d") ~= nil or string.match(m.Name, "^Area_") ~= nil) end
-- everything in `roots` that has to be fetched, each thing once
local function wants(roots, again)
	local list, here = {}, {}
	local function add(id, i)
		if type(id) ~= "string" or id == "" or here[id] or had[id] and not again then return end
		here[id] = true
		table.insert(list, { id, i })
	end
	for _, root in roots do
		for _, d in root:GetDescendants() do
			if d:IsA("MeshPart") then add(d.MeshId, d) if d.TextureID ~= "" then add(d.TextureID, d.TextureID) end
			elseif d:IsA("Decal") then add(d.Texture, d) -- a Texture is one too
			elseif d:IsA("SpecialMesh") then add(d.MeshId, d) end
		end
	end
	return list
end
-- yields until they are here (or `alive` says stop); so many at once, in small handfuls so that the wand has something to show
local function fetch(list, lanes, alive, step)
	local i, done, open = 1, 0, 0
	local function lane()
		open += 1
		while i <= #list and alive() do
			local hand, ids = {}, {}
			for _ = 1, 16 do
				local e = list[i]
				if not e then break end
				i += 1
				table.insert(ids, e[1])
				table.insert(hand, e[2])
			end
			pcall(function() ContentProvider:PreloadAsync(hand) end)
			for _, id in ids do had[id] = true end
			done += #hand
			if step then step(done / #list) end
		end
		open -= 1
	end
	for _ = 1, math.min(lanes, math.ceil(#list / 16)) do task.spawn(lane) end
	while open > 0 and alive() do task.wait(0.05) end
end
local function parts(m)
	local n = 0
	for _, d in m:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
	return n
end
local function sink() return Enum.ContextActionResult.Sink end
local function hands(off) -- nothing underneath can be pressed while it cannot be seen
	pcall(function() GuiService.GuiNavigationEnabled = not off end)
	pcall(function()
		if off then ContextActionService:BindActionAtPriority("LoadingSink", sink, false, 9000, Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonB, Enum.KeyCode.ButtonX, Enum.KeyCode.ButtonY, Enum.KeyCode.ButtonR2, Enum.KeyCode.ButtonL2, Enum.KeyCode.Return, Enum.KeyCode.Space)
		else ContextActionService:UnbindAction("LoadingSink") end
	end)
end
local function tip()
	local ok, s = pcall(function()
		local st = ClientState.data.title
		return require(Shared.Story.Tips).pick(nil, ClientState.data.stage or st and st.save and st.save.chapter or 1)
	end)
	return ok and s or ""
end
local function cover(id, name, text, quick)
	local s = { id = id, born = os.clock() }
	run = s
	hands(true)
	if Real then Real.hurry(true) end
	if Screen then
		Screen.owned = true
		Screen.show(name, text or tip(), quick)
	end
	Loading.changed:Fire(true)
	return s
end
local function lift(s)
	if run ~= s then return end
	run = nil
	hands(false)
	if Real then Real.hurry(false) end
	if Screen then
		Screen.progress(1)
		Screen.hide(0.9)
	end
	Loading.changed:Fire(false)
end
-- fetch what is there now, then let the surfaces be painted round the camera
local function gather(s, roots, cap)
	local function alive() return run == s and os.clock() - s.born < cap end
	local list = wants(roots, true)
	fetch(list, 8, alive, function(k) if Screen then Screen.progress(0.12 + 0.68 * k) end end)
	return alive
end
local function still(alive, cap) -- the surfaces are on, and stay on for half a second
	local t0, since, most = os.clock(), nil, 1
	while alive() and os.clock() - t0 < cap do
		local left = if Real then Real.left() else 0
		most = math.max(most, left)
		if Screen then Screen.progress(0.8 + 0.18 * (1 - left / most)) end
		if left == 0 then since = since or os.clock() else since = nil end
		if since and os.clock() - since > 0.5 then return end
		task.wait(0.1)
	end
end
function Loading.busy() return run ~= nil end
function Loading.clear() while run do task.wait(0.05) end end
-- ── the start ──
local function boot()
	local s = cover(0, nil, nil, true)
	local function young() return run == s and os.clock() - s.born < BOOT end
	local roots, n, quiet = {}, -1, os.clock()
	while young() do -- the first place is put up by the server, once it has its shapes
		table.clear(roots)
		local c = 0
		for _, m in workspace:GetChildren() do if place(m) then table.insert(roots, m) c += parts(m) end end
		if c ~= n then n, quiet = c, os.clock() end
		if c > 40 and os.clock() - quiet > 0.8 then break end
		if Screen then Screen.progress(math.min(0.12, (os.clock() - s.born) / 120)) end
		task.wait(0.2)
	end
	if run ~= s then return end -- a change of place has taken over
	s.born = os.clock() -- the twenty seconds are for this player's own line
	local ids = {}
	pcall(function() for _, id in (require(Shared.gen.AssetIds) :: any).images or {} do table.insert(ids, { "rbxassetid://" .. id, "rbxassetid://" .. id }) end end)
	task.spawn(fetch, ids, 2, young)
	local alive = gather(s, roots, CAP)
	-- small things that come out in the middle of a day (the moth, the jar, the letter, thimbles…) and are in no map: before the screen goes, or they would pop in one by one
	local shelf, small = RS:FindFirstChild("Meshes"), {}
	if shelf and shelf:IsA("Folder") then
		for _, d in shelf:GetChildren() do if d:IsA("MeshPart") and (string.sub(d.Name, 1, 4) == "day_" or string.sub(d.Name, 1, 5) == "cast_" or string.sub(d.Name, 1, 10) == "hand_fine_") and not had[d.MeshId] then table.insert(small, { d.MeshId, d }) end end
	end
	fetch(small, 6, alive)
	still(alive, 8)
	if alive() then task.wait(0.7) end -- the light settles
	lift(s)
	-- the rest of the game's shapes, quietly, behind everything else: people first, because they walk up to you
	task.wait(6)
	for _, n2 in { "People", "Meshes" } do
		local f = RS:FindFirstChild(n2)
		if f and f:IsA("Folder") then
			local rest = wants({ f })
			for i = 1, #rest, 24 do
				while run do task.wait(0.5) end
				fetch(table.move(rest, i, math.min(#rest, i + 23), 1, {}), 1, function() return true end)
				task.wait(0.35)
			end
		end
	end
end
-- ── a change of place, told by server/LoadGate ──
local function shapes(keys)
	local f, l = RS:FindFirstChild("Meshes"), {}
	for _, k in keys do
		local p = f and f:FindFirstChild(k)
		if p and not had[p.MeshId] then table.insert(l, { p.MeshId, p }) end
	end
	return l
end
local function heard(d)
	if type(d) ~= "table" then return end
	if d.on then
		local s = cover(d.id, d.title, d.line)
		task.delay(CAP + 14, lift, s) -- the server has forgotten us
	elseif d.keys then -- shapes of a place we may go to: fetched unseen. d.id: the server waits for it
		local t0 = os.clock()
		fetch(shapes(d.keys), if d.id then 8 else 2, function() return os.clock() - t0 < (if d.id then CAP else 90) end)
		if d.id then Net.send("Loaded", d.id) end
	elseif d.need then
		local s = run
		if not s or s.id ~= d.id then s = cover(d.id, d.title, d.line, true) end
		s.born = os.clock()
		local roots = {}
		for _, q in d.need do -- [1] the map, [2] how many pieces it has
			local m, t0 = nil, os.clock()
			while run == s and os.clock() - t0 < 8 do
				m = workspace:FindFirstChild(q[1])
				if m and parts(m) >= q[2] * 0.985 then break end
				task.wait(0.1)
			end
			if m then table.insert(roots, m) end
		end
		local actors = workspace:FindFirstChild("ActorVisuals")
		if actors then table.insert(roots, actors) end
		still(gather(s, roots, CAP), 6)
		Net.send("Loaded", d.id)
	elseif d.go and run and run.id == d.id then
		local s = run
		local t0 = os.clock()
		still(function() return run == s and os.clock() - t0 < 4 end, 4) -- the eye may have been put somewhere else since
		lift(s)
	end
end
function Loading.init()
	if not Screen then pcall(function() Screen = require((game:GetService("ReplicatedFirst") :: any):WaitForChild("First", 5):WaitForChild("LoadScreen", 5)) end) end
	Real = opt("RealSurfaces")
	if Real and not Real.hurry then Real = nil end
	Net.on("Loading", function(d) task.spawn(heard, d) end)
	task.spawn(boot)
end
function Loading.start() Net.send("Loaded", "hello") end
function Loading.useScreen(s) Screen = s end -- tests
Loading._ = { heard = heard, wants = wants }
return Loading
