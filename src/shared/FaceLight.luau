--!nonstrict
-- EXPOSING FOR THE FACE (pure; the client part is client/FaceLight). Owner: characters. Old PM, 31 Dec 09:40: "the boy's skin glows pink-red as if lit from inside".
-- Why it did: a lantern at the counter hangs three studs from the customer's nose, and a Roblox lamp hardly fades over three studs. Wood and cloth are dark and can take it; pale skin and white linen got three times
-- what a screen can show, in orange: red ran over first. The lanterns are as Jamie wants them, so the face gives way instead: like a photographer, by as much as the lamp overdoes it and no more. Off the lamp it is untouched.
-- Shared/DayFace (day) first makes the lamps of the road that meet on one face reach less far; this takes what is still too much there, and everywhere else.
local Face = { ROOM = 1.9, SKIN = 0.35, LINEN = 0.60, EVEN = 0.25 } -- how much light a pale thing takes gladly; how far it gives way above that (0..1); how much of that is the same for all three colours (all of it = no change of hue; none = a red face turns grey)
-- how light the skin is of those whose skin is dark (measured on the bodies, 0..1; everybody else is above 0.44): they drink the lamp and are not held back
Face.DARK = { jory = 0.2, enoch = 0.25, tam = 0.2, strake = 0.38, joan = 0.22, ezra = 0.42, sim = 0.2, posy = 0.24, ned = 0.43, ruth = 0.23, alf = 0.33, hester = 0.21, ben = 0.21, mate3 = 0.21, mate4 = 0.24, crake = 0.43, collector = 0.25 }
function Face.skin(person: string): number return Face.SKIN * (if Face.DARK[person] then math.clamp((Face.DARK[person] - 0.30) / 0.16, 0, 1) else 1) end
-- lamps = { { p = Vector3, r = range, b = brightness, c = Color3 } }, at = the face, way = where it looks → how much red, green, blue falls on it
function Face.light(lamps: any, at: Vector3, way: Vector3): (number, number, number)
	local r, g, b = 0, 0, 0
	for _, l in lamps do
		local to = l.p - at
		local d = to.Magnitude
		if d < l.r and l.b > 0 then
			local u = d / l.r
			local k = l.b * (1 - u * u) * (if d > 0.1 then 0.35 + 0.65 * math.max(0, to:Dot(way) / d) else 1)
			r += k * l.c.R ^ 2.2
			g += k * l.c.G ^ 2.2
			b += k * l.c.B ^ 2.2
		end
	end
	return r, g, b
end
local function give(x: number, how: number): number return if x > Face.ROOM then ((Face.ROOM / x) ^ how) ^ (1 / 2.2) else 1 end
function Face.tint(r: number, g: number, b: number, how: number, even: number?): Color3
	local e, R, G, B = even or Face.EVEN, give(r, how), give(g, how), give(b, how)
	return Color3.new(R, G + (R - G) * e, B + (R - B) * e)
end
return Face
