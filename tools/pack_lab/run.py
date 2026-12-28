"""Can texture packs be baked without Studio? Uploads one small model of test squares and asks the engine. Never saves, publishes or changes the game. Owner: inside."""
import json, subprocess, sys, time, urllib.request
src = open("deploy/deploy.py").read().rsplit('\n{"setup"', 1)[0]; exec(src)
del publish, setup, assets
def ask(script):
    t = soft("POST", f"/cloud/v2/universes/{state['universeId']}/places/{state['placeId']}/versions/{state['version']}/luau-execution-session-tasks", {"script": script, "timeout": "200s"})
    if not t: return None
    for i in range(60):
        time.sleep(4); r = soft("GET", "/cloud/v2/" + t["path"])
        if r and r.get("state") in ("COMPLETE", "FAILED", "CANCELLED"): break
    print("ENGINE", r.get("state"), json.dumps(r.get("error") or r.get("output"))[:1500]); return (r.get("output") or {}).get("results")
def fetch(id, to):
    r = soft("GET", f"/asset-delivery-api/v1/assetId/{id}")
    print("DELIVERY", id, json.dumps(r)[:400])
    if r and r.get("location"):
        import gzip
        b = urllib.request.urlopen(r["location"], timeout=60).read(); b = gzip.decompress(b) if b[:2] == b"\x1f\x8b" else b
        open(to, "wb").write(b); print("got", to, len(b), b[:16]); print(subprocess.run(["../bin/lune", "run", "tools/pack_lab/read", to], capture_output=True, text=True))
subprocess.run([sys.executable, "tools/pack_lab/glb.py", "squares.glb"], check=True)
g = upload("squares.glb", "Model", "model/gltf-binary", "SurfaceSquares"); print("GLB MODEL", g)
if g:
    time.sleep(20); fetch(g, "squares.rbxm")
    ask("""local m = game:GetService("InsertService"):LoadAsset(%d) local out = {} for _, d in m:GetDescendants() do table.insert(out, d.ClassName .. ":" .. d.Name) end return table.concat(out, " ")""" % g)
T = state["textures"]
r = ask("""local A = game:GetService("AssetService")
local function img(id) return Content.fromObject(A:CreateEditableImageAsync(Content.fromUri("rbxassetid://" .. id))) end
local ok, sa = pcall(function() return A:CreateSurfaceAppearanceAsync({ ColorMap = img(%d), NormalMap = img(%d), RoughnessMap = img(%d) }) end)
if not ok then return "surface: " .. tostring(sa) end
local m = Instance.new("Model") m.Name = "Baked" sa.Name = "wood" sa.Parent = m
local ok2, a, b = pcall(function() return A:CreateAssetAsync(m, Enum.AssetType.Model, { CreatorId = %s, CreatorType = Enum.AssetCreatorType.User, Name = "Baked surface", Description = "The Crooked Wand" }) end)
return "surface ok", tostring(ok2), tostring(a), tostring(b)""" % (T["wood_c"]["id"], T["wood_n"]["id"], T["wood_r"]["id"], state["userId"]))
if r and len(r) > 3 and str(r[3]).isdigit(): fetch(int(r[3]), "baked.rbxm")
