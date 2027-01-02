--!nonstrict
-- The moon on water: soft gleams that swell on a ripple's shoulder, run together in the middle of her road and break up at its edges; a few hard sparks on top. Owner: nights.
--   local water = require("./_moonwater")(C)
--   water(t, on, dir to the moon, height of the water, function(point) → is there water here, open)      every frame;  open = true on the sea: her road runs out to the horizon
local RS = game:GetService("ReplicatedStorage")
local Ids = require(RS:WaitForChild("Shared").gen.AssetIds)
local V3, CF = Vector3.new, CFrame.new
local UP = Vector3.yAxis
local sin, cos, min, max, abs, clamp, pi = math.sin, math.cos, math.min, math.max, math.abs, math.clamp, math.pi
local function hex(s) return Color3.fromHex(s) end
return function(C)
	local small, rng = C.small, Random.new()
	local FAR = CF(0, -900, 0)
	local glints = nil
	local GLOW = Ids.images and Ids.images.fx_glow
	return function(t, on, moonDir, level, inside, open)
		if not (moonDir and level) or not (on or glints) then return end
		if not glints then
			glints = {}
			for i = 1, if small then 90 else 230 do
				local soft = GLOW and i % 5 ~= 0
				local g = { t0 = -9, life = 0, soft = soft }
				g.p = C:part({ Size = V3(0.1, 0.03, 0.05), Material = Enum.Material.Neon, Color = hex("#fff6e2"), Transparency = 1, CFrame = FAR })
				if soft then
					g.g = Instance.new("BillboardGui")
					g.g.Name, g.g.LightInfluence, g.g.MaxDistance, g.g.Enabled = "fx_glow", 0, if open then 1600 else 300, false
					g.i = Instance.new("ImageLabel")
					g.i.BackgroundTransparency, g.i.Size, g.i.Image = 1, UDim2.fromScale(1, 1), "rbxassetid://" .. string.format("%.0f", GLOW)
					g.i.ImageColor3 = hex(({ "#f4f1ea", "#dfe6fb", "#fff4dc" })[i % 3 + 1])
					g.i.Parent, g.g.Parent = g.g, g.p
				end
				glints[i] = g
			end
		end
		local cam = workspace.CurrentCamera
		if not cam then return end
		local eye = cam.CFrame.Position
		local up_ = eye.Y - level
		local ma, me_ = math.atan2(moonDir.X, moonDir.Z), math.asin(moonDir.Y)
		for _, g in glints do
			local k = (t - g.t0) / max(0.01, g.life)
			if k >= 1 or k < 0 then -- this one has rolled over; another ripple has it now
				g.t0, g.life = t, if g.soft then rng:NextNumber(0.35, 1.3) else rng:NextNumber(0.1, 0.3)
				g.on = false
				local function bell() return (rng:NextNumber() + rng:NextNumber() + rng:NextNumber() - 1.5) / 0.75 end
				for _ = 1, 6 do -- as many tries as it takes to fall on water
					local el, off = me_ * 0.62 + min(0.66, me_ * 1.4) * rng:NextNumber() ^ 1.25, bell() -- a low moon keeps her road narrow and far off
					if open then el = 0.022 + 0.62 * rng:NextNumber() ^ 2.1 end
					local az = ma + (if g.soft then 0.1 else 0.13) * off
					if on and up_ > 0.5 and el > 0.02 then
						local d = up_ / math.tan(el)
						local at = V3(eye.X + sin(az) * d, level + 0.05, eye.Z + cos(az) * d)
						if d < 1500 and inside(at) then
							g.on = true
							if g.soft then
								local w = clamp(d * rng:NextNumber(0.07, 0.24) * (1.25 - 0.7 * abs(off)), 0.8, if open then min(70, 13 + d * 0.035) else 13)
								g.w, g.h = w, clamp(w * rng:NextNumber(0.1, 0.2) * (0.5 + 1.3 * sin(min(el, 1.2))), if open then clamp(d * 0.0045, 0.16, 5) else 0.16, if open then 5 else 2)
								g.b = min(1, rng:NextNumber(0.55, 1.1) * (1.1 - 0.5 * abs(off)))
								g.drift = V3(cos(az), 0, -sin(az)) * rng:NextNumber(-0.7, 0.7)
							else
								g.b = rng:NextNumber(0.6, 1)
								local w = clamp(d * rng:NextNumber(0.0022, 0.006), 0.04, 0.3)
								g.p.Size = V3(w, 0.03, w * 0.45)
							end
							g.at = if g.soft then at + UP * (g.h * 0.5) else at -- it faces the eye: kept clear of the water, or half of it drowns
							g.p.CFrame = CFrame.lookAt(at, V3(eye.X, at.Y, eye.Z))
						end
					end
					if g.on then break end
				end
				if g.soft then g.g.Enabled = g.on end
				k = 0
			end
			if g.soft then
				if g.on then
					local s = sin(k * pi)
					g.i.ImageTransparency = 1 - g.b * s
					g.g.Size = UDim2.fromScale(g.w * (0.65 + 0.35 * s), g.h * (0.55 + 0.45 * s))
					g.p.CFrame = CF(g.at + g.drift * (k - 0.5))
				end
			else g.p.Transparency = if g.on then 1 - g.b * sin(k * pi) else 1 end
		end
	end
end
