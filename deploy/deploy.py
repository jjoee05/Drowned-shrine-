#!/usr/bin/env python3
"""Creates the Roblox game once, uploads changed assets, publishes, and runs checks inside the real engine.
Runs only in GitHub Actions; the key comes from the ROBLOX_KEY secret and is never printed.
usage: deploy.py setup | assets | publish | test | faults"""
import hashlib, json, os, subprocess, sys, time, uuid, urllib.request, urllib.error
KEY = os.environ.get("ROBLOX_KEY", "").strip()
API = "https://apis.roblox.com"
ST = "deploy/state.json"
state = json.load(open(ST)) if os.path.exists(ST) else {}
def save(): json.dump(state, open(ST, "w"), indent=1, sort_keys=True)
def call(method, url, body=None, headers=None, raw=False, tries=5):
    h = {"x-api-key": KEY, **(headers or {})}
    if body is not None and not isinstance(body, bytes):
        body = json.dumps(body).encode(); h["Content-Type"] = "application/json"
    for i in range(tries):
        try:
            with urllib.request.urlopen(urllib.request.Request(url if url.startswith("http") else API + url, data=body, headers=h, method=method), timeout=180) as r:
                d = r.read(); return d if raw else (json.loads(d) if d else {})
        except urllib.error.HTTPError as e:
            msg = e.read().decode(errors="replace")[:600]
            if e.code in (429, 500, 502, 503, 504) and i < tries - 1:
                time.sleep(4 * 2 ** i); continue
            raise SystemExit(f"{method} {url} -> {e.code}: {msg}")
        except (urllib.error.URLError, TimeoutError) as e:
            if i == tries - 1: raise SystemExit(f"{method} {url} -> {e}")
            time.sleep(4 * 2 ** i)
def soft(*a, **k):
    try: return call(*a, **k)
    except SystemExit as e: print("  note:", e); return None
def setup():
    if not KEY: raise SystemExit("ROBLOX_KEY secret is missing")
    if "universeId" not in state:
        r = call("POST", "/universes/v1/universes/create", {"templatePlaceId": 95206881, "isPublish": False}, tries=1)
        state.update(universeId=r["universeId"], placeId=r["rootPlaceId"]); save()
        print("created game", r)
    u, p = state["universeId"], state["placeId"]
    if not state.get("named"):
        ok = soft("PATCH", f"/cloud/v2/universes/{u}/places/{p}?updateMask=displayName,description,serverSize", {"displayName": "The Crooked Wand", "description": "You own a stool, a knife and a bag of twigs. Build the finest wandshop in Crookwick, and mind who you sell to. 1-4 players.", "serverSize": 4})
        soft("PATCH", f"/cloud/v2/universes/{u}?updateMask=desktopEnabled,mobileEnabled,tabletEnabled,consoleEnabled", {"desktopEnabled": True, "mobileEnabled": True, "tabletEnabled": True, "consoleEnabled": True})
        if ok: state["named"] = True
    # Jamie, 29 Dec 20:41: gone from his Xbox, still on the iPad. Every device is looked at, and put back on, every time
    r = soft("GET", f"/cloud/v2/universes/{u}") or {}
    show = lambda r: {k: r.get(k) for k in ("visibility", "ageRating", "desktopEnabled", "mobileEnabled", "tabletEnabled", "consoleEnabled", "vrEnabled")}
    print("DEVICES before", show(r))
    if r and not r.get("consoleEnabled"):
        soft("PATCH", f"/cloud/v2/universes/{u}?updateMask=consoleEnabled", {"consoleEnabled": True})
        print("DEVICES after", show(soft("GET", f"/cloud/v2/universes/{u}") or {}))
    if "userId" not in state:
        r = call("GET", f"/cloud/v2/universes/{u}")
        if r.get("user"): state["userId"] = r["user"].split("/")[-1]
        else: state["userId"] = str(call("POST", "/api-keys/v1/introspect", {"apiKey": KEY})["authorizedUserId"])
    save(); print("game", u, "place", p)
STOP = [] # Jamie, 29 Dec 15:32: "Make sure your not uploading anything that's gonna get me banned again". The first refusal ends everything: nothing more goes up and nothing is published
def halt(why): STOP.append(why); print("::error::STOPPED, nothing more is uploaded:", why)
def upload(path, kind, ctype, name):
    b = "----ws" + uuid.uuid4().hex
    req = {"assetType": kind, "displayName": name[:50], "description": "The Crooked Wand", "creationContext": {"creator": {"userId": state["userId"]}}}
    body = b"".join([f"--{b}\r\nContent-Disposition: form-data; name=\"request\"\r\nContent-Type: application/json\r\n\r\n{json.dumps(req)}\r\n".encode(),
        f"--{b}\r\nContent-Disposition: form-data; name=\"fileContent\"; filename=\"{os.path.basename(path)}\"\r\nContent-Type: {ctype}\r\n\r\n".encode(), open(path, "rb").read(), f"\r\n--{b}--\r\n".encode()])
    try: op = call("POST", "/assets/v1/assets", body, {"Content-Type": f"multipart/form-data; boundary={b}"})
    except SystemExit as e:
        print("  note:", e)
        if "-> 403" in str(e) or "oderated" in str(e): halt(f"{name}: {str(e)[-200:]}")
        return None
    oid = op.get("operationId") or op["path"].split("/")[-1]
    for i in range(60):
        time.sleep(2 if i < 10 else 5)
        r = soft("GET", f"/assets/v1/operations/{oid}")
        if r and r.get("done"):
            if "response" in r:
                m = str((r["response"].get("moderationResult") or {}).get("moderationState")); print("  ", name, r["response"].get("assetId"), m, flush=True)
                if "REJECT" in m.upper(): halt(f"{name} was refused by the moderators' machine"); return None
                return int(r["response"]["assetId"])
            print("  FAILED", name, r.get("error"))
            if "oderat" in str(r.get("error")): halt(f"{name}: {r.get('error')}")
            return None
    print("  TIMEOUT", name); return None
