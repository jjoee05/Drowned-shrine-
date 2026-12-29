--!nonstrict
-- WHAT THE SHOPFRONT DOES WHEN. Pure rules (no Roblox globals), test: tools/tests/away_shopfront.luau. client/ShopFront.luau moves the parts. Owner: front (row SHOP).
--   Hours.of(phase, stage) → { sign, door, shutters, windows, lamps, magic }
--        sign = "Open" / "Closed" / nil (no shop door yet)     door = "open" (stands open) / "knock" (opens for whoever is near) / nil
--        shutters = true when they are up over the window      windows, lamps, magic = 0..1, how bright
--   Hours.doorAngle(door, near) → degrees                      0 shut, -72 wide
--   Hours.spring(x, v, target, dt, hz, damp) → x, v            weight for the door and the sign: overshoots a little and settles; safe at any frame rate
--   Hours.window(phase, h) → 0..1                              a neighbour's window; h = any number 0..1 that stays with that window, so people go to bed at different times
--   Hours.wake(t) → { [1..6] = 0..1 }, done                    the building waking when it becomes ours: circle, marks, windows, eye, dragon, blossom and star
--   Hours.flicker(t, seed) → about 1                           flame
local Hours = {}
Hours.WIDE = -72
local PHASE = {
	Title = { sign = "Closed", door = "knock", shutters = false, windows = 1, lamps = 1, magic = 1 },
	Dawn = { sign = "Closed", door = "knock", shutters = true, windows = 0.45, lamps = 0.35, magic = 0.45 }, -- we are inside making wands; the street sees a chink of light
	Demo = { sign = "Open", door = "open", shutters = false, windows = 1, lamps = 1, magic = 0.9 }, -- the graphics demo (Shared/DemoMode)
	Day = { sign = "Open", door = "open", shutters = false, windows = 0.8, lamps = 0.45, magic = 0.7 },
	Closing = { sign = "Closed", door = "knock", shutters = false, windows = 1, lamps = 1, magic = 0.9 },
	Night = { sign = "Closed", door = "knock", shutters = true, windows = 0.22, lamps = 0.7, magic = 1 },
	Ending = { sign = "Closed", door = "knock", shutters = false, windows = 1, lamps = 1, magic = 1 },
	Finale = { sign = "Closed", door = "knock", shutters = true, windows = 1, lamps = 1, magic = 1 },
}
function Hours.of(phase, stage)
	local p = PHASE[phase] or PHASE.Closing
	if (stage or 1) < 3 then return { shutters = false, windows = 0, lamps = 0, magic = 0 } end
	return table.clone(p)
end
function Hours.doorAngle(door, near) return (door == "open" or door == "knock" and near) and Hours.WIDE or 0 end
function Hours.spring(x, v, target, dt, hz, damp)
	dt = math.min(dt, 0.25)
	local w = 2 * math.pi * hz
	local n = math.max(1, math.ceil(dt * hz * 24)) -- small steps, so a slow frame cannot throw the door off its hinges
	local h = dt / n
	for _ = 1, n do
		v += (w * w * (target - x) - 2 * damp * w * v) * h
		x += v * h
	end
	return x, v
end
local BED = { Title = 0, Dawn = 0.55, Day = 0.35, Closing = 0.1, Night = 0.72, Ending = 0, Finale = 0.4 } -- share of the street's windows that are dark
function Hours.window(phase, h) return h < (BED[phase] or 0.1) and 0 or 0.75 + 0.25 * ((h * 7.13) % 1) end
Hours.WAKE = { 0.4, 1.7, 3.4, 5.0, 6.2, 7.6 }
Hours.WAKE_LEN = { 1.2, 1.8, 1.3, 0.35, 0.9, 2.2 }
function Hours.wake(t)
	local out, done = {}, true
	for i, at in Hours.WAKE do
		local k = math.clamp((t - at) / Hours.WAKE_LEN[i], 0, 1)
		out[i] = k * k * (3 - 2 * k)
		if k < 1 then done = false end
	end
	return out, done
end
function Hours.flicker(t, seed) return 1 + 0.05 * math.sin(t * 9.1 + seed) + 0.035 * math.sin(t * 23.7 + seed * 2.3) end
return Hours
