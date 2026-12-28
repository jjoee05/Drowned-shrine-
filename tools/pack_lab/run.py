"""Can texture packs be baked without Studio? Uploads one small model of test squares and asks the engine. Never saves, publishes or changes the game. Owner: inside."""
import json, os, subprocess, sys, time, urllib.request
src = open("deploy/deploy.py").read().rsplit('\n{"setup"', 1)[0]; exec(src)
del publish, setup, assets
def ask(script):
    t = soft("POST", f"/cloud/v2/universes/{state['universeId']}/places/{state['placeId']}/versions/{state['version']}/luau-execution-session-tasks", {"script": script, "timeout": "200s"})
    if not t: return None
    for i in range(60):
        time.sleep(4); r = soft("GET", "/cloud/v2/" + t["path"])
        if r and r.get("state") in ("COMPLETE", "FAILED", "CANCELLED"): break
    print("ENGINE", r.get("state"), json.dumps(r.get("error") or r.get("output"))[:300]); return (r.get("output") or {}).get("results")
def fetch(id, to):
    r = soft("GET", f"/asset-delivery-api/v1/assetId/{id}")
    print("DELIVERY", id, json.dumps(r)[:400])
    if r and r.get("location"):
        import gzip
        b = urllib.request.urlopen(r["location"], timeout=60).read(); b = gzip.decompress(b) if b[:2] == b"\x1f\x8b" else b
        open(to, "wb").write(b); print("got", to, len(b), b[:16]); print(subprocess.run(["../bin/lune", "run", "tools/pack_lab/read", to], capture_output=True, text=True))
def read(id, to): # a script may not read TexturePack, but a serialised copy holds it
    r = ask("""local m = game:GetService("InsertService"):LoadAsset(%d)
local ok, b = pcall(function() return game:GetService("SerializationService"):SerializeInstancesAsync(m:GetChildren()) end)
if not ok then return "no", tostring(b) end
return "yes", buffer.tostring(game:GetService("EncodingService"):Base64Encode(b))""" % id)
    if r and r[0] == "yes":
        import base64; open(to, "wb").write(base64.b64decode(r[1])); q = subprocess.run(["../bin/lune", "run", "tools/pack_lab/read", to], capture_output=True, text=True); print("READ", id); print(q.stdout, q.stderr)
# bakes one pack a set: the pictures go in as editable images, the engine makes the surface, and creating the asset bakes it
def bake(sets, pictures):
    out = {}
    for n in sets:
        ids = {k: pictures.get(f"{n}_{c}") for k, c in (("ColorMap", "c"), ("NormalMap", "n"), ("RoughnessMap", "r"), ("MetalnessMap", "m"))}
        maps = ", ".join(f"{k} = img({v})" for k, v in ids.items() if v)
        r = ask("""local A = game:GetService("AssetService")
local function img(id) return Content.fromObject(A:CreateEditableImageAsync(Content.fromUri("rbxassetid://" .. id))) end
local sa = A:CreateSurfaceAppearanceAsync({ %s })
local m = Instance.new("Model") m.Name = "Baked" sa.Name = "%s" sa.Parent = m
local res, id = A:CreateAssetAsync(m, Enum.AssetType.Model, { CreatorId = %s, CreatorType = Enum.AssetCreatorType.User, Name = "Surface %s", Description = "The Crooked Wand" })
if res ~= Enum.CreateAssetResult.Success then return "no", tostring(res) end
task.wait(3)
local b = game:GetService("SerializationService"):SerializeInstancesAsync(game:GetService("InsertService"):LoadAsset(id):GetChildren())
return "yes", buffer.tostring(game:GetService("EncodingService"):Base64Encode(b))""" % (maps, n, state["userId"], n))
        if not r or r[0] != "yes": print("FAILED", n, r); continue
        import base64, re; open("b.rbxm", "wb").write(base64.b64decode(r[1]))
        q = subprocess.run(["../bin/lune", "run", "tools/pack_lab/read", "b.rbxm"], capture_output=True, text=True).stdout
        m = re.search(r"pack rbxassetid://(\d+)", q)
        if m: out[n] = int(m.group(1))
        else: print("NO PACK", n, q)
    return out
