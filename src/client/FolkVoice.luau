--!nonstrict
-- WHAT A LINE SOUNDS LIKE in the made-up language. Owner: characters. Pure (no game, no services), so tests can run it.
--   FolkVoice.manner(text, mood, anim) → "plain" | "happy" | "cross" | "shy" | "sad" | "sly" | "afraid"
--   FolkVoice.person(way, seed, name) → his voice: which throat, how high, how quick, how lively (way = Shared/PeopleWay)
--   FolkVoice.plan(text, voice, manner, room) → { words = { {at, name, len, pitch, from, to, env, vol} }, len } : the words to play and when. room = seconds the line may last
--   FolkVoice.at(plan, t) → mouth 0..1, asking 0..1 (a question is on its way up)
-- A line keeps its own shape: as many beats as the written words have, a breath at a comma, a rest at a full stop, up at a question mark. The same person says the same line the same way every time.
local F = {}
local floor, max, min, abs, sin = math.floor, math.max, math.min, math.abs, math.sin
local function hash(n)
	local x = sin(n * 127.1 + 311.7) * 43758.5453
	return x - floor(x)
end
local function code(s)
	local h = 7
	for i = 1, #s do h = (h * 31 + string.byte(s, i)) % 99991 end
	return h
end
F.code = code
-- ── how it is meant ────────────────────────────────────────────────────────────────────────────────────────
local MOOD = {
	angry = "cross", furious = "cross", stern = "cross", jolly = "happy", happy = "happy", delighted = "happy", surprised = "happy", proud = "happy", kind = "plain", warm = "happy", sad = "sad", tired = "sad",
	worried = "shy", nervous = "shy", shy = "shy", cold = "plain", frightened = "afraid", afraid = "afraid", sly = "sly", suspicious = "sly", dry = "sly", grumpy = "cross",
}
local ANIM = { laugh = "happy", angry = "cross", nervous = "shy", bow = "happy", hurt = "afraid" }
local SAYS = { -- plain lower-case pieces of what is written; the first list with a match wins
	{ "cross", { "how dare", "insult", "rubbish", "ridiculous", "nonsense", "disgrace", "outrage", "i've been standing", "good day.", "a scandal", "thief", "get out", "robbery" } },
	{ "afraid", { "help!", "behind you", "did you hear", "something in the", "it's coming", "don't look" } },
	{ "sad", { "sorry", "passed away", "miss him", "miss her", "used to be", "alas", "lonely", "never came back", "i lost" } },
	{ "shy", { "um", "er,", "if it's no trouble", "if you don't mind", "i was wondering", "excuse me", "only if", "i'm not sure", "i don't suppose" } },
	{ "happy", { "lovely", "marvellous", "wonderful", "splendid", "perfect", "beautiful", "thank you", "delighted", "good morning", "good evening", "ha!", "oh, yes", "bless you" } },
	{ "sly", { "between you and me", "don't tell", "nobody must", "i know what", "keep it quiet", "who's asking" } },
}
function F.manner(text, mood, anim)
	local a = ANIM[anim or ""]
	if a then return a end
	local m = MOOD[mood or ""]
	if m and m ~= "plain" then return m end
	local low = " " .. string.lower(text or "")
	for _, l in SAYS do
		for _, w in l[2] do
			local i = string.find(low, w, 1, true)
			if i and (#w > 3 or string.find(string.sub(low, i - 1, i - 1), "[^%a]")) and (#w > 3 or not string.find(string.sub(low, i + #w, i + #w), "%a")) then return l[1] end
		end
	end
	return "plain"
end
local TONE = { -- which recording, pace, height, loudness, rests
	plain = { "plain", 1, 1, 1, 1 }, happy = { "bright", 1.06, 1.02, 1, 0.85 }, cross = { "hard", 1.08, 1, 1.1, 0.8 }, shy = { "soft", 0.94, 1.03, 1, 1.35 }, sad = { "soft", 0.84, 0.95, 0.95, 1.5 }, sly = { "soft", 0.92, 0.93, 1, 1.2 }, afraid = { "bright", 1.2, 1.06, 0.95, 1.3 },
}
-- ── who says it ────────────────────────────────────────────────────────────────────────────────────────────
F.known = { -- people of the story, and the ones who are not quite people
	ambrose = { throat = "low", pitch = 1.06, pace = 1.02, lively = 1.35 }, hollow = { throat = "low", pitch = 0.94, pace = 0.86, lively = 0.35 }, brack = { throat = "man", pitch = 0.98, pace = 1.12, lively = 1.1 },
	pip = { throat = "youth", pitch = 1.08, pace = 1.18, lively = 1.4 }, tansy = { throat = "woman", pitch = 0.99, pace = 1.06, lively = 1.2 }, crake = { throat = "man", pitch = 0.88, pace = 0.86, lively = 0.6 },
}
function F.person(way, seed, name)
	local h = code(tostring(name or seed or "?"))
	if not way or F.known[string.lower(tostring(name or ""))] then
		local k = F.known[string.lower(tostring(name or ""))]
		if k then return { throat = k.throat, pitch = k.pitch, pace = k.pace, lively = k.lively, h = h } end
		way = way or { age = hash(h), weight = hash(h + 1), male = hash(h + 2) > 0.5 }
	end
	local a, w = way.age, way.weight
	local throat
	if way.male then throat = if a > 0.72 then "oldman" elseif w > 0.62 then "low" elseif a < 0.06 and w < 0.4 then "youth" else "man" else throat = if a > 0.72 then "oldwoman" elseif a < 0.12 then "youth" else "woman" end
	local p = 1 + (0.5 - w) * 0.16 + (hash(h + 3) - 0.5) * 0.13
	if throat == "youth" and way.male then p *= 0.84 end -- a lad, not a girl
	if throat == "man" and a < 0.3 then p *= 1.07 end
	return { throat = throat, pitch = math.clamp(p, 0.8, 1.2), pace = math.clamp(1.08 - 0.22 * max(0, a - 0.5) * 2 + (hash(h + 4) - 0.5) * 0.18, 0.8, 1.2), lively = 0.7 + 0.7 * hash(h + 5), h = h }
end
-- ── the words ──────────────────────────────────────────────────────────────────────────────────────────────
local function beats(word) -- how many syllables a written word has, near enough
	local n = 0
	for _ in string.gmatch(string.lower(word), "[aeiouy]+") do n += 1 end
	if n > 1 and string.find(word, "[^l]e$") then n -= 1 end
	return max(1, n)
end
F.beats = beats
function F.pieces(text) -- { {n = beats, stop = "," | "." | "?" | "!"} }
	text = string.gsub(text or "", "<[^>]+>", "")
	text = string.gsub(text, "…", ".")
	text = string.gsub(text, "—", ",")
	local r, n = {}, 0
	for w, s in string.gmatch(text .. ".", "([^%s,;:%.%?!]*)([%s,;:%.%?!]*)") do
		if string.find(w, "%w") then n += beats(w) end
		local stop = if string.find(s, "?", 1, true) then "?" elseif string.find(s, "!", 1, true) then "!" elseif string.find(s, "%.") then "." elseif string.find(s, "[,;:]") then "," else nil
		if stop and n > 0 then
			table.insert(r, { n = n, stop = stop })
			n = 0
		end
	end
	return r
end
local REST = { [","] = 0.13, ["."] = 0.34, ["!"] = 0.28, ["?"] = 0.36 }
local D = {}
for i = 1, 36 do D[string.byte("0123456789abcdefghijklmnopqrstuvwxyz", i)] = (i - 1) / 35 end
function F.plan(words, text, voice, manner, room)
	local T = TONE[manner] or TONE.plain
	local book = words.voices[voice.throat] or words.voices.man
	local own = code(text) + voice.h
	local pitch0, pace = voice.pitch * T[3], voice.pace * T[2]
	local out, t, k, last = {}, 0, own, nil
	local function add(name, w, gain, a, b)
		-- the sound itself is played a little higher or lower; that is also what makes it longer or shorter
		local p = pitch0 * (0.94 + 0.06 * pace) * (1 + voice.lively * 0.05 * (hash(k) - 0.5))
		table.insert(out, { at = t, name = name, start = w[1], raw = w[2], len = w[2] / p, pitch = p, from = a, to = b, env = w[4], vol = T[4] * gain, beats = w[3] })
		t += w[2] / p
	end
	local tone = T[1]
	local function choose(kind, want) -- a word of about the right length that was not said just now
		local l, best, bv = book[tone][kind], nil, 1e9
		for i, w in l do
			k += 1
			local v = abs(w[3] - want) + hash(k) * 1.1 + (if kind .. i == last then 5 else 0)
			if v < bv then best, bv = i, v end
		end
		last = kind .. best
		return `fv_{voice.throat}_{tone}_{kind}{best}`, l[best]
	end
	local list = F.pieces(text)
	if manner == "happy" and hash(own + 9) < 0.35 and #list > 0 then
		add(`fv_{voice.throat}_laugh`, book.sounds.laugh, 0.8, 1, 1)
		t += 0.12
	elseif manner == "sad" and hash(own + 9) < 0.6 then
		add(`fv_{voice.throat}_sigh`, book.sounds.sigh, 0.9, 1, 1)
		t += 0.2
	elseif manner == "cross" and hash(own + 9) < 0.5 then
		add(`fv_{voice.throat}_huff`, book.sounds.huff, 0.9, 1, 1)
		t += 0.08
	elseif (manner == "sly" or manner == "shy") and hash(own + 9) < 0.45 then
		add(`fv_{voice.throat}_hum`, book.sounds.hum, 0.8, 1, 1)
		t += 0.16
	end
	for i, s in list do
		local left = s.n
		local first, total = true, s.n
		tone = if s.stop == "!" and T[1] == "plain" then "bright" else T[1] -- anybody brightens at an exclamation mark
		local tail = if s.stop == "?" then "ask" elseif s.stop == "," then "go" else "fin"
		while left > 0 do
			local closing = left <= 3
			local name, w = choose(if closing then tail else "go", if closing then left else 2 + floor(hash(k + 3) * 2))
			-- the sentence starts high and comes down over its words; a comma hangs a little in the air
			local u = 1 - left / total
			local a = 1 + voice.lively * (0.07 * (1 - u) - 0.03 * u)
			local b = if closing and s.stop == "," then a * 1.05 else a * (1 - 0.02 * voice.lively)
			add(name, w, if first then 1 elseif closing and s.stop ~= "?" then 0.92 else 1, a, b)
			left -= max(1, w[3])
			first = false
			out[#out].stop = if closing then s.stop else nil
			if left > 0 then t -= 0.012 -- words lean on one another
				if hash(k + 7) < 0.16 then t += 0.07 end
			end
		end
		if i < #list then t += REST[s.stop] * T[5] / pace end
	end
	-- it has to fit the time the line is on the screen: leave words out rather than gabble
	local plan = { words = out, len = t, manner = manner, step = words.step }
	if room and t > room then
		local squeeze, clock, was = max(0.8, room / t), 0, 0
		for _, w in out do -- a little quicker, and much less rest between the sentences
			local gap = w.at - was
			was = w.at + w.len
			w.pitch *= 1 + (1 / squeeze - 1) * 0.4
			w.len = w.raw / w.pitch
			w.at = max(0, clock + (if gap > 0 then gap * squeeze * squeeze else gap))
			clock = w.at + w.len
		end
		local tail = out[#out]
		if tail.at + tail.len > room then -- the last word stays whatever goes: it says what was meant
			table.remove(out)
			while #out > 0 and out[#out].at + out[#out].len + tail.len > room do table.remove(out) end
			tail.at = if #out > 0 then out[#out].at + out[#out].len else 0
			table.insert(out, tail)
		end
		plan.len = out[#out].at + out[#out].len
	end
	return plan
end
-- what the body needs to know of a line: its phrases, where each is said hardest, and the smaller beats. { { from, to, hit, stop, beats = {t..} }.. }
function F.score(plan)
	if plan.score then return plan.score end
	local r, cur = {}, nil
	for _, w in plan.words do
		if string.find(w.name, "_go", 1, true) or string.find(w.name, "_fin", 1, true) or string.find(w.name, "_ask", 1, true) then
			local best, bi = -1, 0
			for i = 1, #w.env do
				local v = D[string.byte(w.env, i)] or 0
				if v > best + 0.06 then best, bi = v, i - 1 end
			end
			local peak = w.at + min(1, bi * plan.step / w.raw) * w.len
			if not cur then
				cur = { from = w.at, beats = {} }
				table.insert(r, cur)
			end
			table.insert(cur.beats, peak)
			cur.to, cur.hit = w.at + w.len, peak
			if w.stop then
				cur.stop = w.stop
				cur = nil
			end
		end
	end
	plan.score = r
	return r
end
function F.at(plan, t)
	for i = #plan.words, 1, -1 do
		local w = plan.words[i]
		if t >= w.at then
			local q = (t - w.at) / w.len
			if q > 1 then return 0, 0 end
			local x = q * w.raw / plan.step
			local n = floor(x)
			local a, b = D[string.byte(w.env, min(n + 1, #w.env))] or 0, D[string.byte(w.env, min(n + 2, #w.env))] or 0
			return a + (b - a) * (x - n), if string.find(w.name, "_ask") then min(1, q * 1.6) else 0
		end
	end
	return 0, 0
end
function F.regions(words) -- name → { file, start, len } for client/Audio
	local r = {}
	for i, w in words.claps or {} do r[`fv_clap{i}`] = { file = words.file, start = w[1], len = w[2], rolloff = 45, vary = 0.05 } end -- two hands (a queue that is pleased)
	for v, book in words.voices do
		for tone, set in book do
			if tone == "sounds" then
				for n, w in set do r[`fv_{v}_{n}`] = { file = words.file, start = w[1], len = w[2], rolloff = 60, vary = 0 } end
			else
				for kind, l in set do
					for i, w in l do r[`fv_{v}_{tone}_{kind}{i}`] = { file = words.file, start = w[1], len = w[2], rolloff = 60, vary = 0 } end
				end
			end
		end
	end
	return r
end
return F
