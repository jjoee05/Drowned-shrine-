--!nonstrict
-- THE GUILD HALL'S DOOR: when it is open, and how it opens. Pure. Owner: front. Moved by client/HallDoor; built by world/lib/hall_door.
--   Hall.open(data) → boolean      data = State. Once the Guild's letter has come (flags.guildLetter, Shared/GuildLetter: "I opened one of its doors"; the old PM turns it on), or the server sets flags.hall: nobody sees it open before the hall may be walked into (talk/11_GUILD_HALL.md, "nobody publishes")
--   Hall.at(t) → { chain, leaf = { a, b }, glow }   t = seconds since it began to open. chain 0..1 fallen; leaf 0..1 swung, a little past 1 and back; glow 0..1
local Hall = {}
Hall.FALL, Hall.PUSH, Hall.LONG = 0.5, 1.5, 6 -- the wax breaks and the chain drops; then the leaves, one a moment after the other
function Hall.open(data: any): boolean return data ~= nil and data.flags ~= nil and (data.flags.hall == true or data.flags.guildLetter ~= nil) end
-- a heavy door: slow to start, quick in the middle, brought up by its stop with one small nod back
function Hall.swing(t: number): number
	if t <= 0 then return 0 end
	local w = 1.9
	local e = math.exp(-1.15 * w * t * 0.62)
	local d = w * math.sqrt(1 - 0.713 ^ 2)
	return 1 - e * (math.cos(d * t) + 0.713 * w / d * math.sin(d * t))
end
function Hall.at(t: number)
	local f = math.clamp((t - Hall.FALL) / 0.6, 0, 1)
	local g = math.clamp((t - Hall.PUSH - 0.1) / 2.2, 0, 1)
	return { chain = f * f, leaf = { a = Hall.swing(t - Hall.PUSH), b = Hall.swing(t - Hall.PUSH - 0.28) }, glow = g * g * (3 - 2 * g) }
end
return Hall
