--!nonstrict
-- Things that only move when you are not looking, as one pair of eyes sees them. Shared by wood, bridge and forage. Owner: missions (wood).
-- The server decides when a thing may move; between its word and your screen lies a tenth of a second. So on this screen a watched thing is simply held where it was, and catches up behind your back.
--   Still.sees(pos, r, h, range?) → bool, distance       is it in my picture (a little wider than the picture, so nothing is caught sliding at its edge)
--   Still.hold(C, actor, {r, h, range, blind = fn() → true while looking at it does not hold it, pose = fn(cf, seen, t) → cf}) → {cf, seen, dist}     drives the actor; pose may lean it
local V3, FLAT = Vector3.new, Vector3.new(1, 0, 1)
local Still = {}
function Still.sees(C, pos, r, h, range)
	local eye, dir = C:eye()
	local v = pos - eye
	local d = (v * FLAT).Magnitude
	if d > (range or 95) then return false, d end
	local cam = workspace.CurrentCamera
	local up = math.rad(cam.FieldOfView) / 2
	local side = math.atan(math.tan(up) * cam.ViewportSize.X / math.max(1, cam.ViewportSize.Y))
	local pitch = math.asin(math.clamp(dir.Y, -1, 1))
	local far = math.max(d, 0.5)
	if math.atan2(v.Y, far) > pitch + up + 0.05 or math.atan2(v.Y + h, far) < pitch - up - 0.05 then return false, d end
	local f = dir * FLAT
	if f.Magnitude < 0.05 then return d < 6, d end
	local a = math.acos(math.clamp(f.Unit:Dot((v * FLAT).Magnitude > 0.01 and (v * FLAT).Unit or f.Unit), -1, 1))
	return a < side / math.max(0.45, math.cos(pitch)) + math.atan2(r, far) + 0.03, d
end
function Still.hold(C, actor, o)
	local h = { cf = actor.CFrame, seen = false, dist = 999, moved = 0 }
	C:frame(function(dt)
		if not actor.Parent then return end
		h.seen, h.dist = Still.sees(C, h.cf.Position, o.r or 2, o.h or 10, o.range)
		if o.blind and o.blind() then h.seen = false end -- it may move although it is in the picture
		local to = actor.CFrame
		if not h.seen or (to.Position - h.cf.Position).Magnitude > 45 then
			h.moved += ((to.Position - h.cf.Position) * FLAT).Magnitude
			h.step = (to.Position - h.cf.Position).Magnitude > 0.03
			h.cf = to
		end
	end)
	C:drive(actor, function(t) return if o.pose then o.pose(h.cf, h.seen, t) else h.cf end)
	return h
end
-- the lamps gutter: a flicker that warns, then a second of nothing at all, then the light catches again
function Still.gutter(C)
	local Ui, black = C.Ui, nil
	local from, to = 0, 0
	C:on("gutter", function(d)
		from, to = d.t, d.t + d.time
		C:rumble(0.2, 0, 0.15)
		C:after(math.max(0, d.t + d.time - C:now()), function() C:sound("match_light", nil, { vol = 0.7 }) end)
	end)
	C:frame(function(_, t)
		local k = 0
		if t < from then
			local left = from - t
			if left < 1.7 then k = 0.5 * math.max(0, math.sin(t * 31) * math.sin(t * 13)) * (1 - left / 2) end
		elseif t < to then k = math.min(1, (t - from) * 9) elseif t < to + 0.5 then k = (1 - (t - to) / 0.5) ^ 2 end
		if k > 0.004 and not black and Ui then
			local s = Ui.stage()
			black = Instance.new("Frame")
			black.Name = "Dark"
			black.AnchorPoint, black.Position, black.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.new(3, 0, 3, 0)
			black.BackgroundColor3, black.BorderSizePixel, black.ZIndex = Color3.fromHex("#05060a"), 0, 1
			black.Parent = s
			C:keep(function() if black then black:Destroy() end end)
		end
		if black then
			black.BackgroundTransparency = 1 - k * 0.985
			black.Visible = k > 0.004
		end
	end)
	return { flash = function(time) -- a dark blink of one's own
		from, to = C:now(), C:now() + (time or 0.5)
	end }
end
return Still
