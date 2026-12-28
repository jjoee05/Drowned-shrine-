-- Are uploaded meshes mirrored or inside out in the engine? Compare the real vertices with ours. Owner: old PM chat
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local AssetService = game:GetService("AssetService")
local boot = SSS:FindFirstChild("Server", true) or SSS:FindFirstChildWhichIsA("Script", true)
local Meshes = require(boot.Meshes)
Meshes.init()
Meshes.wait(90)
local folder = RS.Meshes
-- name, our skew (mean vertex minus box centre, as a fraction of size) in x y z, our signed volume / box
local want = { { "shop_counter_corner__body", -0.193, -0.236, 0.136 }, { "front_base__stone1", 0.305, 0.023, -0.108 }, { "customer__robe_belt_slim", 0.156, 0.075, -0.137 }, { "cat__lidR", 0.104, 0.0, 0.173 } }
for _, w in want do
	local d = folder:FindFirstChild(w[1])
	if not d then print("missing", w[1]) continue end
	local ok, em = pcall(function() return AssetService:CreateEditableMeshAsync(Content.fromUri(d.MeshId)) end)
	if not ok then print("no editable mesh", w[1], em) continue end
	local vs = em:GetVertices()
	local mn, mx, sum = Vector3.new(1e9, 1e9, 1e9), Vector3.new(-1e9, -1e9, -1e9), Vector3.zero
	local pos = {}
	for _, v in vs do
		local p = em:GetPosition(v)
		pos[v] = p
		mn, mx, sum = mn:Min(p), mx:Max(p), sum + p
	end
	local c, s = (mn + mx) / 2, (mx - mn)
	local sk = (sum / #vs - c) / s
	local vol, agree, faces = 0, 0, em:GetFaces()
	for _, f in faces do
		local fv = em:GetFaceVertices(f)
		local a, b, cc = pos[fv[1]] - c, pos[fv[2]] - c, pos[fv[3]] - c
		vol += a:Dot(b:Cross(cc)) / 6
	end
	print(w[1], "verts", #vs, "faces", #faces)
	print(string.format("   ours   skew %.3f %.3f %.3f", w[2], w[3], w[4]))
	print(string.format("   engine skew %.3f %.3f %.3f   signed volume/box %.2f  (negative = inside out)  part size %s mesh size %s", sk.X, sk.Y, sk.Z, vol / (s.X * s.Y * s.Z), tostring(d.Size), tostring(s)))
end
return 0
