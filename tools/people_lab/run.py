"""Does Roblox take our new people? A private test upload and questions to the engine. Never saves, publishes or changes the game. Owner: people."""
# DO NOT RUN while the account is moderated (see talk/00_RULES_FROM_JAMIE.md, 28 Dec)
import json, os, sys, time
src = open("deploy/deploy.py").read().rsplit('\n{"setup"', 1)[0]; exec(src)
del publish, setup, assets
def ask(script):
    t = soft("POST", f"/cloud/v2/universes/{state['universeId']}/places/{state['placeId']}/versions/{state['version']}/luau-execution-session-tasks", {"script": script, "timeout": "200s"})
    if not t: return None
    for i in range(60):
        time.sleep(4); r = soft("GET", "/cloud/v2/" + t["path"])
        if r and r.get("state") in ("COMPLETE", "FAILED", "CANCELLED"): break
    print("ENGINE", r.get("state"), json.dumps(r.get("error") or "")[:400]); return (r.get("output") or {}).get("results")
i = upload("tools/people_lab/gent.glb", "Model", "model/gltf-binary", "PersonTest"); print("MODEL", i)
if i:
    time.sleep(15)
    print("PERSON", ask("""local m = game:GetService("InsertService"):LoadAsset(%d) local out, bones = {}, 0
for _, d in m:GetDescendants() do
	if d:IsA("MeshPart") then local s = d:FindFirstChildOfClass("SurfaceAppearance") table.insert(out, string.format("%%s size %%.2f %%.2f %%.2f skinned %%s surface %%s alpha %%s", d.Name, d.Size.X, d.Size.Y, d.Size.Z, tostring((d :: any).HasSkinnedMesh), tostring(s ~= nil), s and tostring(s.AlphaMode) or "-"))
	elseif d:IsA("Bone") then bones += 1 end
end
local b = m:FindFirstChild("Jaw", true)
table.insert(out, "bones " .. bones .. " jaw " .. tostring(b and b.WorldPosition))
return table.concat(out, " | ")""" % i))
    print("ALPHA", ask("""local A, out = game:GetService("AssetService"), {}
local function try(n, f) local ok, e = pcall(f) table.insert(out, n .. ": " .. (ok and "yes " or "NO ") .. tostring(e)) end
local img = A:CreateEditableImage({ Size = Vector2.new(64, 64) })
local sa
try("made", function() sa = A:CreateSurfaceAppearanceAsync({ ColorMap = Content.fromObject(img) }) return sa.AlphaMode end)
try("set transparency", function() sa.AlphaMode = Enum.AlphaMode.Transparency return sa.AlphaMode end)
local m = game:GetService("InsertService"):LoadAsset(%d) local old for _, d in m:GetDescendants() do if d:IsA("SurfaceAppearance") and d.AlphaMode == Enum.AlphaMode.Transparency then old = d end end
try("imported one is see-through", function() return old and old.Parent.Name end)
local p = m:FindFirstChildWhichIsA("MeshPart", true)
try("TextureContent", function() p.TextureContent = Content.fromObject(img) end)
try("TextureID", function() p.TextureID = "rbxassetid://112845875085157" end)
try("bone turns", function() local b = m:FindFirstChild("Jaw", true) b.Transform = CFrame.Angles(0.2, 0, 0) return b.TransformedWorldCFrame.Position end)
return table.concat(out, " | ")""" % i))
