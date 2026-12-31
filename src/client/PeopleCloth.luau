--!nonstrict
-- The weave on people's clothes: tweed, felt, linen, knitting and leather, laid over the colours painted on the shape itself (people/plain.py). Owner: people chat.
-- A SurfaceAppearance does not tint its picture by a mesh's painted corners, but in Overlay it lets them show wherever the picture is clear. So the picture is made black and as clear as the weave is pale:
-- what shows is the painted colour, darkened thread by thread. Depth and shine come with it. The pictures hold cloth and nothing else; refused, or no memory = the clothes stay as they were.
--   PeopleCloth.dress(part, "Tweed")      once a piece; the picture that suits the distance is chosen while it is worn (editable pictures have no small sizes of their own)
local AssetService = game:GetService("AssetService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local RS = game:GetService("ReplicatedStorage")
local IDS = require(RS:WaitForChild("Shared").gen.AssetIds).textures or {}
local Cloth = { worn = 0 }
local KIND = { Tweed = "cloth_tweed", Felt = "cloth_felt", Linen = "cloth_linen", Straw = "cloth_linen", Knit = "cloth_knit", Leather = "room_s_hide", Hair = "cloth_hair", Skin = "cloth_grain" } -- hair: strands thrown by dice (tools/hair_bake.py), laid along every lock by tools/folk_hairlay.py
Cloth.base = { Tweed = "Fabric", Felt = "Fabric", Linen = "Fabric", Straw = "Fabric", Knit = "Fabric", Leather = "Leather", Metal = "Metal" } -- the plain material underneath
local LEVELS = { { upTo = 9, size = 512 }, { upTo = 20, size = 256 }, { upTo = 45, size = 128 }, { upTo = math.huge, size = 0 } } -- 0 = too far to see a thread
local DEEP = { Hair = 1.15, Skin = 1, Knit = 1.1, Leather = 0.8 }
local made, list, dead, running = {}, {}, false, false
local most = 512 -- the largest sheet this machine has room for: halved when it says no, and only below 128 are the clothes left plain
local function phone() return UserInputService.TouchEnabled and not GuiService:IsTenFootInterface() end
local function shrink(img, n)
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
-- grey weave -> black, clear where the thread is pale. Changed in place: four bytes a pixel, red green blue alpha
function Cloth.veil(buf, pixels, deep)
	for i = 0, pixels * 4 - 4, 4 do
		local dark = (1 - buffer.readu8(buf, i) / 230) * (deep or 1)
		buffer.writeu32(buf, i, bit32.lshift(math.floor(math.clamp(dark, 0, 0.85) * 255 + 0.5), 24))
	end
	return buf
end
local function look(kind, size)
	local key = kind .. size
	if made[key] ~= nil or dead then return made[key] end
	made[key] = false
	task.spawn(function()
		local imgs = {}
		local ok, r = pcall(function()
			local c = {}
			for prop, k in { ColorMap = "c", NormalMap = "n", RoughnessMap = "r" } do
				local id = IDS[KIND[kind] .. "_" .. k]
				if not id then return nil end -- this one cloth has not gone up: the others are laid all the same (one missing sheet used to undress everybody)
				local n = if k == "r" then math.min(256, size) else size
				local img = shrink(AssetService:CreateEditableImageAsync(Content.fromUri("rbxassetid://" .. string.format("%.0f", id))), n)
				table.insert(imgs, img)
				if k == "c" then img:WritePixelsBuffer(Vector2.zero, img.Size, Cloth.veil(img:ReadPixelsBuffer(Vector2.zero, img.Size), img.Size.X * img.Size.Y, DEEP[kind])) end
				c[prop] = Content.fromObject(img)
				task.wait()
			end
			return AssetService:CreateSurfaceAppearanceAsync(c)
		end)
		if ok and not r then
			for _, i in imgs do i:Destroy() end
		elseif ok then
			pcall(function() r.AlphaMode = Enum.AlphaMode.Overlay end)
			made[key] = { look = r, images = imgs } -- the images must live on: the surface is drawn from them
		else
			for _, i in imgs do i:Destroy() end
			most = math.min(most, size / 2)
			dead = most < 128
			warn("[PeopleCloth] no room for a sheet of " .. size .. (if dead then ", clothes keep plain cloth: " else ", the next smaller one: ") .. tostring(r))
		end
	end)
	return false
end
function Cloth.level(far, now)
	local reach = if phone() then 0.6 else 1
	for i, l in LEVELS do if far < l.upTo * reach * (if now == i then 1.12 else 1) then return i end end
	return #LEVELS
end
local function step()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local eye = cam.CFrame.Position
	for i = #list, 1, -1 do
		local e = list[i]
		if e.part.Parent == nil then
			if os.clock() - e.t > 30 then table.remove(list, i) end
			continue
		end
		e.t = os.clock()
		local far = (e.part.Position - eye).Magnitude
		local lv = Cloth.level(far, e.level)
		if lv ~= e.level then
			local size = math.min(LEVELS[lv].size, most)
			local s = if size > 0 then look(e.kind, size) else nil
			if size == 0 or s then
				if e.sa then
					e.sa:Destroy()
					Cloth.worn -= 1
				end
				e.sa, e.level = nil, lv
				if s then
					e.sa = s.look:Clone()
					e.sa.Name = "Weave"
					e.sa.Parent = e.part
					Cloth.worn += 1
				end
			end
		end
	end
end
function Cloth.dress(part, kind)
	if not KIND[kind] or dead then return end
	table.insert(list, { part = part, kind = kind, t = os.clock() })
	if running then return end
	running = true
	task.spawn(function()
		while not dead do
			step()
			task.wait(0.2)
		end
	end)
end
return Cloth