KINDS = [("textures", "assets/textures", ".jpg", "Image", "image/jpeg"), ("packs", "assets/packs", ".glb", "Model", "model/gltf-binary"), ("audio", "assets/audio", ".ogg", "Audio", "audio/ogg"), ("images", "assets/images", ".png", "Image", "image/png"), ("people", "assets/people", ".glb", "Model", "model/gltf-binary")]
def first(i, n): # what does Roblox say about it a little later?
    for k in range(12):
        time.sleep(10); r = soft("GET", f"/assets/v1/assets/{i}"); m = str(((r or {}).get("moderationResult") or {}).get("moderationState")).upper(); print("   first one:", n, m, flush=True)
        if "REJECT" in m or r is None and k > 2: return halt(f"{n}: {m}")
        if "APPROVED" in m: return
def assets():
    done, missed = [], []
    for key, d, ext, kind, ctype in KINDS:
        cur = state.setdefault(key, {})
        names = sorted(f for f in os.listdir(d) if f.endswith(ext)) if os.path.isdir(d) else []
        for f in names:
            h = hashlib.sha1(open(f"{d}/{f}", "rb").read()).hexdigest()
            n = f[: -len(ext)]
            if cur.get(n, {}).get("hash") == h or STOP: continue
            i = upload(f"{d}/{f}", kind, ctype, n)
            for w in (8, 20): # "Unknown Error" is a hiccup of theirs, not a refusal
                if i or STOP: break
                time.sleep(w); i = upload(f"{d}/{f}", kind, ctype, n)
            if not i: missed.append(n)
            if i:
                cur[n] = {"hash": h, "id": i}; save(); done.append(i)
                if len(done) == 1: first(i, n) # one harmless thing goes ahead of all the others
        for n in list(cur):
            if n + ext not in names: del cur[n]
    save()
    out = "-- written by deploy/deploy.py\nreturn {\n" + "".join(f"\t{k} = {{ " + ", ".join(f'["{n}"] = {v["id"]}' for n, v in sorted(state.get(k, {}).items())) + " },\n" for k, *_ in KINDS) + "}\n"
    open("src/shared/gen/AssetIds.luau", "w").write(out); print(out[:300])
    if missed: print("::warning::did not go up:", ", ".join(missed))
    if STOP: raise SystemExit("stopped: " + STOP[0])
def publish():
    r = call("POST", f"/universes/v1/{state['universeId']}/places/{state['placeId']}/versions?versionType=Published", open("build/game.rbxl", "rb").read(), {"Content-Type": "application/octet-stream"})
    state["version"] = r.get("versionNumber"); save(); print("published version", state["version"], f"https://www.roblox.com/games/{state['placeId']}")
def test(only=None):
    bad = 0
    d = "deploy/engine_tests"
    for f in sorted(os.listdir(d)) if os.path.isdir(d) else []:
        if only and not any(o in f for o in only.split(",")): continue
        t = soft("POST", f"/cloud/v2/universes/{state['universeId']}/places/{state['placeId']}/versions/{state['version']}/luau-execution-session-tasks", {"script": open(f"{d}/{f}").read(), "timeout": "180s"})
        if not t: bad += 1; continue
        for i in range(80):
            time.sleep(4); r = soft("GET", "/cloud/v2/" + t["path"])
            if r and r.get("state") in ("COMPLETE", "FAILED", "CANCELLED"): break
        print("=====", f, r and r.get("state"), json.dumps((r or {}).get("error") or (r or {}).get("output"))[:3000])
        lg = soft("GET", "/cloud/v2/" + t["path"] + "/logs?maxPageSize=10000")
        for l in (lg or {}).get("luauExecutionSessionTaskLogs", []):
            for m in l.get("messages", []): print("   |", m)
        if not r or r.get("state") != "COMPLETE": bad += 1
    if bad: print("::warning::", bad, "engine tests failed")
{"setup": setup, "assets": assets, "publish": publish, "test": lambda: test("0_demo,3_server,4_client,6_play"), "faults": lambda: test("5_people")}[sys.argv[1]]()
