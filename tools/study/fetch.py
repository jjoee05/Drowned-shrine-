#!/usr/bin/env python3
"""Finds the most watched videos on each subject and saves their captions as plain text, for the old PM chat to study (Jamie, 28 Dec 16:26). Owner: old PM chat.
Tools: yt-dlp (search, view counts, captions) and jdepoix/youtube-transcript-api (captions). Reads only what YouTube shows anyone. Nothing here touches the game."""
import json, os, re, subprocess, sys, time
TOPICS = {  # subject: (how many to keep, searches)
    "design": (20, ["roblox game design tips", "how to make a successful roblox game", "roblox game development mistakes", "roblox devlog what I learned making a game",
                    "roblox realistic graphics tutorial", "roblox realistic lighting tutorial future lighting", "roblox realistic game showcase how it was made", "roblox horror game realistic devlog",
                    "roblox pbr textures surfaceappearance realistic", "roblox first person realistic movement camera"]),
    "retention": (3, ["roblox player retention how to keep players", "game design player retention"]),
    "loops": (3, ["roblox core gameplay loop", "game design core loop explained"]),
    "ui": (3, ["roblox ui design tutorial professional", "game ui design principles"]),
    "money": (3, ["roblox monetization gamepasses how to", "roblox how games make robux developer"]),
    "fun": (3, ["what makes a game fun game design", "game feel juice game design"]),
}
os.makedirs("out", exist_ok=True)
def run(args, t=180):
    try: return subprocess.run(args, capture_output=True, text=True, timeout=t)
    except Exception as e:
        class R: stdout = ""; stderr = str(e); returncode = 1
        return R()
def search(q, n=12):
    r = run(["yt-dlp", f"ytsearch{n}:{q}", "--flat-playlist", "--dump-json", "--no-warnings"])
    out = []
    for line in r.stdout.splitlines():
        try: j = json.loads(line)
        except Exception: continue
        out.append({"id": j.get("id"), "title": j.get("title") or "", "channel": j.get("channel") or j.get("uploader") or "", "views": j.get("view_count") or 0, "secs": j.get("duration") or 0})
    if not out: print("  search gave nothing:", q, "|", r.stderr.strip()[-200:])
    return out
def clean(lines):
    text, last = [], ""
    for l in lines:
        l = re.sub(r"<[^>]+>", "", l).replace("&nbsp;", " ").replace("&amp;", "&").replace("&#39;", "'").strip()
        if l and l != last and not re.match(r"^\[.*\]$", l): text.append(l)
        last = l
    return re.sub(r"\s+", " ", " ".join(text))
def by_api(vid):
    try:
        from youtube_transcript_api import YouTubeTranscriptApi
        try: t = YouTubeTranscriptApi().fetch(vid, languages=["en", "en-US", "en-GB"]); return clean([s.text for s in t])
        except AttributeError: return clean([s["text"] for s in YouTubeTranscriptApi.get_transcript(vid, languages=["en", "en-US", "en-GB"])])
    except Exception as e: return "ERR " + type(e).__name__ + " " + str(e)[:160].replace("\n", " ")
def by_ytdlp(vid):
    for f in os.listdir("."):
        if f.startswith("cap_"): os.remove(f)
    r = run(["yt-dlp", "--skip-download", "--write-auto-subs", "--write-subs", "--sub-langs", "en.*", "--sub-format", "vtt", "-o", "cap_%(id)s", "--no-warnings", "https://www.youtube.com/watch?v=" + vid])
    for f in sorted(os.listdir(".")):
        if f.startswith("cap_") and f.endswith(".vtt"):
            lines = [l for l in open(f, encoding="utf8", errors="ignore").read().splitlines() if l and "-->" not in l and not l.startswith(("WEBVTT", "Kind:", "Language:", "NOTE")) and not l.strip().isdigit()]
            return clean(lines)
    return "ERR yt-dlp " + r.stderr.strip()[-160:].replace("\n", " ")
index, seen, got = [], set(), 0
for topic, (keep, queries) in TOPICS.items():
    pool = {}
    for q in queries:
        for v in search(q):
            if v["id"] and v["id"] not in seen and 240 <= v["secs"] <= 1800 and re.search(r"[a-zA-Z]{4}", v["title"]): pool[v["id"]] = v
        time.sleep(1)
    ranked = sorted(pool.values(), key=lambda v: -v["views"])
    print(f"== {topic}: {len(pool)} found, keeping the {keep} most watched with captions")
    kept = 0
    for v in ranked:
        if kept >= keep: break
        text = by_api(v["id"])
        how = "api"
        if text.startswith("ERR") or len(text) < 600:
            err = text[:120]
            text, how = by_ytdlp(v["id"]), "yt-dlp"
            if text.startswith("ERR") or len(text) < 600:
                print(f"  no captions {v['id']} {v['title'][:60]} | {err} | {text[:120]}")
                continue
        seen.add(v["id"]); kept += 1; got += 1
        words = len(text.split())
        open(f"out/{topic}_{kept:02d}_{v['id']}.txt", "w", encoding="utf8").write(f"TITLE {v['title']}\nCHANNEL {v['channel']}\nVIEWS {v['views']}\nMINUTES {v['secs'] / 60:.0f}\nURL https://www.youtube.com/watch?v={v['id']}\n\n{text}\n")
        index.append(f"{topic}\t{kept}\t{v['id']}\t{v['views']}\t{v['secs'] / 60:.0f} min\t{words} words\t{how}\t{v['channel']}\t{v['title']}")
        print("  " + index[-1])
        time.sleep(1.5)
open("out/index.tsv", "w", encoding="utf8").write("\n".join(index) + "\n")
print("TOTAL", got)
sys.exit(0 if got else 1)
