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
def read(id, to): # a script may not read TexturePack, but a serialised copy holds it
    r = ask("""local m = game:GetService("InsertService"):LoadAsset(%d)
local ok, b = pcall(function() return game:GetService("SerializationService"):SerializeInstancesAsync(m:GetChildren()) end)
if not ok then return "no", tostring(b) end
return "yes", buffer.tostring(game:GetService("EncodingService"):Base64Encode(b))""" % id)
    if r and r[0] == "yes":
        import base64; open(to, "wb").write(base64.b64decode(r[1])); q = subprocess.run(["../bin/lune", "run", "tools/pack_lab/read", to], capture_output=True, text=True); print("READ", id); print(q.stdout, q.stderr)
read(118300177756864, "squares.rbxm")
read(127729765783067, "baked.rbxm")
