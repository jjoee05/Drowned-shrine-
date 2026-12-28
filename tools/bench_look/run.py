#!/usr/bin/env python3
"""One look at our surfaces in the real Roblox. Owner: bench. Runs only in .github/workflows/bench_look.yml. Jamie said yes to a test upload on 28 Dec.
Uploads the surf_ pictures and one small private model, and asks the engine questions. It never saves, publishes or changes the game."""
import json, os, subprocess, sys, time
src = open("deploy/deploy.py").read().rsplit('\n{"setup"', 1)[0]
exec(src)
del publish, setup, assets
if "ask" in open("tools/bench_look/go.txt").read(): # a question for the engine, nothing uploaded
    import re
    src2 = open("tools/bench_look/ask.luau").read(); os.makedirs("deploy/engine_tests", exist_ok=True); open("deploy/engine_tests/zz_ask.luau", "w").write(src2); test("zz_ask"); sys.exit()
if "faults" in open("tools/bench_look/go.txt").read(): test("9_faults"); sys.exit() # only read the black box
def ask(script):
    t = call("POST", f"/cloud/v2/universes/{state['universeId']}/places/{state['placeId']}/versions/{state['version']}/luau-execution-session-tasks", {"script": script, "timeout": "120s"})
    for i in range(50):
        time.sleep(4); r = soft("GET", "/cloud/v2/" + t["path"])
        if r and r.get("state") in ("COMPLETE", "FAILED", "CANCELLED"): break
    if r.get("state") != "COMPLETE": print("ENGINE", r.get("state"), json.dumps(r.get("error"))); return None
    return (r.get("output") or {}).get("results")
done = json.load(open("tools/bench_look/images.json")) if os.path.exists("tools/bench_look/images.json") else {}
for f in sorted(os.listdir("assets/surfaces")):
    n = f[:-4]
    if f.startswith("surf_") and n not in done:
        i = upload("assets/surfaces/" + f, "Image", "image/png", n)
        if i: done[n] = i
json.dump(done, open("images.json", "w")); print("IMAGES", json.dumps(done))
keys = sorted({e["k"] for e in json.load(open("tools/bench_look/scene.json"))})
packs = [v["id"] for k, v in state["packs"].items() if k.startswith("bench")]
res = ask("""local want, out = {}, {}
for _, k in game:GetService("HttpService"):JSONDecode([==[%s]==]) do want[k] = true end
for _, id in { %s } do
	local ok, m = pcall(function() return game:GetService("InsertService"):LoadAsset(id) end)
	if ok then for _, d in m:GetDescendants() do
		local k = d:IsA("MeshPart") and string.match(d.Name, "^([%%w_]+__[%%w_]+)")
		if k and want[k] then local s = d.MeshSize out[k] = { id = d.MeshId, x = s.X, y = s.Y, z = s.Z } end
	end end
end
return game:GetService("HttpService"):JSONEncode(out)""" % (json.dumps(keys), ", ".join(map(str, packs))))
mesh = json.loads(res[0]); json.dump(mesh, open("meshes.json", "w")); print("MESHES", len(mesh), "of", len(keys), [k for k in keys if k not in mesh])
# can the running game make a surface from uploaded pictures, without the Mesh / Image switch?
print("URI", ask("""local out = {}
local ok, r = pcall(function() return game:GetService("AssetService"):CreateSurfaceAppearanceAsync({ ColorMap = Content.fromUri("rbxassetid://%d"), NormalMap = Content.fromUri("rbxassetid://%d"), RoughnessMap = Content.fromUri("rbxassetid://%d") }) end)
return tostring(ok), tostring(r)""" % (done["surf_wood_c"], done["surf_wood_n"], done["surf_wood_r"])))
print(subprocess.run(["../bin/lune", "run", "tools/bench_look/pack", "images.json", "meshes.json", "look.rbxm"], capture_output=True, text=True))
i = upload("look.rbxm", "Model", "model/x-rbxm", "BenchLook"); print("MODEL", i)
if i: print("LOAD", ask("""local m = game:GetService("InsertService"):LoadAsset(%d)
local n, sa = 0, 0
for _, d in m:GetDescendants() do if d:IsA("MeshPart") then n += 1 elseif d:IsA("SurfaceAppearance") then sa += 1 end end
local s = m:FindFirstChild("Surfaces", true).wood
local ok, e = pcall(function() local c = s:Clone() c.Color = Color3.new(1, .5, .2) c.Parent = Instance.new("MeshPart", workspace) return c.ColorMap end)
return n, sa, tostring(ok), tostring(e)""" % i))
