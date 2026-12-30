--!nocheck
-- lune run world/build [Name]  → build/maps/<Name>.rbxm (+ .json dump for the viewer)
local fs, process, serde, roblox = require("@lune/fs"), require("@lune/process"), require("@lune/serde"), require("@lune/roblox")
local Kit = require("./lib/Kit")
local only = process.args[1]
if not fs.isDir("build/maps") then fs.writeDir("build/maps") end
local bad = 0
local function n(v) return math.round(v * 1000) / 1000 end
for _, f in fs.readDir("world") do
	local name = string.match(f, "^(%a[%w_]*)%.luau$")
	if name and name ~= "build" and (not only or only == name) then
		local ok, model = pcall(function() return require("./" .. name)(Kit) end)
		if not ok then
			print("FAILED " .. name .. ": " .. tostring(model))
			bad += 1
			continue
		end
		model.Name = name
		fs.writeFile("build/maps/" .. name .. ".rbxm", roblox.serializeModel({ model }))
		local parts, lights, marks, nl = {}, {}, {}, 0
		local whole = false -- one surface lies over the land: the wedges under it are not drawn in the game either (server/Meshes), only stood on: u = true
		for _, d in model:GetChildren() do if string.sub(d.Name, 1, 10) == "Prop_land_" then whole = true end end
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				local c = { d.CFrame:GetComponents() }
				for i, v in c do c[i] = n(v) end
				if d.Parent and d.Parent.Name == "Markers" then table.insert(marks, { name = d.Name, cf = c })
				else
					local shape = d.ClassName == "Part" and d.Shape.Name or d.ClassName
					if d:FindFirstChildOfClass("SpecialMesh") then shape = "Ball" elseif d:FindFirstChildOfClass("CylinderMesh") then shape = "Upright" end
					if d.Transparency < 1 or d:FindFirstChildOfClass("SurfaceGui") then
						local tl = d:FindFirstChildOfClass("SurfaceGui")
						local txt = tl and tl:FindFirstChildOfClass("TextLabel")
						table.insert(parts, { s = shape, z = { n(d.Size.X), n(d.Size.Y), n(d.Size.Z) }, c = c, k = d.Color:ToHex(), m = d.Material.Name, t = n(d.Transparency), r = n(d.Reflectance), e = d:GetAttribute("Mesh"), q = d:GetAttribute("Skin"), x = txt and txt.Text, sh = d.CastShadow, u = if whole and d:GetAttribute("Under") then true else nil })
					end
					for _, l in d:GetChildren() do
						if l:IsA("Light") then
							nl += 1
							table.insert(lights, { p = { c[1], c[2], c[3] }, d = { -c[6], -c[9], -c[12] }, k = l.Color:ToHex(), b = l.Brightness, r = l.Range, kind = l.ClassName, a = l:IsA("PointLight") and 0 or l.Angle, sh = l.Shadows, pl = l:GetAttribute("Planned"), n = l.Parent.Name, dm = l:GetAttribute("Dimmed"), wx = l:GetAttribute("Wax"), an = l:IsA("SpotLight") and l.Angle or nil })
						end
					end
				end
			end
		end
		fs.writeFile("build/maps/" .. name .. ".json", serde.encode("json", { name = name, parts = parts, lights = lights, markers = marks }))
		print(string.format("%-16s parts %5d  lights %3d  markers %3d", name, #parts, nl, #marks))
	end
end
process.exit(bad > 0 and 1 or 0)
