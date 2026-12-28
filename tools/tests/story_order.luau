local D = require("../../src/shared/Story/Dialogue")
local W = require("../../src/shared/Story/Wants")
for _, c in require("../../src/shared/Story/Jobs").commissions do assert(W.byId[c.want], c.id) end
local f = { missed = 1, raids = nil, suspects = 1 } :: any
local job = { { "oak" }, { "wood", "bridge" }, { "glade" }, { "church" }, { "cliffs" }, { "dragon" } }
local out = {}
local function ev(at, ch, n)
	for _, b in D.forEvent(at, ch, n, f) do
		f["seen_" .. b.id] = true
		if b.sets then f[b.sets] = true end
		table.insert(out, b.id)
	end
end
local last
for ch = 1, 6 do
	if ch > 1 then ev("stage" .. ch, ch, 0) end
	for n = 1, (if ch == 6 then 2 else 2) do
		table.insert(out, `| ch{ch} day{n}:`)
		if last then ev("won:" .. last, ch, n) if last == "dragon" then f.dragonDone = 1 end last = nil end
		ev("Dawn", ch, n) if ch > 1 or n > 1 then ev("Day", ch, n) else ev("first_customer", ch, n) end
		if f.dragonDone then ev("finale", 6, n) ev("ending", 6, n) break end
		if ch == 1 and n == 1 then ev("first_certificate", 1, 1) end
		ev("Closing", ch, n) ev("Night", ch, n)
		last = job[ch][n] or (if ch == 6 then nil else nil)
		if last then ev("job:" .. last, ch, n) end
	end
end
print(table.concat(out, " "))
