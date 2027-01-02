--!nonstrict
-- A BROOM IS HELD WITH TWO HANDS. Owner: characters. Everything else a person holds hangs from his right hand; a broom lies along the line between both, its birch on the floor. Pure: world places in, world place out.
--   Broom.cf(low, high, feet, two) → CFrame for the model "broom" (its foot at 0, its shaft up +Y)     low = right hand, high = left hand, feet = the floor under him, two = both hands are on it (sweeping)
-- Used by client/ActorRenderer and by the films (tools/folk_lane).
local Broom = {}
Broom.SCALE = 0.94 -- as long as to his chin
function Broom.cf(low: CFrame, high: CFrame, feet: CFrame, two: boolean?): CFrame
	local a = low.Position
	local up = if two then high.Position - a else feet.UpVector * 4 - feet.LookVector * 0.9 + feet.RightVector * 0.35 -- walking: like a staff, leaning back over his shoulder
	up = if up.Magnitude > 0.05 then up.Unit else Vector3.yAxis
	if up.Y < 0.5 then up = Vector3.new(up.X, 0.5, up.Z).Unit end -- never flat: it is a broom, not an oar
	local down = (a.Y - feet.Y - (if two then 0.02 else 0.55)) / up.Y -- along the shaft from the hand to the floor; carried, it clears the stones
	return CFrame.fromMatrix(a - up * down, up:Cross(feet.LookVector).Unit * -1, up)
end
return Broom
