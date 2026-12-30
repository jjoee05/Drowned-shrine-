--!nonstrict
-- THE REVEAL IN THE ROOM. Owner: choosing and reveal chat. Shared/RevealShow is the picture; this puts it on the long bench (client/CraftStage), with sound, sparks and the room's own lamp.
--   local r = RevealStage.start(wand, { onRest = fn(), onFail = fn() })     comes up as soon as the bench has let go of the room. onFail = no room: show it another way
--      o.roll = a Shared/RevealRoll: that comes first, the wand hidden in light; onLive() when it can be seen, onBurst() when it is out. The panel steps it, this draws it
--   r.skip()      r.turn(x, y)  the stick, held · r.nudge(x, y) a finger that moved, in radians · r.close() · r.rested
-- Seen one, seen a hundred: the plain ones play a little quicker every time (never the best two), and any button goes straight to the end.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = RS:WaitForChild("Shared")
local R = {}
local seen = { 0, 0, 0, 0, 0, 0 }
local function opt(name)
	local m = script.Parent:FindFirstChild(name)
	if not m then return nil end
	local ok, r = pcall(require, m)
	return ok and r or nil
end
local SAY = { lift = { "whoosh_1", 0.35, 0.8 }, try = { "wand_fizzle", 0.35, 1.5 }, cough = { "wand_fizzle", 0.8, 0.8 }, out = { "candle", 0.6, 0.6 }, sag = { "bench_creak", 0.6, 0.8 }, wake = { "sparkle", 0.8, 1 }, lit = { "candle", 0.8, 1 }, run = { "wisp", 0.5, 1.3 },
	hush = { "wind_gust", 0.35, 0.7 }, wind = { "charge", 0.5, 0.9 }, write = { "quill_1", 0.5, 1.1 }, dark = { "candle", 0.7, 0.5 }, leave = { "whoosh_1", 0.5, 0.6 }, bloom = { "cast_big", 0.8, 0.8 }, back = { "whoosh_1", 0.4, 0.9 }, home = { "knock_wood_1", 0.6, 1.2 } }
