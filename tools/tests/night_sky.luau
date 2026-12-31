--!nocheck
-- lune run tools/tests/night_sky   the unicorn's sky: forty nights of it flown by robots good, middling and hopeless
local W = require("./missions_mock").world({ map = "Area_none", players = 1 })
local Sky, NW, WM, WANDS = W.require("src/shared/night_sky.luau"), W.require("src/shared/NightWand.luau"), W.require("src/shared/WandMath.luau"), require("./night_wands")
local R = require("@lune/roblox")
local bad = 0
local function ok(c, m) if not c then bad += 1 print("  FAIL " .. m) end end
local sum = {}
for _, who in { "good", "middling", "clumsy", "nohands", "holds" } do
	for _, w in { "twig", "ash", "cinder" } do
		local T, S, D, F, C, Lm, V = 0, 0, 0, 0, 0, 0, 0
		local Q, G, K = 0, 0, 0
		for seed = 1, 20 do
			local lay = Sky.course(seed * 77, R.CFrame.new(100, 5, 50))
			local st, wd, out = Sky.new(), Sky.wand(NW.of(WANDS[w], WM.combat(WANDS[w]))), {}
			local t, low, ev = 0, 0, {}
			local kinds = {}
			for _, q in lay.sets do kinds[q.kind] = true end
			while not st.done and t < 300 do
				local i = if who == "nohands" then { x = 0, y = 0, hold = false } elseif who == "holds" then { x = 0, y = 0, hold = true } else Sky.pilot(st, lay, if who == "good" then 1 else 0.45 + 0.4 * math.sin(t * 1.3))
				if who == "clumsy" then i.x = i.x * 0.6 + 0.5 * math.sin(t * 1.3) i.y = i.y * 0.6 + 0.5 * math.sin(t * 1.7) if math.sin(t * 1.1) > 0.7 then i.hold = not i.hold end end
				if who == "middling" and math.sin(t * 0.9) > 0.75 then i.hold = not i.hold end
				Sky.step(st, lay, i, wd, 1 / 40, out)
				t += 1 / 40
				if st.L < 0.05 then low += 1 / 40 end
				for _, e in out do ev[e[1]] = (ev[e[1]] or 0) + 1 end
				table.clear(out)
				ok(st.x == st.x and st.y == st.y and math.abs(st.y) < 70, "in the sky " .. st.y)
				if st.fell and who ~= "nohands" and who ~= "holds" then break end
			end
			T += t S += st.n / #lay.stars D += st.dunk F += if st.fell then 1 else 0 Lm += low V += st.s / t
			C += ev.swoop or 0
			Q += st.rings / #lay.rings G += st.fine / #lay.rings K += st.caught F += if st.done then 0 else 1
			if who == "good" then ok(st.done and not st.fell, "a good rider gets there " .. seed .. " " .. w) end
			for k = 2, #lay.pts do ok((lay.pts[k].Position - lay.pts[k - 1].Position).Magnitude < 11, "no jumps") end
		end
		print(string.format("%-9s %-7s %4.0f s  stars %3.0f%%  dunks %4.1f  swoops %4.1f  not there %2d/20  RINGS %3.0f%%  middle %3.0f%%  caught %4.1f  dark %4.1f s  speed %3.0f", who, w, T / 20, S * 5, D / 20, C / 20, F, Q * 5, G * 5, K / 20, Lm / 20, V / 20))
	end
end
print(if bad == 0 then "SKY OK" else bad .. " failed")
