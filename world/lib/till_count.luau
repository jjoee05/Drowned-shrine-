--!nocheck
-- THE NUMBERS IN THE WINDOW OF THE TILL: what is really in it (client/TillCount turns the cards). Until 2 Jan "1307" was carved into the model, and a new player with ten coins looked at it all day. Owner: front.
--   place(kit, cf, scale)     the same cf and scale as the prop "till" (art/models/props_hero.mjs): four clear panes before its four paper cards, tag TillCard, attribute N = 1 (left) .. 4
local M = {}
local X, DY, R = { 0.42, 0.14, -0.14, -0.42 }, { 0.03, -0.01, 0.012, 0 }, { 0.09, -0.02, 0.03, 0 } -- as the cards hang there: one is always a little crooked
function M.place(kit, cf, scale)
	local V, CF, A = kit.V, kit.CF, kit.A
	scale = scale or 1
	for n = 1, 4 do
		local p = kit:text(cf * CF(X[n] * scale, (1.78 + DY[n]) * scale, 0.001 * scale) * A(0, 0, math.deg(R[n])), V(0.2 * scale, 0.19 * scale, 0.006), "", { trans = 1, mat = "SmoothPlastic", pps = 260, color = "#241a14", font = "Fondamento" })
		kit:tag("TillCard", p)
		kit:attr(p, "N", n)
	end
end
return M
