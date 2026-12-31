--!nonstrict
-- A HORSE, on this screen: the unicorn's body without horn and light, in another coat (Shared/DayRide COAT, DARK), moved by the unicorn's own Anim. Owner: day. Used by client/Story toTown and client/DayCoach.
--   Horse.new(parent, coat?) → { rig, step = fn(cf, speed, dt) } or nil while that body is not loaded      rig:destroy() when done
local R = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").DayRide)
local Horse = {}
function Horse.new(parent, coat: any?): any
	local ok0, Beast = pcall(require, script.Parent.BeastRig)
	if not ok0 then return nil end
	coat = coat or R.COAT
	local anims = script.Parent:FindFirstChild("Anim")
	local mod = anims and anims:FindFirstChild("unicorn")
	if not Beast or not mod then return nil end
	local ok, rig = pcall(Beast.new, "unicorn", { scale = R.SCALE }, parent)
	local got, fn = pcall(require, mod)
	if not ok or not rig or not got then return nil end
	for piece, part in rig.skin do
		local hide = false
		for _, n in R.HIDE do hide = hide or string.find(piece, n) ~= nil end
		local c = if string.find(piece, "^hair") then coat.mane else coat[string.match(piece, "_(%a+)$") or ""]
		if hide then part.Transparency = 1 elseif c then part.Color = Color3.new(c[1], c[2], c[3]) end
	end
	local s = { anim = "walk", animT = 0, speed = 0, tells = {}, seed = 5, attr = function(n) return if n == "Trust" then 1 elseif n == "Glow" then 0 else nil end }
	return { rig = rig, step = function(cf, speed, dt)
		local want = if speed > 0.6 then "walk" else "alert"
		if s.anim ~= want then s.anim, s.animT = want, 0 else s.animT += dt end
		s.root, s.speed = cf, speed
		pcall(fn, rig, s, workspace:GetServerTimeNow(), math.min(dt, 0.1))
		rig:apply(cf * (rig.mem.rootOffset or CFrame.identity))
	end }
end
return Horse
