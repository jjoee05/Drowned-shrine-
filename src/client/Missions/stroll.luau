--!nonstrict
-- A walk to a place one has been before (server/Stroll): its own sky, its moon, and now and then a word. No mission. Owner: nights.
local WM = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").WorldMap)
local V3 = Vector3.new
local MOON = { -- where she stands over each place: as on the nights themselves
	wood = { V3(0.34, 0.5, 1), 17, "#2b3a42", "#b4c8cc" }, bridge = { V3(0.3, 0.46, -1), 20, "#33415f", "#c6d2ea" }, glade = { V3(0.16, 0.42, -0.9), 24, "#38476c", "#d6e0f6" },
	church = { V3(-0.62, 0.52, -1), 19, "#35494f", "#c6dcdc" }, cliffs = { V3(0.3, 0.3, 1), 21, "#4c5d85", "#cdd8ee" }, dragon = { V3(0.42, 0.44, -1), 20, "#4a4a62", "#d3d2e2" },
}
return function(C)
	local place = WM.byArea[C.area or ""]
	local said = pcall(function() -- (the sky of a walk must not depend on words)
		if not place then return end -- where he is, and the way home, as long as he is away (front, 2 Jan: Jamie stood at the oak on the second morning and took it for his own pitch)
		local there, Hud = pcall(function() return require("../Hud") end)
		if not there then return end -- a test without a screen
		local Theme = require("../UI/Theme")
		local at = string.gsub(place.name, "^The ", "the ")
		local how = Theme.device()
		local home = if (require("../ClientState").data.stage or 1) >= 2 then "Walk home" else "Back to the cart"
		Hud.errand({ text = if how == "touch" then `Out for a walk, at {at}. Look about.` elseif how == "gamepad" then `Out for a walk, at {at}. Look about. Home: the signpost, or the up arrow and "Walk home".` else `Out for a walk, at {at}. Look about. Home: the signpost, or M and "Walk home".`,
			button = home, on = function() require(game:GetService("ReplicatedStorage").Shared.Net).send("Stroll", "home") end })
		C:keep(function() Hud.errand(nil) end)
	end)
	if not said then warn("[stroll] nothing says where one is") end
	-- a small warm light on whatever is worth picking up, as on a forage
	local lit, map = {}, nil
	C:every(0.5, function()
		map = map and map.Parent and map or workspace:FindFirstChild(C.area or "")
		for _, a in if map then map:GetChildren() else {} do
			if a.Name == "Find" and not lit[a] then
				local h = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1, CFrame = CFrame.new(a.Position) })
				local _, im = C.Draw.halo(h, Color3.fromHex("#ffb45e"), 4.6, 0.2)
				lit[a] = { h = h, im = im, k = math.random() * 6 }
			end
		end
		for a, l in lit do if not a.Parent then l.h:Destroy() lit[a] = nil end end
	end)
	C:frame(function(_, t) for _, l in lit do if l.im then l.im.ImageTransparency = 0.24 + 0.2 * math.sin(t * 2.1 + l.k) end end end)
	local m = place and MOON[place.id]
	if not m then return end -- the oak keeps its dusk
	local above = require("./_nightsky")(C, { moon = m[1], size = m[2], clouds = 6, tint = m[3], lit = m[4] })
	if place.id == "cliffs" then -- her road on the sea
		-- the fires we lit go on burning, one above the other, unless the bird went home in a jar
		local pits, V = {}, require("../ClientState").data
		if ((V.flags or {}).allies or {}).phoenix ~= "wronged" then
			C:every(1, function()
				local f = workspace:FindFirstChild("Actors")
				for _, a in f and f:GetChildren() or {} do
					if string.match(a.Name, "^beacon%d$") and not pits[a] and a:IsA("BasePart") then
						local q = { at = a.Position, seed = #a.Name + a.Position.X, t = 0 }
						q.p = C:part({ Size = V3(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(a.Position + V3(0, 2.4, 0)) })
						q.l = Instance.new("PointLight")
						q.l.Color, q.l.Range, q.l.Brightness, q.l.Shadows = Color3.fromRGB(255, 138, 60), 34, 2.4, false
						q.l.Parent = q.p
						pits[a] = q
					end
				end
			end)
			C:frame(function(_, t)
				local eye = C:eye()
				for _, q in pits do
					q.l.Brightness = 2.4 * (0.85 + 0.15 * math.sin(t * 11 + q.seed) * math.sin(t * 6.1 + q.seed))
					if t > q.t then
						local far = (eye - q.at).Magnitude > 90
						q.t = t + (if far then 1.6 else 0.7)
						C:fx("fire", CFrame.new(q.at + V3(0, 0.7, 0)), { size = if far then 2.6 else 1.6, time = if far then 1.7 else 0.8 })
					end
				end
			end)
		end
		local shine, shore = require("./_moonwater")(C), nil
		C:frame(function(_, t)
			if not shore then
				local map = workspace:FindFirstChild("Area_cliffs", true)
				local mk = map and map:FindFirstChild("Markers")
				local a = mk and mk:FindFirstChild("Arrive1")
				if not a then return end
				shore = a.Position * V3(1, 0, 1) + V3(0, 0.9, 19)
			end
			shine(t, true, above.dir, shore.Y, function(at) return at.Z > shore.Z end, true)
		end)
	end
end
