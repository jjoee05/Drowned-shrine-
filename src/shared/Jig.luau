--!nonstrict
-- FITCH LARKIN'S JIG (assets/audio/jig.ogg, made by audio/jig.py): when to clap, how well it was, and what that does to a street full of people. Pure. Owner: cast.
-- 2 s of his boot on the boards, 24 bars of a second each, one last stroke. Two beats in a bar.   client/Jig shows and hears it, server/Visits/jig counts and lets them dance.
local Jig = {}
Jig.IN, Jig.BARS, Jig.LONG = 2, 24, 27.2
Jig.GOOD, Jig.BEST = 0.13, 0.055 -- seconds either side of it. A phone's screen and its loudspeaker are not a drummer
Jig.beats = {} :: { number }
for bar = 0, Jig.BARS - 1 do
	-- first he lets you find it: once a bar. Then both feet. In the third part every other bar goes in three, and that is where they fall over
	for _, b in if bar < 4 then { 0 } elseif bar >= 16 and bar % 2 == 1 and bar < 23 then { 0, 1 / 3, 2 / 3 } else { 0, 0.5 } do table.insert(Jig.beats, Jig.IN + bar + b) end
end
table.insert(Jig.beats, Jig.IN + Jig.BARS) -- all together
-- the tune itself, six to a bar, in half tones above his G; 99 = the last one goes on. Only for when the recording is not there (Roblox looks at every new sound first): then small bells play it (client/Jig)
Jig.tune = { 0, 4, 7, 12, 7, 4, 2, 5, 9, 7, 5, 2, 0, 4, 7, 12, 11, 9, 7, 99, 4, 2, 99, 99, 0, 4, 7, 12, 7, 4, 5, 9, 12, 9, 7, 5, 4, 7, 4, 2, 5, -1, 0, 99, 99, 0, 99, -5, 0, 4, 7, 12, 7, 4, 2, 5, 9, 7, 5, 2, 0, 4, 7, 12, 11, 9, 7, 5, 4, 2, 99, 99, 0, 4, 7, 12, 7, 4, 5, 9, 12, 9, 7, 5, 4, 7, 4, 2, 5, -1, 0, 99, 99, 4, 5, 2, 7, 12, 12, 16, 12, 7, 9, 12, 9, 7, 4, 0, 2, 5, 2, 9, 5, 2, -1, 2, 7, 5, 4, 2, 12, 16, 12, 11, 14, 11, 9, 12, 9, 7, 9, 7, 5, 4, 2, 7, 5, -1, 0, 99, 99, 4, 2, 0 }
-- a hand has come down at t: which clap was that, and how good? next = the first one not yet judged. → index, 2 | 1 | 0 (0 = nobody was clapping there)
function Jig.judge(t: number, next: number): (number?, number)
	local best, off = nil, Jig.GOOD
	for i = next, math.min(next + 2, #Jig.beats) do
		local d = math.abs(t - Jig.beats[i])
		if d <= off then best, off = i, d end
	end
	return best, if not best then 0 elseif off <= Jig.BEST then 2 else 1
end
-- how much of the street is in it: 0..1, one player's
function Jig.feel(e: number, how: number): number return math.clamp(e + (if how == 2 then 0.10 elseif how == 1 then 0.075 else -0.10), 0, 1) end
-- what somebody does at that heat. own = 0..1: some need no asking, some need a great deal
function Jig.does(e: number, own: number): string? return if e > 0.42 + 0.42 * own then "jig" elseif e > 0.12 + 0.42 * own then "jigclap" else nil end
-- the fiddle lies on his collar bone on the left and runs out to that hand; the bow lies across it near the bridge. L, R, H = his hands and his neck, facing = which way he stands
function Jig.place(L: CFrame, R: CFrame, H: CFrame, facing: CFrame): (CFrame, CFrame)
	local chin = H.Position + facing * Vector3.new(-0.26, 0.10, -0.30)
	local palm = L * Vector3.new(0, -0.20, 0)
	local out = (palm - chin).Unit
	local up = (facing * Vector3.new(0.42, 1, -0.1)).Unit -- the belly of it leans over to where the bow is
	local fiddle = CFrame.lookAt(chin, chin + out, up)
	local on = fiddle * Vector3.new(0, 0.23, -0.62) -- where the hair meets the strings
	local fist = R * Vector3.new(0, -0.20, 0)
	return fiddle, CFrame.lookAt(fist, on, up)
end
return Jig
