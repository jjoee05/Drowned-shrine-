--!nonstrict
-- PUDDLES THAT REFLECT. Owner: old PM chat. Jamie, 28 Dec: "Roblox definitely has reflections I've seen them, find out how and add them."
-- How: Roblox's own shine only shows the sky and the lamps. A part made of Glass with Transparency above 1 and a Highlight inside it (fill and outline both
-- invisible) is drawn through the glass pass, which shows the real scene bent in it: the trick the "screen space reflection puddle" tutorials use.
-- Every part named "Puddle" in the world gets it, on this player's screen only. Turn the lot off with Puddles.on(false) if a device struggles.
local Puddles = {}
local done = {}
local enabled = true
local wetTex = nil -- the ground round standing water is wet too: darker, with a soft edge (assets/images/fx_blob.png). It also hides the hard rim of the mirror
local function wet(p)
	if not wetTex then return nil end
	local s = math.max(p.Size.Y, p.Size.Z) -- a disc lying down: its width is Y and Z
	local w = Instance.new("Part")
	w.Name, w.Size, w.CFrame = "WetGround", Vector3.new(s * 1.7, 0.02, s * 1.7), CFrame.new(p.CFrame.Position - Vector3.new(0, 0.012, 0))
	w.Anchored, w.CanCollide, w.CanQuery, w.CanTouch, w.CastShadow, w.Transparency = true, false, false, false, false, 1
	local e = Instance.new("Decal")
	e.Face, e.Texture, e.Transparency = Enum.NormalId.Top, wetTex, 0.5
	e.Parent = w
	w.Parent = p
	return w
end
local function dress(p)
	if done[p] or not p:IsA("BasePart") or p.Name ~= "Puddle" then return end
	done[p] = { trans = p.Transparency, refl = p.Reflectance }
	pcall(wet, p)
	local ok = pcall(function()
		p.Material = Enum.Material.Glass
		p.Transparency = 3
		p.Reflectance = 0.25
		p.CastShadow = false
		local h = Instance.new("Highlight")
		h.Name = "Mirror"
		h.FillTransparency, h.OutlineTransparency = 1, 1
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Adornee = p
		h.Parent = p
	end)
	if not ok then done[p] = nil end
end
function Puddles.on(yes)
	enabled = yes
	for p, was in done do
		if p.Parent then
			p.Transparency = yes and 3 or was.trans
			local h = p:FindFirstChild("Mirror")
			if h then h.Enabled = yes end
		end
	end
end
function Puddles.count() local n = 0 for _ in done do n += 1 end return n end
function Puddles.start()
	pcall(function()
		local id = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").gen.AssetIds).images.fx_blob
		if id then wetTex = "rbxassetid://" .. string.format("%.0f", id) end
	end)
	for _, d in workspace:GetDescendants() do dress(d) end
	workspace.DescendantAdded:Connect(function(d)
		if d.Name == "Puddle" then task.defer(dress, d) end
	end)
	workspace.DescendantRemoving:Connect(function(d) done[d] = nil end)
end
return Puddles