function R.start(wand, o)
	local me = { rested = false, dead = false, x = 0, y = 0 }
	local Stage, Audio = opt("CraftStage"), opt("Audio")
	local con, lamps, show, last = nil, {}, nil, nil
	local function fail()
		if me.dead then return end
		me.dead = true
		if con then con:Disconnect() end
		if o.onFail then o.onFail() end
	end
	local function begin()
		local Items, Power, Show = require(Shared.Items), require(Shared.WandPower), require(Shared.RevealShow)
		local worn = {}
		if Stage._last and Stage._last.worn then worn = Stage._last.worn end -- the cord or the collar they have just put on
		if not Stage.open({ pattern = wand.pattern, wood = wand.wood, core = wand.core, handle = wand.handle, rune = wand.rune, id = wand.id }) then return false end
		if Stage._last and Stage._last.folder then Stage._last.folder:Destroy() end -- the bench's own copy of this wand, still fading
		local walk = Stage.walker()
		me.walk = walk
		local style = Power.of(wand, Items)
		local rune = Items.rune[wand.rune or "none"]
		local roll, roll0 = o.roll, o.roll
		local grade = if roll then require(Shared.RevealRoll).GRADE[roll.r] else wand.grade or 40
		local band = Show.band(grade)
		local n = seen[band]
		seen[band] += 1
		local h = 0
		for i = 1, #tostring(wand.id) do h = (h * 31 + string.byte(tostring(wand.id), i)) % 9973 end
		show = Show.new({ walk = walk, grade = grade, rare = if roll then { roll.r, o.color } else nil, family = style.id, color = style.color, color2 = style.color2, seed = h, worn = worn, glyph = if wand.rune and wand.rune ~= "none" and rune then rune.glyph else nil,
			pace = if band <= 4 then math.min(1.7, 1 + n * 0.05) else math.min(1.25, 1 + n * 0.02) })
		if roll then roll.o.thin = game:GetService("UserInputService").TouchEnabled roll.o.ref = Show.new({ walk = walk, grade = 99, family = "plain", color = style.color, seed = h }) end
		if not Stage.play("flick", "reveal", roll or show) then return false end
		local map = workspace:FindFirstChild("Workroom")
		local g = map and map:FindFirstChild("Light3", true)
		if g then for _, d in g:GetDescendants() do if d:IsA("Light") then table.insert(lamps, { d, d:GetAttribute("Base") or d.Brightness }) end end end
		local t0 = os.clock()
		local name = "RevealStage" .. tostring(me)
		con = { Disconnect = function() RunService:UnbindFromRenderStep(name) end }
		RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value - 1, function(dt) -- before CraftStage draws the hand: the show and the hand are of the same frame
			if me.dead then return end
			if not Stage.isOpen() then return fail() end
			if not Stage.live() then
				if os.clock() - t0 > 6 then fail() end
				return
			end
			if roll then
				if not me.live then me.live = true if o.onLive then o.onLive() end end
				if roll.dim ~= last then
					last = roll.dim
					for _, l in lamps do l[1].Brightness = l[2] * last end
				end
				if o.events then for _, e in o.events do -- the room feels it
					if e.kind == "climb" or e.kind == "wake" then Stage.shake(0.03 + 0.03 * e.r, 0.3) Stage.burst(roll0.o.ref.mid, 6 + 5 * e.r, roll0.o.colors[e.r]) elseif e.kind == "burst" then Stage.shake(0.08 + 0.05 * e.r, 0.5) end
				end table.clear(o.events) end
				if not roll.done then return end
				roll = nil
				Stage.burst(roll0.o.ref.mid, 60, o.color)
				Stage.play("flick", "reveal", show)
				if o.onBurst then o.onBurst() end
				return
			end
			show:step(math.min(dt, 0.05), me.x, me.y)
			if show.dim ~= last then
				last = show.dim
				for _, l in lamps do l[1].Brightness = l[2] * show.dim end
			end
			for _, e in show:take() do
				if e.kind == "heart" then
					for _, q in style.sounds do Audio.play(q[1], nil, { vol = (q[2] or 0.5) * (0.35 + 0.65 * style.power), pitch = q[3] or 1 }) end
				else
					local q = SAY[e.kind]
					if q and Audio then pcall(Audio.play, q[1], nil, { vol = q[2], pitch = q[3] }) end
				end
				if e.kind == "bloom" or e.kind == "wake" and band >= 4 then pcall(Audio.play, "reveal_good", nil, { vol = 0.5 }) elseif e.kind == "out" then pcall(Audio.play, "reveal_bad", nil, { vol = 0.35 }) end
				local at = if e.p == "tip" then show.tip elseif e.p == "mid" then show.mid else nil
				if at then Stage.burst(at, e.n or 10, if e.smoke then nil else style.color, e.smoke) end
				if e.shake then Stage.shake(e.shake, 0.4) end
			end
			if show.rested and not me.rested then
				me.rested = true
				if o.onRest then o.onRest() end
			end
		end)
		return true
	end
	task.spawn(function()
		if not (Stage and Stage.open) then return fail() end
		local t0 = os.clock()
		while Stage.isOpen() and os.clock() - t0 < 1.5 and not me.dead do RunService.Heartbeat:Wait() end -- the bench is still going out of the door
		if me.dead then return end
		local ok, up = pcall(begin)
		if not ok then warn("[RevealStage] " .. tostring(up)) end
		if me.dead then Stage.close() elseif not (ok and up) then
			if ok == false or show then pcall(Stage.close, true) end
			fail()
		end
	end)
	function me.skip() if show then show:skip() end end
	function me.turn(x, y) me.x, me.y = x, y end
	function me.nudge(x, y) if show and show.rested then show.gx = math.clamp(show.gx + x, -3.8, 3.8) show.gy = math.clamp(show.gy + y, -0.5, 0.5) end end
	function me.close()
		if me.dead then return end
		me.dead = true
		if con then con:Disconnect() end
		for _, l in lamps do l[1].Brightness = l[2] end
		if show and Stage.walker() == me.walk then Stage.close() end -- the next wand may be on the bench already
	end
	return me
end
return R
