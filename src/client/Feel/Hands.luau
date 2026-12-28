--!nonstrict
-- Puts one pose (Feel/Poses) onto a hand rig, and a prop into its grip. Only CFrame maths, so tools/feel_view.mjs can draw exactly what the player sees. Owner: controls.
local Poses = require("./Poses")
local Hands = {}
local CF, A, rad = CFrame.new, CFrame.Angles, math.rad
local euler = CFrame.fromEulerAnglesYXZ
-- p = pose array, side = 1 right / -1 left, view = the camera, k = size of the viewmodel, wide = widening that keeps the hands in place on screen when the field of view changes
function Hands.apply(rig, p, side, view, k, wide)
	local palm = CF(p[1] * side * k * wide, p[2] * k * wide, p[3] * k) * euler(rad(p[4]), rad(p[5]) * side, rad(p[6]) * side)
	local wrist = euler(rad(p[7]), rad(p[8]) * side, rad(p[9]) * side)
	rig.pose.Hand = wrist
	for i, joint in Poses.joints do
		local x, y = p[8 + i * 2], p[9 + i * 2]
		rig.pose[joint] = A(x, y * side, 0)
	end
	-- the elbow goes wherever it must for the palm to be there
	return view * palm * (CF(0, 0, -1.75 * k) * wrist * CF(0, 0, -0.3 * k)):Inverse()
end
-- where the held prop goes. grip = world CFrame of the Grip bone. upright: hangs from the hand by gravity, turned with the view and swinging by `swing`
function Hands.propAt(held, prop, grip, side, k, view, swing)
	local g = held.grip
	local own = prop.d.bones.Grip
	local off = if own then CF(own.pos * k):Inverse() else CF(g[1] * side * k, g[2] * k, g[3] * k)
	if held.hang then
		local look = view.LookVector
		local yaw = math.atan2(-look.X, -look.Z)
		return CF(grip.Position) * A(0, yaw, 0) * swing * off
	end
	if held.flat then -- lies in an open palm: up is away from the palm
		return grip * CF(-0.12 * side * k, 0, 0.12 * k) * A(0, 0, rad(90) * side) * off
	end
	return grip * A(rad(g[4]), rad(g[5]) * side, rad(g[6]) * side) * off
end
-- two-handed work: slides the left palm onto the haft `below` studs under the right fist. w = how firmly (0..1)
function Hands.second(p, grip, view, k, wide, below, w)
	local at = view:PointToObjectSpace((grip * CF(0, -below * k, 0)).Position)
	p[1] += (-at.X / (k * wide) - p[1]) * w
	p[2] += (at.Y / (k * wide) - p[2]) * w
	p[3] += (at.Z / k - p[3]) * w
end
function Hands.firm(two, t) return if two then math.clamp((t - two[1]) / 0.12, 0, 1) * math.clamp((two[2] - t) / 0.14, 0, 1) else 0 end
return Hands
