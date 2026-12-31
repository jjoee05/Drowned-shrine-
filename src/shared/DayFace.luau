--!strict
-- THE LIGHT ON THE CUSTOMER'S FACE. Owner: day. Called last by Shared/LightPlan.apply, for every map of the road with a place where a customer stands (marker Customer).
-- 31 Dec: the plan speaks of a brightness of about 1 on a pale thing under a lamp, but it looks at one lamp at a time. At the forest cart six of them met on one face: about 6, and the camera there opens a third
-- wider on top of that. Fair skin and pale cloth burnt out pink. Here all of them are added up where the face is, and those that reach it are brought down together, by
-- reaching less far: they burn as before, so the cart and its goods stay warm (dimming them put the cart out). And their colour is a flame's, not a traffic light's: skin stays skin.
-- even(lamps, face, most) → { [i] = { b, r } } for the lamps that have to change, light there before, light there after. Pure numbers: tools/day_film.py does the same sum for the pictures.
local Face = {}
export type Lamp = { p: Vector3, b: number, r: number }
Face.UP = 4.7 -- how high a face is over the marker
Face.MOST = 5.4 -- all lamps together, on the road. Skin and white linen look after themselves since client/FaceLight (characters): both cures at full strength made people grey. This one takes the top off coats and scarves and stops a bigger cart from burning more than a small one
Face.COLOR = "#ffb676"
local function at(l: Lamp, d: number, b: number, r: number): number return b * math.max(0, 1 - (d / r) ^ 2) end -- how a lamp of the engine fades (Shared/LightPlan)
function Face.sum(lamps: { Lamp }, face: Vector3): number
	local s = 0
	for _, l in lamps do s += at(l, (l.p - face).Magnitude, l.b, l.r) end
	return s
end
function Face.even(lamps: { Lamp }, face: Vector3, most: number): ({ [number]: { b: number, r: number } }, number, number)
	local out, was = {}, Face.sum(lamps, face)
	if was <= most then return out, was, was end
	local s, now = most / was, 0
	for i, l in lamps do
		local d = (l.p - face).Magnitude
		local a = at(l, d, l.b, l.r)
		if a <= 0.02 then now += a continue end
		local r = math.min(l.r, d / math.sqrt(1 - s * a / l.b)) -- it burns as it did, and exactly its share arrives there
		out[i] = { b = l.b, r = r }
		now += at(l, d, l.b, r)
	end
	return out, was, now
end
function Face.apply(map: Instance, spot: Vector3?): (number?, number?)
	if not spot then return nil, nil end
	if not string.match(map.Name, "^Area_road") then return nil, nil end -- the lane and the rooms have plans of their own (LightPlan) and measure 0.4 to 3.4: they are right
	local face, all, lamps = spot + Vector3.new(0, Face.UP, 0), {}, {}
	for _, l in map:GetDescendants() do
		if l:IsA("PointLight") and l.Parent and l.Parent:IsA("BasePart") and not l:GetAttribute("Faced") and (l.Parent.CFrame.Position - face).Magnitude < 24 then
			table.insert(all, l)
			table.insert(lamps, { p = l.Parent.CFrame.Position, b = l.Brightness, r = l.Range })
		end
	end
	local new, was, now = Face.even(lamps, face, Face.MOST)
	for i, q in new do
		all[i]:SetAttribute("Faced", true)
		all[i].Brightness, all[i].Range = q.b, q.r
		all[i].Color = Color3.fromHex(Face.COLOR)
	end
	return was, now
end
return Face
