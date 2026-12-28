--!strict
-- Small pure helpers for the Story modules. Owner: writer.
-- rng everywhere in Story = EITHER a function () -> number in [0,1) OR a Roblox Random (anything with :NextNumber()).
local Util = {}
export type Rng = any
function Util.num(rng: Rng): number
	if type(rng) == "function" then return (rng :: any)() end
	if rng ~= nil then return (rng :: any):NextNumber() end
	return math.random()
end
-- integer a..b inclusive
function Util.int(rng: Rng, a: number, b: number): number return math.min(b, a + math.floor(Util.num(rng) * (b - a + 1))) end
function Util.pick<T>(rng: Rng, list: { T }): T return list[Util.int(rng, 1, #list)] end
function Util.shuffle<T>(rng: Rng, list: { T }): { T }
	local r = table.clone(list)
	for i = #r, 2, -1 do
		local j = Util.int(rng, 1, i)
		r[i], r[j] = r[j], r[i]
	end
	return r
end
-- "Hello {first}" + {first="Ada"} -> "Hello Ada". Unknown keys become "" (never shown raw to a player).
function Util.fill(text: string, vars: { [string]: any }?): string
	local s = string.gsub(text, "{(%w+)}", function(k)
		local v = vars and vars[k]
		return if v == nil then "" else tostring(v)
	end)
	return s
end
return Util
