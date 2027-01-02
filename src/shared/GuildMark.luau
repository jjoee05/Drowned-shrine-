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
return Mark