T = {k: v["id"] for k, v in state["textures"].items()}
packs = json.load(open("tools/texture_packs.json"))
if open("tools/pack_lab/go.txt").read().startswith("bake"):
    packs = bake(sorted({k[:-2] for k in T}), T); print("PACKS", json.dumps(packs))
elif open("tools/pack_lab/go.txt").read().startswith("live"): # what may a running game build out of the pictures?
    r = ask("""local A, out = game:GetService("AssetService"), {}
local function try(n, f) local ok, e = pcall(f) table.insert(out, n .. ": " .. (ok and "yes " or "NO ") .. tostring(e)) return ok and e end
local t = os.clock()
local img = {} for k, id in { c = %d, n = %d, r = %d } do img[k] = try("image " .. k, function() return A:CreateEditableImageAsync(Content.fromUri("rbxassetid://" .. id)) end) end
table.insert(out, "ms " .. math.round((os.clock() - t) * 1000) .. " size " .. tostring(img.c and img.c.Size))
local v = game:GetService("MaterialService").CW_Wood:Clone()
try("variant color object", function() (v :: any).ColorMapContent = Content.fromObject(img.c) end)
try("variant color id", function() (v :: any).ColorMap = "rbxassetid://%d" end)
try("variant studs", function() v.StudsPerTile = 4 end)
try("variant clone", function() return game:GetService("MaterialService").CW_Wood:Clone().Name end)
local sa = try("surface", function() return A:CreateSurfaceAppearanceAsync({ ColorMap = Content.fromObject(img.c), NormalMap = Content.fromObject(img.n), RoughnessMap = Content.fromObject(img.r) }) end)
local p = Instance.new("Part") p.Parent = workspace
try("surface under a plain Part", function() sa.Parent = p end)
local tx = Instance.new("Texture")
try("Texture id", function() tx.Texture = "rbxassetid://%d" tx.StudsPerTileU = 4 tx.Parent = p end)
for _, q in { "ColorMapContent", "NormalMapContent", "RoughnessMapContent", "MetalnessMapContent", "NormalMap", "RoughnessMap" } do try("Texture " .. q, function() return (tx :: any)[q] end) end
try("Texture normal id", function() (tx :: any).NormalMapContent = Content.fromUri("rbxassetid://%d") end)
try("Texture rough id", function() (tx :: any).RoughnessMapContent = Content.fromUri("rbxassetid://%d") end)
return table.concat(out, " | ")""" % (T["wood_c"], T["wood_n"], T["wood_r"], T["wood_c"], T["wood_c"], T["wood_n"], T["wood_r"])); print("LIVE", r)
elif open("tools/pack_lab/go.txt").read().startswith("real"): # the very client file on the published shop 1 and street
    code = open("src/client/RealSurfaces.luau").read().replace("--!nonstrict", "")
    r = ask("local Real = (function()\n" + code + """\nend)()
local maps = game:GetService("ServerStorage").Maps
local t, made = os.clock(), {}
Real.eye = Vector3.new(-3, 5, -14)
local n = { Part = 0, MeshPart = 0 }
for _, name in { "Shop1", "Street" } do local m = maps:FindFirstChild(name) or workspace:FindFirstChild(name) if m then if m.Parent ~= workspace then m = m:Clone() m.Parent = workspace end
	for _, d in m:GetDescendants() do if d:IsA("BasePart") then if Real.take(d) then n[d:IsA("MeshPart") and "MeshPart" or "Part"] += 1 end end end end end
-- the shop is boxes and markers here: its meshes are put in by the running game, so make a few by hand
local meshes = 0
for _, id in require(game:GetService("ReplicatedStorage").Shared.gen.AssetIds).packs do
	if meshes < 40 then local ok, r = pcall(function() return game:GetService("InsertService"):LoadAsset(id) end) if ok then r.Parent = workspace for _, d in r:GetDescendants() do if d:IsA("MeshPart") and meshes < 40 and d.Size.Magnitude > 1 then d.Material = Enum.Material[({ "Wood", "Metal", "Fabric", "Brick", "Limestone" })[meshes % 5 + 1]] if Real.take(d) then meshes += 1 end end end end end
end
local work = os.clock() - t
for m, row in require(game:GetService("ReplicatedStorage").Shared.MaterialSet).list do if Real.force then Real.force(row.set) end end
for _ = 1, 60 do Real.step(Vector3.new(0, 5, 0), 12) task.wait(0.25) end
local far = workspace:FindFirstChildWhichIsA("Texture", true)
return "taken", n.Part, n.MeshPart, "faces", Real.faces, "work ms", math.round(work * 1000), "mesh sets", Real.sets, "pixels", tostring(Real.fine and Real.fine()), "meshes dressed", Real.meshes, "of", meshes, far and tostring(far.NormalMapContent.Uri) or "no texture" """); print("REAL", r)
else: # why does a player not get them? ask for the pictures and the packs one by one
    for u in ("rbxassetid://%s", "https://assetdelivery.roblox.com/v1/asset/?id=%s"):
        ids = [("pack_wood", packs["wood"]), ("pack_brick", packs["brick"]), ("first_pack", 108568671899152)] + [("img_" + k, T[k]) for k in ("wood_c", "wood_n", "wood_r", "brick_c")]
        r = ask("""local out = {} local CP = game:GetService("ContentProvider")
for _, q in game:GetService("HttpService"):JSONDecode([==[%s]==]) do
	local st = "none" pcall(function() CP:PreloadAsync({ q[2] }, function(_, s) st = tostring(s) end) end)
	table.insert(out, q[1] .. "=" .. st)
end
return table.concat(out, " ")""" % json.dumps([[n, u % i] for n, i in ids])); print("FETCH", r)
    r = ask("""local MS, CP = game:GetService("MaterialService"), game:GetService("ContentProvider")
local out = {}
for _, n in { "CW_Wood", "CW_Brick" } do local st = "none" local v = MS:FindFirstChild(n)
	pcall(function() CP:PreloadAsync({ v }, function(id, s) st ..= " " .. tostring(id) .. ":" .. tostring(s) end) end)
	local b = game:GetService("SerializationService"):SerializeInstancesAsync({ v })
	table.insert(out, n .. st) table.insert(out, buffer.tostring(game:GetService("EncodingService"):Base64Encode(b))) end
return table.unpack(out)""")
    if r:
        print("VARIANT", r[0], r[2]); import base64; open("v.rbxm", "wb").write(base64.b64decode(r[1])); print(subprocess.run(["../bin/lune", "run", "tools/pack_lab/read", "v.rbxm"], capture_output=True, text=True).stdout)
    r = ask("""local M = game:GetService("MarketplaceService") local out = {}
for _, id in { %d, %d, %d } do local ok, i = pcall(function() return M:GetProductInfoAsync(id) end) table.insert(out, ok and (i.Name .. " type " .. tostring(i.AssetTypeId) .. " by " .. tostring(i.Creator and i.Creator.Id) .. " " .. tostring(i.IsPublicDomain)) or tostring(i)) end
return game.CreatorId, table.concat(out, " | ")""" % (packs["wood"], packs["brick"], T["wood_c"])); print("INFO", r, "me", state["userId"])
    for i in (packs["wood"], T["wood_c"]): print("ASSET", i, json.dumps(soft("GET", f"/assets/v1/assets/{i}?readMask=assetType,moderationResult,state,creationContext"))[:500])
