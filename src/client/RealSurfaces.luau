--!nonstrict
-- The photographed surfaces (Shared/MaterialSet, pictures in assets/textures) put on while the game runs. Owner: inside.
-- Why not MaterialVariants: a published one is drawn only from its baked TexturePack, and Roblox does not hand ours out (approved, ours, and still "Failure", 28 Dec). The plain pictures do load. So:
--   blocks   a Texture on every face worth seeing: colour, normal and roughness by asset id. Real mip levels, any distance
--   meshes   a SurfaceAppearance made of the same pictures as editable images, near the camera only (those have no mip levels); needs Mesh / Image APIs switched on. Refused = the plain material stays
-- Close-up stages belong to SurfaceMaps, people to their own renderer: both are left alone.
local AssetService = game:GetService("AssetService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Set = require(Shared.MaterialSet)
local IDS = require(Shared.gen.AssetIds).textures or {}
local Real = { faces = 0, empty = 0, meshes = 0, sets = 0 }
local SKIP = { Inspect = true, Forge = true, Bench = true, CoreBench = true, Workroom = true, Workcart = true, Stump = true, Workwagon = true, Worklane = true, CraftStage = true, ActorVisuals = true, Actors = true, LaneMirror = true }
local NEAR, FAR = 62, 78 -- studs: a mesh is dressed inside NEAR and undressed outside FAR
local FACES, MESHES = 5000, 900 -- never more than this many
local SMALL_FACE, SMALL_MESH = 1.4, 0.7
local LIFT = 1.28 -- the pictures average about 0.76
local seen = setmetatable({}, { __mode = "k" })
local made, dead = {}, false
local empty = {} -- sheets whose fine picture came out with nothing in it
local rush = false
local function rushing() return rush end
local fine -- pixels a side for the mesh pictures: full 1024 on a television or computer, 512 on a phone; halves when the device says no
local meshes, queue, head = {}, {}, 1
local waiting = {} -- ground for which there was no room
local function slow() return (game:GetService("Lighting"):GetAttribute("SpeedLevel") or 0) >= 4 end -- client/Speed: see-through edges cost the graphics chip something, so they are among the first to go
local function phone() return UserInputService.TouchEnabled and not GuiService:IsTenFootInterface() end
local function lift(c) return Color3.new(math.min(1, c.R * LIFT), math.min(1, c.G * LIFT), math.min(1, c.B * LIFT)) end
-- no two boards, stones or tiles of one tone: a few per cent lighter or darker, and a breath warmer or cooler, by where the thing stands
local function tone(p)
	local o = p.CFrame.Position
	local a, b = math.sin(o.X * 12.9 + o.Y * 7.3 + o.Z * 31.7) * 43758.5, math.sin(o.X * 3.1 + o.Y * 27.7 + o.Z * 9.2) * 24634.6
	local k, w = 1 + ((a - math.floor(a)) - 0.5) * 0.13, ((b - math.floor(b)) - 0.5) * 0.045
	local c = p.Color
	return lift(Color3.new(math.clamp(c.R * k * (1 + w), 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k * (1 - w), 0, 1)))
end
local function uri(id) return "rbxassetid://" .. string.format("%.0f", id) end
local function skinOf(p) -- a photo sheet of its own, in its own colours (Shared/MaterialSet.skins): nothing is lifted, and it has its picture at every distance
	local s = p:GetAttribute("Skin")
	local row = s and Set.skins[s]
	return if row and IDS[row.set .. "_c"] then row else nil
end
local function rowOf(p)
	local skin = skinOf(p)
	if skin then return skin end
	local row = Set.list[p.Material.Name]
	return if row and IDS[row.set .. "_c"] then row else nil
end
-- NOTHING IS EVER WHITE (front, 2 Jan; Jamie's phone: a forest floor like snow, white leaves, white birches). Every wedge of ground, every fern and trunk was white underneath, and only its picture made it earth or leaf: so whatever
-- kept the picture away (one too many for a phone, late, refused, thrown out for want of memory) showed as pure white. Now a thing carries the average colour of its own sheet (Shared/SheetTone, times its tint) underneath, always
-- PAINT IS PAINT (front, 2 Jan; Jamie's phone, 15:5x: the sign WANDS was a bare white board and the awning had lost its green). A mesh that wears a photograph as its TextureID is shown in the photograph's own
-- colours: the engine does not ask for its Color any more. For wood, stone and leaves that is right, their Color is hardly a tint. But paint, canvas and velvet are pale sheets that live by their Color: from 34 studs on, and at
-- any distance where the finer surface is refused, all of them went white. So whoever is strongly coloured on a pale sheet has no photograph from afar: he has his colour, as dark as the sheet makes it near by
local Tone = require(Shared.SheetTone)
local PALE = { paint = true, canvas = true, bits = true, jute = true, wool = true, room_velvet = true, room_hide = true }
local function alike(a, b) return b ~= nil and math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.01 end
local function painted(p): boolean
	if not PALE[p:GetAttribute("Skin")] then return false end
	local c = p:GetAttribute("Paint") or p.Color
	local most = math.max(c.R, c.G, c.B)
	return most - math.min(c.R, c.G, c.B) > 0.14 or most < 0.62
end
local function under(p) -- → e: what it is painted (e.paint), and now it looks like that under its picture
	local t = Tone[p:GetAttribute("Skin")]
	if not t then return nil end
	local e = { p = p, tone = t, paint = p:GetAttribute("Paint") or p.Color } -- a copy of a thing that was already dressed knows its true paint
	p:SetAttribute("Paint", e.paint)
	return e
end
local function wear(e) -- also under the finer surface near by: should that lose its picture, this is what is left
	if not e.paint then return end
	local c, t = e.paint, e.tone
	e.shown = Color3.new(c.R * t[1], c.G * t[2], c.B * t[3]) -- before it is put on: where "changed" comes at once, it must know us already, or it goes round for ever
	e.p.Color = e.shown
	e.shown = e.p.Color -- read back: the engine keeps whole steps of 1/255, and its message "changed" comes late
end
local function repainted(e): boolean -- somebody else gave it a colour
	if not e.paint or alike(e.p.Color, e.shown) then return false end
	e.paint = e.p.Color
	e.p:SetAttribute("Paint", e.paint)
	return true
end
-- faces in use. Given back when the thing has left the world, looked up and not only waited for: where `Destroying` does not come for what the server takes away, the next forest found every place taken (characters, 2 Jan; tests away_white)
local held, heldAt = {}, 1
local function hold(p, n) table.insert(held, { p = p, n = n }) end
local function sweep(n)
	for _ = 1, math.min(n, #held) do
		if heldAt > #held then heldAt = 1 end
		local w = held[heldAt]
		if w.p.Parent and (not w.p.IsDescendantOf or w.p:IsDescendantOf(workspace)) then
			heldAt += 1
		else
			Real.faces -= w.n
			held[heldAt] = held[#held]
			held[#held] = nil
			for _, c in if w.p.GetChildren then w.p:GetChildren() else {} do if c.Name == "Real" then pcall(c.Destroy, c) end end
			seen[w.p] = nil -- should it come back, it is dressed afresh
		end
	end
end
-- ── blocks ──
local SIDES = { { "Top", "X", "Z" }, { "Bottom", "X", "Z" }, { "Front", "X", "Y" }, { "Back", "X", "Y" }, { "Left", "Z", "Y" }, { "Right", "Z", "Y" } }
local function block(p, row)
	local list, s = {}, p.Size
	local own = skinOf(p) ~= nil
	local base = own and under(p) or nil
	if base then wear(base) end
	local function face() return if base then base.paint elseif own then p.Color else tone(p) end
	local at = p.CFrame.Position
	local d = (at - (Real.eye or at)).Magnitude
	local least = if d < 45 then SMALL_FACE elseif d < 90 then 5 else 16 -- a far wall is worth a picture, a far batten is not
	for _, q in SIDES do
		if s[q[2]] * s[q[3]] >= least and not (q[1] == "Bottom" and at.Y < 4) and math.min(s[q[2]], s[q[3]]) > 0.12 and Real.faces < FACES then
			local t = Instance.new("Texture")
			t.Name = "Real"
			t.Face = Enum.NormalId[q[1]]
			t.Texture = uri(IDS[row.set .. "_c"])
			pcall(function()
				t.NormalMapContent = Content.fromUri(uri(IDS[row.set .. "_n"]))
				t.RoughnessMapContent = Content.fromUri(uri(IDS[row.set .. "_r"]))
				if IDS[row.set .. "_m"] then t.MetalnessMapContent = Content.fromUri(uri(IDS[row.set .. "_m"])) end
			end)
			t.StudsPerTileU, t.StudsPerTileV = row.studs, row.studs
			local o = p.CFrame.Position -- neighbours must not show the same knot
			t.OffsetStudsU, t.OffsetStudsV = (o.X * 1.7 + o.Y) % row.studs, (o.Z * 1.3 + o.Y * 0.7) % row.studs
			t.Color3, t.Transparency = face(), p.Transparency
			t.Parent = p
			table.insert(list, t)
			Real.faces += 1
		end
	end
	if #list == 0 then return end
	p:GetPropertyChangedSignal("Color"):Connect(function()
		if base then if not repainted(base) then return end wear(base) end
		for _, t in list do t.Color3 = face() end
	end)
	p:GetPropertyChangedSignal("Transparency"):Connect(function() for _, t in list do t.Transparency = p.Transparency end end)
	p:GetPropertyChangedSignal("Material"):Connect(function() local on = Set.list[p.Material.Name] == row for _, t in list do t.Parent = if on then p else nil end end)
	hold(p, #list)
end
-- ── wedges: the wild land (world/lib/wild_land) is made of them: every triangle of ground is the flat side of a thin wedge, and until 28 Dec those had no picture at all,
-- so every forest floor was the plain Roblox material (Jamie: "that ground is still nowhere near enough detail"). Only the side that looks up is dressed. Added by the old PM chat
local function wedge(p, row)
	local s = p.Size
	local up = p.CFrame.RightVector.Y
	local own = skinOf(p) ~= nil
	local base = own and under(p) or nil
	if base then wear(base) end
	if s.Y * s.Z * 0.5 < 3 or math.abs(up) < 0.25 then return end
	if Real.faces >= FACES then -- no room now: as soon as another place is gone
		table.insert(waiting, p)
		return
	end
	local t = Instance.new("Texture")
	t.Name = "Real"
	t.Face = if up > 0 then Enum.NormalId.Right else Enum.NormalId.Left
	t.Texture = uri(IDS[row.set .. "_c"])
	pcall(function()
		t.NormalMapContent = Content.fromUri(uri(IDS[row.set .. "_n"]))
		t.RoughnessMapContent = Content.fromUri(uri(IDS[row.set .. "_r"]))
	end)
	t.StudsPerTileU, t.StudsPerTileV = row.studs, row.studs
	local o = p.CFrame.Position
	t.OffsetStudsU, t.OffsetStudsV = (o.X * 1.7 + o.Y) % row.studs, (o.Z * 1.3 + o.Y * 0.7) % row.studs
	local function face() return if base then base.paint elseif own then p.Color else tone(p) end
	t.Color3, t.Transparency = face(), p.Transparency
	if own then t.OffsetStudsU, t.OffsetStudsV = (o.X * 1.7) % row.studs, (o.Z * 1.3) % row.studs end
	t.Parent = p
	Real.faces += 1
	p:GetPropertyChangedSignal("Color"):Connect(function()
		if base then if not repainted(base) then return end wear(base) end
		t.Color3 = face()
	end)
	p:GetPropertyChangedSignal("Transparency"):Connect(function() t.Transparency = p.Transparency end)
	hold(p, 1)
end
-- ── meshes ──
-- editable images have no mip levels: seen from further off, a fine picture turns to sand and fur (Jamie's phone, 28 Dec). So we keep our own: LEVELS of the same picture, each halved again and again
-- (a halving with bilinear reading is a true average), and a mesh wears the one that suits its distance
local LEVELS = { { upTo = 11 }, { upTo = 30, size = 128 }, { upTo = math.huge, size = 64 } }
local function halve(img, n)
	while img.Size.X > n do
		local to = math.max(n, math.floor(img.Size.X / 2))
		local half = AssetService:CreateEditableImage({ Size = Vector2.new(to, to) })
		if not half then error("no memory left for editable images") end
		half:DrawImageTransformed(Vector2.new(to / 2, to / 2), Vector2.one * (to / img.Size.X), 0, img, { CombineType = Enum.ImageCombineType.Overwrite, PivotPoint = img.Size / 2 })
		img:Destroy()
		img = half
	end
	return img
end
local function picture(id, n) return halve(AssetService:CreateEditableImageAsync(Content.fromUri(uri(id))), n) end
-- leaves, needles and ferns: the sheet's mask (<set>_a, tools/scans/leafmask.py) goes into the picture's alpha, so near the eye a spray has the edges of its leaves and not of the scissors (31 Dec, characters)
local whole = false
local ROWS = 96 -- rows at a time: a megapixel in one frame would be felt
local function cutOut(img, mask, more)
	local w, h = img.Size.X, img.Size.Y
	for y = 0, h - 1, ROWS do
		local at, size = Vector2.new(0, y), Vector2.new(w, math.min(ROWS, h - y))
		local a, b = img:ReadPixelsBuffer(at, size), mask:ReadPixelsBuffer(at, size)
		for i = 0, size.X * size.Y * 4 - 4, 4 do buffer.writeu8(a, i + 3, math.min(255, buffer.readu8(b, i) * more)) end
		img:WritePixelsBuffer(at, size, a)
		if not rushing() then task.wait() end
	end
end
-- a phone short of memory can hand us a picture with nothing in it, all white or all black: that is not worn, the plain photograph stays (characters, 2 Jan)
local function hollow(img)
	local ok, r = pcall(function()
		local w, lo, hi = img.Size.X, 255, 0
		local s = math.min(8, w)
		for i = 0, 15 do -- sixteen places: the gaps between the needles are black too
			local b = img:ReadPixelsBuffer(Vector2.new(math.floor((w - s) * (i % 4) / 3), math.floor((w - s) * (i // 4) / 3)), Vector2.new(s, s))
			for j = 0, s * s * 4 - 4, 4 do
				local v = buffer.readu8(b, j + 1)
				lo, hi = math.min(lo, v), math.max(hi, v)
			end
		end
		return lo >= 250 or hi <= 2
	end)
	return ok and r
end
local function surface(set, level, cap) -- one a set and level, made once. false = being made; nil = cannot be
	local key0 = set .. (level or 1)
	if made[key0] ~= nil or dead then return made[key0] end
	if empty[set] then return nil end
	made[key0] = false
	fine = fine or (if phone() then 512 else 1024)
	local tried = fine
	task.spawn(function()
		local imgs = {}
		local ok, r = pcall(function()
			local n, c = math.min(fine, cap or fine, LEVELS[level or 1].size or fine), {}
			for key, k in { ColorMap = "c", NormalMap = "n", RoughnessMap = "r", MetalnessMap = "m" } do
				if IDS[set .. "_" .. k] then
					local img = picture(IDS[set .. "_" .. k], if k == "r" then n / 2 elseif k == "m" then math.max(32, n / 4) else n) -- a quarter: a sheet of mixed things (surf_bits, the kits) needs its metal to stay inside its own cell
					table.insert(imgs, img)
					if k == "c" and hollow(img) then
						empty[set] = true
						Real.empty += 1
						error("empty")
					end
					if k == "c" and IDS[set .. "_a"] and not whole then
						local mask = picture(IDS[set .. "_a"], n)
						local ok2, e2 = pcall(cutOut, img, mask, if (level or 1) > 1 then 1.7 else 1.15) -- a small picture has only parts of leaves in a dot: they count for more, or the crown would thin out with distance
						mask:Destroy()
						if not ok2 then error(e2) end
					end
					c[key] = Content.fromObject(img)
					task.wait()
				end
			end
			return AssetService:CreateSurfaceAppearanceAsync(c)
		end)
		if ok then
			if IDS[set .. "_a"] and not whole and not pcall(function() r.AlphaMode = Enum.AlphaMode.Transparency end) then -- the engine will not have it: whole pictures again, or the gaps between the leaves would be white
				whole = true
				for _, i in imgs do i:Destroy() end
				made[key0] = nil
				return
			end
			made[key0] = { look = r, images = imgs } -- the images must live on: the surface is drawn from them
			Real.sets += 1
		else
			for _, i in imgs do i:Destroy() end
			if empty[set] then
				made[key0] = nil
				return
			end
			if fine > 256 then -- no memory for that much: smaller, and once more
				fine = math.min(fine, tried / 2)
				made[key0] = nil
				return
			end
			dead = true
			warn("[RealSurfaces] meshes keep plain materials: " .. tostring(r))
		end
	end)
	return false
end
-- as far as it is dressed: a thing with a sheet of its own has that picture anyway and needs the finer one only near
-- leaves on a phone: never (front, 2 Jan). 800 of them were after the 350 places a phone has, their pictures are the largest of all, and in Jamie's picture the white scraps lie just where they had been put on. They keep the plain
-- photograph there; what it costs is the fine edge of a leaf right before the eye. A computer, a console: as before
local function reachOf(e) return if e.leaf and (slow() or phone()) then -1 elseif e.own then (if e.leaf and not phone() then 46 else 34) else NEAR end
local function levelFor(e, far)
	if e.big < 1.1 then far += 8 end -- a book, a bottle: its picture is always small on the screen
	local reach = if phone() then 0.7 else 1
	for i, l in LEVELS do if far < l.upTo * reach * (if e.level == i then 1.12 else 1) then return i end end -- a little slack, or it would flicker on the line
	return #LEVELS
end
local function dress(e, level)
	local s = surface(e.row.set, level, e.row.fine)
	if not s then return end
	if e.sa then
		e.sa:Destroy()
		Real.meshes -= 1
	end
	e.level = level
	local sa = s.look:Clone()
	sa.Name = "Real"
	sa.Color = e.paint or (if e.own then e.p.Color else tone(e.p))
	sa.Parent = e.p
	e.sa = sa
	Real.meshes += 1
end
local function undress(e)
	if e.sa then
		e.sa:Destroy()
		e.sa, e.level = nil, nil
		Real.meshes -= 1
	end
end
local function mesh(p, row)
	if p:FindFirstChildWhichIsA("SurfaceAppearance") or p.TextureID ~= "" then return end
	local own = skinOf(p) ~= nil
	-- the plain photograph first: it needs no editable picture, has every size of itself built in, and stays when the finer surface is taken off far away or is refused altogether
	local bare = own and painted(p)
	if own and not bare then pcall(function() p.TextureID = uri(IDS[row.set .. "_c"]) end) end
	local e = { p = p, row = row, big = p.Size.Magnitude, own = own, leaf = IDS[row.set .. "_a"] ~= nil }
	local base = own and under(p) or nil
	if base then
		e.paint, e.tone = base.paint, base.tone
		wear(e)
	end
	if e.big < SMALL_MESH then return end
	table.insert(meshes, e)
	p:GetPropertyChangedSignal("Color"):Connect(function()
		if e.paint then
			if not repainted(e) then return end -- that was us
			wear(e)
		end
		if e.sa then e.sa.Color = e.paint or (if e.own then p.Color else tone(p)) end
	end)
	p:GetPropertyChangedSignal("Material"):Connect(function()
		undress(e)
		e.row = rowOf(p)
	end)
end
local function skipped(d)
	local q = d
	while q and q.Parent ~= workspace do q = q.Parent end
	return q == nil or (SKIP[q.Name] == true and d:GetAttribute("Skin") == nil) or q:FindFirstChildOfClass("Humanoid") ~= nil
end
function Real.take(d) -- true when it was something for us
	if seen[d] or not d:IsA("BasePart") then return false end
	seen[d] = true
	local row = rowOf(d)
	if not row then return false end
	if d:IsA("MeshPart") then mesh(d, row) elseif d:IsA("WedgePart") then wedge(d, row) elseif d:IsA("Part") and d.Shape == Enum.PartType.Block and not d:FindFirstChildWhichIsA("SpecialMesh") then block(d, row) end
	return true
end
local toldAt, toldN = -999, 0
local function report() -- how many go without a picture of their own just now: in the log, at most once in half a minute and only when it has changed (old PM, 2 Jan)
	local n = #waiting
	if n == toldN or os.clock() - toldAt < 30 then return end
	toldAt, toldN = os.clock(), n
	print(`[RealSurfaces] {n} pieces of ground wait for a picture (they wear its colour), {Real.faces} of {FACES} faces and {Real.meshes} of {MESHES} finer surfaces in use, {Real.empty} came empty{if dead then ", finer surfaces refused here" else ""}`)
end
local cursor = 1
local twoHouses = false
function Real.move(on) -- a shop is being changed for a dearer one (client/ShopBuild, client/Story; day, 2 Jan): for ten seconds both stand, and the new one must not find all the places taken by the old: what comes too late stays bare for good. All is put on at once, the picture holds still anyway
	on = on == true
	if on ~= twoHouses then
		twoHouses = on
		local k = if on then 2 else 0.5
		FACES, MESHES = FACES * k, MESHES * k
	end
	rush = on
end
function Real.hurry(on) rush = on == true end -- behind the loading screen (client/Loading): nobody sees a slow frame, so everything is put on at once
function Real.left() -- how many things in sight still wait for their picture. 0 = nothing will change any more where the eye is
	local n = math.max(0, #queue - head + 1)
	if dead or Real.meshes >= MESHES or not Real.eye then return n end
	for _, e in meshes do
		if not e.sa and e.row and not empty[e.row.set] and e.p.Parent and (e.p.CFrame.Position - Real.eye).Magnitude - e.big / 2 < math.min(NEAR, reachOf(e)) - 2 then n += 1 end
	end
	return n
end
function Real.step(eye, budget) -- a little work a frame
	Real.eye = eye
	sweep(if rush then 400 else 40)
	local from = os.clock()
	if rush then budget = 1200 end
	local n = 0
	while head <= #queue and n < budget do
		local d = queue[head]
		queue[head] = false
		head += 1
		if d and d.Parent and not skipped(d) and Real.take(d) then n += 1 end
		if rush and os.clock() - from > 0.02 then break end
	end
	if head > #queue and #queue > 0 then table.clear(queue) head = 1 end
	report()
	if #waiting > 0 and #queue == 0 and Real.faces < FACES * 0.95 then -- room again: those nearest to the eye first
		table.sort(waiting, function(a, b) return (a.CFrame.Position - eye).Magnitude < (b.CFrame.Position - eye).Magnitude end)
		local room = FACES - Real.faces
		for _ = 1, math.min(room, #waiting) do
			local d = table.remove(waiting, 1)
			if d.Parent then
				seen[d] = nil
				table.insert(queue, d)
			end
		end
	end
	for i = 1, math.min(#meshes, if rush then 2000 else 60) do
		if i > 60 and os.clock() - from > 0.034 then break end
		if cursor > #meshes then cursor = 1 end
		local e = meshes[cursor]
		if not e then break end
		if not e.p.Parent then
			undress(e)
			meshes[cursor] = meshes[#meshes]
			meshes[#meshes] = nil
		else
			local far = (e.p.CFrame.Position - eye).Magnitude - e.big / 2
			if e.own and far > reachOf(e) then undress(e) -- its own photograph carries on from here, softened properly by the engine
			elseif e.sa and far > FAR then undress(e) elseif e.row and not dead and far < NEAR then
				local want = levelFor(e, math.max(far, 0))
				if e.level ~= want and (e.sa or Real.meshes < MESHES) then dress(e, want) end
			end
			cursor += 1
		end
	end
end
function Real.start()
	if next(IDS) == nil then return end
	if phone() then NEAR, FAR, FACES, MESHES = 34, 46, 3600, 350 end -- 3600 (was 2200): one forest is 1766 faces of ground, and while one cart is changed for the next two forests stand
	workspace.DescendantAdded:Connect(function(d) if d:IsA("BasePart") then table.insert(queue, d) end end)
	for _, d in workspace:GetDescendants() do if d:IsA("BasePart") then table.insert(queue, d) end end
	local cam0 = workspace.CurrentCamera
	local eye = if cam0 then cam0.CFrame.Position else Vector3.zero
	local how = {}
	for _, d in queue do how[d] = (d.CFrame.Position - eye).Magnitude - d.Size.Magnitude end
	table.sort(queue, function(a, b) return how[a] < how[b] end) -- what is close is done first
	RunService.Heartbeat:Connect(function()
		local cam = workspace.CurrentCamera
		if cam then Real.step(cam.CFrame.Position, 12) end
	end)
end
Real.force = surface -- tests
function Real.fine() return fine end
function Real.count() return { faces = Real.faces, waiting = #waiting, meshes = Real.meshes, empty = Real.empty } end
function Real.room(n) FACES = n end -- tests
return Real
