--!nonstrict
-- A real bird's wing, shut or spread (skeleton: beasts/bird.py). Owner: creatures chat. Pure maths.
--   Wing.set(rig, P, { fold = 0 spread .. 1 shut, up = degrees raised, sweep, twist, fan = extra spread of the fingers, droop }, body)      Wing.tail(P, spread 0..1, up, tilt)
-- Shut, the upper arm lies back along the ribs, the forearm runs forward again, the hand back: the flight feathers slide over one another into a fan with one edge, and the coverts lie on top of them like tiles.
local B = require("./_beast")
local V3, A, CF = Vector3.new, CFrame.Angles, CFrame.new
local rad, ID = math.rad, CFrame.identity or CFrame.new()
local Wing = {}
-- a turn that carries the direction a (with its face n) to the direction b (with its face m)
local function basis(d, n)
	d = d.Unit
	local x = d:Cross(n).Unit
	return CFrame.fromMatrix(V3(0, 0, 0), x, x:Cross(d) * -1, d * 1)
end
local function carry(d0, n0, d1, n1) return basis(d1, n1) * basis(d0, n0):Inverse() end
local function flip(v) return V3(-v.X, v.Y, v.Z) end
-- o.lie = the way the shut feathers point (right wing, model space), o.out = the way their upper side faces
function Wing.set(rig, P, q, o)
	local b = rig.d.bones
	local f = math.clamp(q.fold, 0, 1)
	f = f * f * (3 - 2 * f)
	local body = B.rotOf(B.fk(rig, P, "Body"))
	local base = q.base or body -- the turn the spread wing hangs from: a bird that stands upright leans forward to fly and its wings do not
	for _, e in { "R", "L" } do
		local s = e == "R" and 1 or -1
		local m = function(v) return if s > 0 then v else flip(v) end
		local arm, fore, hand, tip = b["Arm" .. e].pos, b["Fore" .. e].pos, b["Hand" .. e].pos, (b["WTip" .. e] or b["Tip" .. e]).pos
		local up = q.up + (if s < 0 then q.lag or 0 else 0)
		local function spread(k, extra) -- raised, twisted; the outer joints a little more or less than the inner ones
			return A(rad(-(q.twist or 0) * k), rad(s * -(q.sweep or 0)), 0) * A(0, 0, rad(s * (up + (q.bend or 0) * extra)))
		end
		local function put(name, open, shut)
			B.setRot(rig, P, name, (base * open):Lerp(body * shut, f))
		end
		local out, lie = m(o.out), m(o.lie)
		put("Arm" .. e, spread(0.5, 0), carry(fore - arm, V3(0, 1, 0), m(o.arm), out))
		put("Fore" .. e, spread(0.8, 0.5), carry(hand - fore, V3(0, 1, 0), m(o.fore), out))
		put("Hand" .. e, spread(1, 1), carry(tip - hand, V3(0, 1, 0), m(o.hand), out))
		-- shut, the arm itself goes in under the feathers of the breast and flank; the flight feathers stay outside
		local inn = body * (out * -(o.sink or 0) * f)
		P["Arm" .. e] = CF(body:Inverse() * inn) * P["Arm" .. e]
		local function back(name, parent) P[name] = CF(B.rotOf(B.fk(rig, P, parent)):Inverse() * (inn * -1)) * P[name] end
		local F0 = carry(V3(0, 0, 1), V3(0, 1, 0), lie, out)
		for i = 1, 5 do -- each finger of the fan was built pointing its own way: shut, they all come together
			local k = ((i - 1) * 2 + 0.5) / 9
			local d0 = V3(s * (0.10 + 1.75 * k ^ 1.5), 0, 1)
			local open = spread(1, 1.15) * A(0, rad(s * -(q.fan or 0) * (i - 3) * 0.5), 0)
			put("Pr" .. i .. e, open, carry(d0, V3(0, 1, 0), lie + V3(0, -0.012 * i, 0), out + V3(0, 0.02 * (5 - i), 0)))
			put("Se" .. i .. e, spread(0.8, 0.5), F0 * A(0, rad(s * (i - 1) * -1.6), 0))
			if f > 0 then back("Pr" .. i .. e, "Hand" .. e) back("Se" .. i .. e, "Fore" .. e) end
		end
		put("Te" .. e, spread(0.5, 0), carry(V3(0, 0, 1), V3(0, 1, 0), lie + V3(0, 0.05, 0), out + V3(0, 0.55, 0)))
		if f > 0 then back("Te" .. e, "Arm" .. e) end
	end
end
function Wing.tail(P, spread, up, tilt)
	P.Tail = A(rad(-up), 0, rad(tilt or 0))
	P.TailR, P.TailL = A(0, rad(-14 * spread + 9), 0), A(0, rad(14 * spread - 9), 0)
end
return Wing
