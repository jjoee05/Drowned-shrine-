--!nonstrict
-- WHO MADE IT, AND WHICH ONE IT WAS (talk/11_GUILD_HALL.md, quest 1). Pure. Owner: hands.
-- Every wand gets its maker's own count when it is made: wand.no. Mark.of(wand) is the one way to say it, everywhere a wand is shown.
local Mark = {}
-- "No. 14 by Jimponio" | "by the assistant" | "maker unknown"
function Mark.of(w: any): string
	local by = w and w.maker
	if type(by) ~= "string" or by == "" or by == "?" then return "maker unknown" end
	local n = w.no
	return if type(n) == "number" and n >= 1 then `No. {math.floor(n)} by {by}` else `by {by}`
end
-- the next number of this maker in this save; counted in flags.madeBy. Wands from before the numbers are counted in, so nobody who has made forty starts at 1
function Mark.next(flags: any, maker: string, wands: any?): number
	local by = flags.madeBy or {}
	flags.madeBy = by
	if not by[maker] then
		local n = 0
		for _, w in wands or {} do if w.maker == maker then n += 1 end end
		by[maker] = n
	end
	by[maker] += 1
	return by[maker]
end
-- ITS STORY: wand.owned = { { n = name, t = unix time he got it } } in order, the maker's shop first; wand.passed = how often it changed hands (the list itself never grows beyond KEEP);
-- wand.day = the day of the shop it was made on; wand.won = duels won with it on the Proving Floor
Mark.KEEP = 8
function Mark.pass(w: any, from: string?, to: string?, now: number)
	local l = w.owned or {}
	w.owned = l
	if #l == 0 and from then l[1] = { n = from } end
	table.insert(l, { n = to or "somebody", t = math.floor(now) })
	w.passed = (w.passed or 0) + 1
	while #l > Mark.KEEP do table.remove(l, 2) end -- the first one stays for ever
end
local MONTH = { "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December" }
local function date(t: number): string
	local d = os.date("!*t", t) :: any
	return `{d.day} {MONTH[d.month]} {d.year}`
end
local function times(n: number, one: string, many: string): string return if n == 1 then one else `{n} {many}` end
-- the lines of the card, oldest first: { { head, text? } }
function Mark.story(w: any): { { string } }
	local r = {}
	local by = w and w.maker
	local known = type(by) == "string" and by ~= "" and by ~= "?"
	table.insert(r, { if known then `Made by {by}` else "Nobody remembers who made it", (if w.no then `Number {math.floor(w.no)}` else "From before they were counted") .. (if w.day then `, on day {w.day} of the shop` else "") })
	if type(w.marks) == "table" then -- the slips of its making (craft)
		local slip = {}
		for _, m in w.marks do if type(m) == "table" and type(m.text) == "string" and #slip < 2 then table.insert(slip, m.text) end end
		if #w.marks == 0 then table.insert(r, { "Made without a slip" }) elseif #slip > 0 then table.insert(r, { slip[1], slip[2] }) end
	end
	local l = w.owned or {}
	local lost = (w.passed or 0) + 1 - #l
	for i, o in l do
		if i == 1 then
			if o.n ~= by then table.insert(r, { `First belonged to {o.n}` }) end
			if lost > 0 then table.insert(r, { `Then it went through {times(lost, "one more pair of hands", "more pairs of hands")}` }) end
		else table.insert(r, { `{if i == #l then "Now with" else "Then with"} {o.n}`, if o.t then "since " .. date(o.t) else nil }) end
	end
	if #l == 0 then table.insert(r, { "Never left the shop it was made in" }) end
	if (w.won or 0) > 0 then table.insert(r, { `Won {times(w.won, "a duel", "duels")} on the Proving Floor` }) end
	return r
end
return Mark
