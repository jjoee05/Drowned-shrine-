--!nonstrict
-- THE WAND ITSELF, TURNING, inside a panel: WandTurn(parent, x, y, w, h, wand, z) → { frame, step(dt), real = bool }. Owner: hands.
-- A small window on the real model. The wand stands still and the eye goes round it: nothing has to be moved part by part. Without the model (or before it has come) the drawn one is there.
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Theme = require("./Theme")
local Draw = require("./Draw")
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
return function(parent, x, y, w, h, wand, z)
	local f = Theme.box(parent, x, y, w, h, { z = z or 2, name = "Turn" })
	local t = { frame = f, real = false, a = 0.5 }
	local drawn = Theme.box(f, 0, 0, w, h, { z = 1 })
	Draw.wand(drawn, w / 2, h / 2, math.min(w, h) * 0.95, wand, { thick = h * 0.1, rot = -58, z = 2, glow = false })
	local cam, mid, long
	function t.step(dt)
		if not cam then return end
		t.a += dt * 0.55
		-- the wand's own length lies along Z, tip at -Z. The eye goes round that axis, and the picture is turned so that the wand leans with its tip up
		cam.CFrame = CF(mid) * A(0, 0, t.a) * CF(0, long * 1.75, 0) * A(-math.pi / 2, 0, 0) * A(0, 0, math.rad(28))
	end
	pcall(function()
		local Items, Rig = require(Shared.Items), require(Shared.Rig)
		local plain = Items.wandModel(wand)
		local name = if Rig.exists(plain .. "_fine") then plain .. "_fine" else plain
		local meshes = RS:FindFirstChild("Meshes")
		if not Rig.exists(name) or not meshes or not meshes:GetAttribute("Ready") then return end
		local colors, core = {}, Items.materials[wand.core]
		if core and wand.core ~= "none" then colors.core = core.color end
		local vf = Theme.new("ViewportFrame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Ambient = Theme.hex("#8a7464"), LightColor = Theme.hex("#ffe2b8"), LightDirection = V3(-0.5, -1, 0.4), ZIndex = 2 })
		local rig = Rig.new(name, { colors = colors }, vf, meshes)
		rig:solve(CFrame.identity)
		local lo, hi = V3(1, 1, 1) * 1e3, V3(1, 1, 1) * -1e3
		for _, it in rig.items do
			it.part.CFrame = rig.world[it.bone] * it.off
			lo, hi = lo:Min(it.part.CFrame.Position - it.part.Size / 2), hi:Max(it.part.CFrame.Position + it.part.Size / 2)
		end
		mid, long = (lo + hi) / 2, (hi - lo).Z
		local c = Instance.new("Camera")
		c.FieldOfView = 34
		c.Parent = vf
		vf.CurrentCamera = c
		vf.Parent = f
		cam = c
		t.step(0)
		t.real = true
		drawn.Visible = false
	end)
	return t
end
