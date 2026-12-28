--!strict
-- The colour of hot iron, coal and brass. Pure numbers, no Roblox types, so the map builder, the client and the tests all use the one table. Owner: forge.
--   Heat.iron(t) -> r, g, b (0..1), glow (0..1)     t = 0 cold black scale, .4 first dull red in the dark, .6 cherry, .75 orange, .9 yellow, 1 white-yellow
--   Heat.brass(t) -> r, g, b, glow                  brass goes dull, then blushes, then runs like light
--   Heat.along(t, share) -> t further up the iron   share = 0 at the head, 1 at the wooden handle: heat falls away as you go
--   Heat.hexOf(r, g, b) -> "#rrggbb"
local Heat = {}
type Stop = { number }
local IRON: { Stop } = {
	{ 0.00, 0.330, 0.310, 0.295, 0.0 }, { 0.30, 0.250, 0.200, 0.185, 0.0 }, { 0.40, 0.300, 0.070, 0.045, 0.35 }, { 0.52, 0.520, 0.070, 0.030, 0.7 },
	{ 0.64, 0.780, 0.140, 0.035, 1.0 }, { 0.76, 1.000, 0.320, 0.060, 1.0 }, { 0.88, 1.000, 0.560, 0.150, 1.0 }, { 1.00, 1.000, 0.820, 0.480, 1.0 },
}
local BRASS: { Stop } = {
	{ 0.00, 0.780, 0.580, 0.260, 0.0 }, { 0.35, 0.560, 0.360, 0.160, 0.0 }, { 0.55, 0.720, 0.240, 0.070, 0.6 }, { 0.75, 1.000, 0.450, 0.100, 1.0 }, { 1.00, 1.000, 0.760, 0.300, 1.0 },
}
local function run(list: { Stop }, t: number): (number, number, number, number)
	t = math.clamp(t, 0, 1)
	for i = 2, #list do
		local a, b = list[i - 1], list[i]
		if t <= b[1] then
			local k = (t - a[1]) / (b[1] - a[1])
			k = k * k * (3 - 2 * k)
			return a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k, a[4] + (b[4] - a[4]) * k, a[5] + (b[5] - a[5]) * k
		end
	end
	local z = list[#list]
	return z[2], z[3], z[4], z[5]
end
function Heat.iron(t: number): (number, number, number, number) return run(IRON, t) end
function Heat.brass(t: number): (number, number, number, number) return run(BRASS, t) end
function Heat.along(t: number, share: number): number return t * math.max(0, 1 - share ^ 1.15) end
function Heat.hexOf(r: number, g: number, b: number): string
	local function c(v: number): number return math.floor(math.clamp(v, 0, 1) * 255 + 0.5) end
	return string.format("#%02x%02x%02x", c(r), c(g), c(b))
end
-- pieces of forge_iron_<rune>, from the face to the last bare iron before the handle, and how far up each one is (0..1)
Heat.PIECES = { { "face", 0 }, { "head", 0.07 }, { "rim", 0.16 }, { "back", 0.3 }, { "plate", 0.4 }, { "heat1", 0.42 }, { "heat2", 0.46 }, { "heat3", 0.51 }, { "heat4", 0.57 }, { "heat5", 0.65 }, { "heat6", 0.76 }, { "heat7", 0.88 } }
return Heat
