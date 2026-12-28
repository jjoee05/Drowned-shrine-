--!nocheck
-- THE MAKER'S BOARD. The place a wand is laid when a player selects or inspects it: dark planks, a lump of root for the handle to rest on, the curios of the trade,
-- one warm lamp low on the left and a little cold sky from the right. Built four times life size, far from every map, so that light, shadow and wood grain hold up
-- with the camera a hand's width away. Owner: away team (shop look).
-- Markers: WandRest (put the wand model here: grip at the marker, tip along its look vector, scale S), InspectCam (whole board), InspectGrip (close on the handle), InspectTip.
-- Attribute Scale on the model = S. Groups: Curios (everything but the board, hide for a plain view), LampArm (swings, see below), Lamp (fill lights), Sample.
return function(Kit)
	local kit = Kit.new("Inspect", 19)
	local V, CF, A, look = Kit.V, Kit.CF, Kit.A, Kit.look
	local S = 4
	local O = V(-2500, 60, 4000)
	local function at(x, y, z, ry, rx, rz) return CF(O + V(x, y, z) * S) * A(rx or 0, ry or 0, rz or 0) end
	kit:attr(kit.model, "Scale", S)
	kit:prop("still_board", at(0, 0, 0), nil, S)
	-- the room around it is only darkness: a big matte table under the board, so that no sky shows at the edges
	kit:box(at(0, -0.35, 0), V(60, 0.3, 60) * 1, "Slate", "#0d0b0a", { shadow = false })
	local pommel, tip = V(0.78, 0.3, -1.72), V(-1.16, 0.045, 0.82)
	local dir = (tip - pommel).Unit
	kit:marker("WandRest", look(O + (pommel + dir * 0.42) * S, O + tip * S))
	if not require("@lune/process").env.LINEUP then kit:group("Curios", function()
		kit:prop("still_burl", at(0.56, 0, -1.3, 35), nil, S)
		kit:prop("still_lichen", at(0.95, 0, -1.95, 20), nil, S)
		kit:prop("still_lichen", at(1.6, 0, -0.5, 200), nil, S * 0.8)
		kit:prop("still_rose", at(-1.0, 0, -1.7, 40), nil, S * 0.9)
		kit:prop("still_censer", at(-0.3, 0, -2.3, 0), nil, S * 0.8)
		kit:prop("still_orb", at(2.1, 0, -1.8, 0), nil, S * 0.8)
		kit:prop("still_card", at(-1.5, 0, 0.3, 169), nil, S * 0.62)
		kit:prop("still_feather", at(-2.1, 0.03, -1.0, -9), nil, S * 0.9)
		kit:prop("still_ammonite", at(-0.95, 0.05, 1.3, 70), nil, S)
		kit:prop("still_anise", at(0.75, 0, 0.6, 15), nil, S * 1.2)
		kit:prop("still_pinecone", at(1.7, 0, 1.05, 0), nil, S * 0.9)
		kit:prop("still_sprig", at(0.1, 0, 1.6, -8), nil, S)
	end) end
	-- The lamp. Its foot stands off the top left corner; the arm swings round the post. LampPivot = top of the post, looking the way the arm reaches when the lamp is ON.
	-- Everything in group LampArm (hood, lens, the key light) turns about LampPivot's Y axis; attribute SwingOff = degrees to turn it away when the board is dark.
	local foot = V(-2.95, 0, -3.05)
	local pivot, aim = foot + V(0, 1.9, 0), V(-0.25, 0.12, -0.5)
	local reach = Kit.look(O + pivot * S, O + V(aim.X, pivot.Y, aim.Z) * S)
	kit:prop("still_lamp_base", at(foot.X, 0, foot.Z, 20), nil, S)
	kit:attr(kit:marker("LampPivot", reach), "SwingOff", 62)
	kit:group("LampArm", function()
		kit:prop("still_lamp_arm", reach, nil, S)
		local head = reach * CF(0, -0.06 * S, -1.22 * S)
		kit:light(CF(head.Position) * Kit.look(V(0, 0, 0), O + aim * S - head.Position) * CF(0, 0, -0.9), { name = "KeyLight", kind = "Spot", angle = 86, color = "#ffd2a0", brightness = 3.2, range = 60, shadow = true })
	end)
	kit:group("Lamp", function()
		kit:light(at(3.6, 3.2, 3.4), { color = "#8fa8ff", brightness = 0.35, range = 44 })
		kit:light(at(1.7, 1.7, 0.1), { color = "#ffcf9c", brightness = 0.6, range = 16 })
		kit:light(at(-0.6, 4.6, 3.6), { color = "#ffe6c8", brightness = 0.5, range = 46 })
	end)
	kit:marker("InspectCam", look(O + V(-0.15, 7.6, 2.5) * S, O + V(-0.1, 0, -0.25) * S))
	kit:marker("InspectGrip", look(O + V(1.5, 1.5, -0.2) * S, O + V(0.55, 0.3, -1.4) * S))
	kit:marker("InspectTip", look(O + V(-2.2, 1.2, 1.9) * S, O + V(-0.9, 0.1, 0.5) * S))
	-- stand-in wand so that the board can be judged in the viewer; the game hides this group and lays the selected wand on WandRest.
	-- Build-time switches for looking at the work: WAND=wand_g_fine picks the sample, LINEUP="wand_f_fine,wand_g_fine" lays several side by side.
	local env = require("@lune/process").env
	local woods = { a = "#8a6a48", b = "#c9b48a", c = "#9a6c3f", d = "#e4dcc8", e = "#b7a878", f = "#a4502f", g = "#c0602c", h = "#5d6f66", i = "#7a2f1e", j = "#dfe3e6" }
	local function lookOf(name) local l = string.match(name, "^wand_(%a)") return env.OWN and nil or { colors = { wood = woods[l] } } end
	kit:group("Sample", function()
		if env.LINEUP then
			local i = 0
			for name in string.gmatch(env.LINEUP, "[%w_]+") do
				local x = -1.6 + i * 0.62
				kit:prop(name, look(O + V(x + 0.5, 0.14, -1.3) * S, O + V(x - 0.5, 0.1, 1.7) * S), lookOf(name), S)
				i += 1
			end
		else
			local name = env.WAND or "wand_f_fine"
			kit:prop(name, look(O + (pommel + dir * 0.42) * S, O + tip * S), lookOf(name), S)
		end
	end)
	return kit.model
end
