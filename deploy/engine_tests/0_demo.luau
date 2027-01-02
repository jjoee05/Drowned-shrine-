-- the graphics demo starts inside the real engine: places, shapes and people are there, and every button works
local RS, SSS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService")
local boot = SSS:FindFirstChild("Server", true)
local faults = 0
game:GetService("LogService").MessageOut:Connect(function(m, k) if k == Enum.MessageType.MessageError or k == Enum.MessageType.MessageWarning then faults += 1 if faults < 40 then print("FAULT", m) end end end)
local mods = {}
for _, n in { "State", "Meshes", "Maps", "Players", "Demo" } do
	local ok, m = pcall(require, boot:FindFirstChild(n))
	if ok then mods[n] = m else print("LOAD FAIL", n, m) end
end
for _, step in { "init", "start" } do for _, n in { "State", "Meshes", "Maps", "Players", "Demo" } do local m = mods[n] if m and m[step] then task.spawn(function() local ok, e = pcall(m[step]) if not ok then print("STEP FAIL", n, step, e) end end) end end end
local t0 = os.clock()
while not mods.State.data.demo and os.clock() - t0 < 70 do task.wait(0.2) end
print(string.format("first picture after %.0f s", os.clock() - t0), workspace:FindFirstChild("Area_road") ~= nil, "shapes", #RS.Meshes:GetChildren())
local function bare(m) local n, real = 0, 0 for _, d in m:GetDescendants() do if d:IsA("BasePart") and d:GetAttribute("Mesh") then n += 1 if d:IsA("MeshPart") then real += 1 end end end return `{real} of {n} real` end
if workspace:FindFirstChild("Area_road") then print("road", bare(workspace.Area_road)) end
local ids = require(RS.Shared.gen.AssetIds)
local want = 0 for _ in ids.people or {} do want += 1 end
while #RS.People:GetChildren() < want and os.clock() - t0 < 100 do task.wait(0.5) end
print("people", #RS.People:GetChildren(), "of", want)
local p = RS.People:FindFirstChild("wat") or RS.People:GetChildren()[1]
if p then
	local bones, first = 0, nil
	for _, d in p:GetDescendants() do
		if d:IsA("Bone") then bones += 1 first = first or d:GetFullName() elseif d:IsA("BasePart") then
			local e = pcall(function() return d.HasSkinnedMesh end) and d.HasSkinnedMesh
			print("  ", d.ClassName, d.Name, d.Size, d.Position, "skinned", e)
		end
	end
	print("bones", bones, first)
	local face = p:FindFirstChild("head1_Skin", true) or p:FindFirstChild("head_Skin", true)
	if face then
		local ok, e = pcall(function()
			local em = game:GetService("AssetService"):CreateEditableMeshAsync(Content.fromUri(face.MeshId))
			local c, k = em:GetColors(), {}
			for i = 1, math.min(#c, 2000), 400 do table.insert(k, em:GetColor(c[i]):ToHex()) end
			return `{#em:GetFaces()} faces, {#em:GetVertices()} corners, colours {table.concat(k, " ")}`
		end)
		print("face", ok, e)
	end
end
for _, b in { "up", "up", "up", "up", "next" } do
	mods.Demo.press(b)
	local t = os.clock()
	task.wait(0.3)
	while mods.State.data.demo.busy and os.clock() - t < 20 do task.wait(0.1) end
	local l = {} for _, m in workspace:GetChildren() do if m:IsA("Model") then table.insert(l, m.Name) end end
	print("pressed", b, mods.State.data.demo.name, string.format("%.1f s", os.clock() - t), table.concat(l, " "))
end
for _, n in { "Street", "Shop3" } do local m = workspace:FindFirstChild(n) if m then print(n, bare(m)) end end
do -- the weave on the clothes
	local ok, e = pcall(function()
		local sp = game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("PeopleCloth", true) or game:GetService("StarterPlayer"):FindFirstChild("PeopleCloth", true)
		local img = game:GetService("AssetService"):CreateEditableImageAsync(Content.fromUri("rbxassetid://" .. string.format("%.0f", ids.textures.cloth_tweed_c)))
		local b = require(sp).veil(img:ReadPixelsBuffer(Vector2.zero, img.Size), img.Size.X * img.Size.Y)
		local lo, hi, sum = 255, 0, 0
		for i = 3, 40003, 4 do local a = buffer.readu8(b, i) lo, hi, sum = math.min(lo, a), math.max(hi, a), sum + a end
		img:WritePixelsBuffer(Vector2.zero, img.Size, b)
		local sa = game:GetService("AssetService"):CreateSurfaceAppearanceAsync({ ColorMap = Content.fromObject(img) })
		return `{img.Size} veil {lo}..{hi} mean {math.floor(sum / 10001)}, {sa.ClassName} {sa.AlphaMode}`
	end)
	print("weave", ok, e)
end
do -- Roblox's own speech
	local ok, e = pcall(function()
		local t = Instance.new("AudioTextToSpeech")
		t.Text, t.VoiceId, t.Pitch, t.Speed, t.Parent = "Good evening.", "1", -1, 0.92, workspace
		return tostring(t:LoadAsync())
	end)
	print("speech", ok, e)
end
for _, n in { "Street", "Shop3" } do
	local m = workspace:FindFirstChild(n)
	if m then
		local panes, flat, lamps, sum = 0, 0, 0, 0
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				if d:GetAttribute("Window") then panes += 1 end
				if not d.CastShadow and d.Transparency < 0.3 and d.Material ~= Enum.Material.Glass and d.Material ~= Enum.Material.Neon then flat += 1 end
			elseif d:IsA("Light") then lamps += 1 sum += d.Brightness end
		end
		print(n, "windows", panes, "solid without a shadow", flat, "lamps", lamps, string.format("%.1f", sum))
	end
end
-- 2 Jan: the bigger shops were never looked at in the real engine (Jamie saw boxes and missing walls after an upgrade). Every step up, every place: how much of it is real, and what is not
for i = 1, 3 do
	mods.Demo.press("up")
	local t = os.clock()
	task.wait(0.3)
	while mods.State.data.demo.busy and os.clock() - t < 20 do task.wait(0.1) end
	for _, m in workspace:GetChildren() do
		if m:IsA("Model") and string.sub(m.Name, 1, 4) == "Shop" then
			local lost, n = {}, 0
			for _, d in m:GetDescendants() do if d:IsA("BasePart") and d:GetAttribute("Mesh") and not d:IsA("MeshPart") then n += 1 if #lost < 12 then table.insert(lost, d:GetAttribute("Mesh")) end end end
			print("up", i, mods.State.data.demo.name, m.Name, bare(m), if n > 0 then "NOT REAL: " .. table.concat(lost, " ") else "")
		end
	end
end
print("faults", faults)
