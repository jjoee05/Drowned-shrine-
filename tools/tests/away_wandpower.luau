--!nocheck
-- lune run tools/tests/away_wandpower : every core gets a style, the numbers stay in range, a dud is feeble and a masterpiece is not. Owner: away team (shop look).
local W = require("../../src/shared/WandPower")
local Items = require("../../src/shared/Items")
local fails = 0
local function check(ok, msg) if not ok then fails += 1 print("FAIL " .. msg) end end
for _, c in Items.cores do
	for _, wood in Items.woods do
		for _, g in { 5, 40, 95 } do
			local s = W.of({ core = c, wood = wood, grade = g, temper = 0.3 }, Items)
			check(W.FAMILY[s.id] ~= nil, c .. " has no family")
			check(s.power >= 0 and s.power <= 1 and s.wild >= 0 and s.wild <= 1, c .. " power/wild out of range")
			check(string.match(s.color, "^#%x%x%x%x%x%x$") and string.match(s.color2, "^#%x%x%x%x%x%x$"), c .. " bad colour " .. s.color .. " " .. s.color2)
			check(#s.emit >= 1 and #s.emit <= 3 and type(s.move) == "table" and #s.sounds >= 1, c .. " incomplete")
			local live = 0
			for _, e in s.emit do live += (e.burst or 12) + (e.rate or 0) * (e.life and e.life[2] or 1.6) end
			check(live <= 150, c .. " would keep " .. live .. " particles alive (limit 150)")
		end
	end
	local s = W.of({ core = c, wood = "yew", grade = 70, temper = 0.3 }, Items)
	print(string.format("%-22s %-8s %s %s power %.2f wild %.2f", c, s.id, s.color, s.color2, s.power, s.wild))
end
check(W.of({ core = "none", wood = "twig", grade = 12 }, Items).power < 0.22, "a dud should be feeble")
check(W.of({ core = "phoenix", wood = "yew", grade = 95 }, Items).power > 0.9, "a masterpiece should be strong")
check(W.of({ core = "unicorn_taken", wood = "yew", grade = 60, temper = 0.3 }, Items).wild > W.of({ core = "unicorn_given", wood = "yew", grade = 60, temper = 0.3 }, Items).wild, "taken should be wilder than given")
for _, n in { "plain", "owl", "troll", "moon", "wound", "deep", "ember", "cinder", "tempest", "pale" } do check(W.FAMILY[n] ~= nil, "family " .. n) end
print(if fails == 0 then "away_wandpower: all good" else "away_wandpower: " .. fails .. " failures")
if fails > 0 then require("@lune/process").exit(1) end
