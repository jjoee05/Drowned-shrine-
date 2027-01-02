--!nocheck
-- lune run tools/tests/away_hallseats : what the others see at the trading table and the cases (server/HallSeats, client/HallPose, the poses in folk_acts). First: python3 tools/folk_bones.py. Owner: front.
local process, R = require("@lune/process"), require("@lune/roblox")
local Mock = require("./mock")
local bad, n = 0, 0
local function ok(c, m) n += 1 if not c then bad += 1 print("FAIL " .. m) end end
local w = Mock.new({ seed = 3, quiet = true })
w.boot() w.run(3)
local p, q = w.join("Jo", 1), w.join("Marlow", 2)
w.run(4)
local V, CF = w.env.Vector3 or R.Vector3, w.env.CFrame or R.CFrame
local T, Players, S = w.require("src/server/TradeTable.luau"), w.require("src/server/Players.luau"), w.require("src/server/HallSeats.luau")
local P, Q = Players.uid(p), Players.uid(q)
local bags = { [P] = { coins = 500, materials = { oak = 5 }, wands = {} }, [Q] = { coins = 90, materials = { willow = 5 }, wands = {} } }
local marks = { Table1 = CF.new(44, 3.1, 48), Trade1A = CF.new(44, 0, 44.8), Trade1B = CF.new(44, 0, 51.2), Case3 = CF.new(-29.4, 3.75, 16.2), View3 = CF.new(-25.6, 0, 16.2) }
S.init({ marker = function(name) return marks[name] end }, Players)
local Net = w.require("src/shared/Net.luau")
local act, last, on, fire = nil, {}, Net.on, Net.fire
Net.on = function(name, fn) if name == "Trade" then act = fn end return on(name, fn) end
Net.fire = function(pl, name, d, ...) if name == "Trade" then last[Players.uid(pl)] = d end return fire(pl, name, d, ...) end
T.saveOf = function(uid) return bags[uid] end
local good = true
T.write = function(new) if not good then return false end for k, v in new do bags[k] = v end return true end
T.show = S.show
T.init() T.start()
local seatOf = { [p] = marks.Trade1A, [q] = marks.Trade1B }
Players.root = function(x) return seatOf[x] end -- they stand at the table
T.sit(p, 1, marks.Trade1A.Position)
local c = p:GetAttribute("Chair")
ok(c and (c.Position - V.new(44, 0, 45)).Magnitude < 0.01 and c.LookVector.Z > 0.99, "his stool, facing the cloth")
ok(p:GetAttribute("SeatHeight") == 2.08 and not p:GetAttribute("Opposite"), "he sits on its top, alone")
T.sit(q, 1, marks.Trade1B.Position)
local d = q:GetAttribute("Chair")
ok(d and (d.Position - V.new(44, 0, 51)).Magnitude < 0.01 and d.LookVector.Z < -0.99, "the other stool")
ok(p:GetAttribute("Opposite") and q:GetAttribute("Opposite"), "both know they are two")
act(p, "lay", { kind = "coins", n = 50 }) w.run(1)
act(p, "seal", { rev = last[P].rev })
ok(p:GetAttribute("Hand") == "seal" and q:GetAttribute("Hand") == nil, "his seal goes down, not the other's")
local t0 = p:GetAttribute("HandAt")
act(q, "seal", { rev = last[Q].rev }) w.run(2)
ok(p:GetAttribute("Hand") == "seal", "no handshake before it is written")
w.run(2)
ok(p:GetAttribute("Hand") == "shake" and q:GetAttribute("Hand") == "shake" and p:GetAttribute("HandAt") > t0 and math.abs(p:GetAttribute("HandAt") - q:GetAttribute("HandAt")) < 0.05, "both shake, at one moment")
w.run(4) good = false
act(p, "lay", { kind = "coins", n = 20 }) w.run(1) act(p, "seal", { rev = last[P].rev }) act(q, "seal", { rev = last[Q].rev }) w.run(5)
ok(p:GetAttribute("Hand") == "seal", "a trade that was not written is not shaken on")
w.run(3)
T.rise(p)
for _, x in { p, q } do for _, a in { "Chair", "Opposite", "Hand", "HandAt", "SeatHeight" } do ok(x:GetAttribute(a) == nil, a .. " is gone when they get up") end end
-- the cases
local root = { Position = V.new(-25.9, 3, 16), CFrame = CF.lookAt(V.new(-25.9, 3, 16), V.new(-29.4, 3, 16.2)) }
local fake = { attrs = {} }
function fake:GetAttribute(k) return self.attrs[k] end
function fake:SetAttribute(k, v) self.attrs[k] = v end
S.init({ marker = function(name) return marks[name] end }, { list = function() return { fake } end, root = function() return root end })
ok(S.start() == 1, "the case is found")
S.step(10) ok(fake.attrs.AtCase == nil, "passing by is not looking")
S.step(11) ok(fake.attrs.AtCase == marks.Case3.Position, "stopped before the glass: he looks")
root = { Position = root.Position, CFrame = CF.lookAt(root.Position, root.Position + V.new(1, 0, 0)) }
S.step(12) ok(fake.attrs.AtCase == nil, "his back to it: no")
root = { Position = V.new(-10, 3, 16), CFrame = CF.lookAt(V.new(-10, 3, 16), V.new(-29, 3, 16)) }
S.step(13) S.step(15) ok(fake.attrs.AtCase == nil, "too far off: no")
-- the drawing
local H = w.require("src/client/HallPose.luau")
local e = { attrs = { a = {} }, s = { seed = 1, speed = 0 } }
function e.attrs:GetAttribute(k) return self.a[k] end
local stand = CF.new(44, 0, 44)
local function of(now, dt) return H.of(e, stand, now, dt or 0.1) end
local x, anim = of(0) ok(x == stand and anim == nil and e.hall == nil, "whoever does neither costs nothing")
e.attrs.a.Chair = c
local was = stand
for i = 1, 10 do x, anim = of(i / 10) ok((x.Position - was.Position).Magnitude < 0.6, "he slides onto the stool, no jump") was = x end
ok((x.Position - c.Position).Magnitude < 0.001 and anim == "tradesit", "he sits on it")
e.attrs.a.Hand, e.attrs.a.HandAt = "shake", 2
local _, a1, t1, look = of(2.5) ok(a1 == "tradeshake" and math.abs(t1 - 0.5) < 1e-6 and math.abs(look.Z - 50.6) < 0.01, "shakes, eyes on the face across")
_, a1 = of(5) ok(a1 == "tradesit", "and sits again")
e.attrs.a = {}
for i = 1, 10 do x, anim = of(5 + i / 10) end ok(x == stand and anim == nil, "up again, back where he stands")
e.attrs.a.AtCase = V.new(-29, 4, 16) _, a1 = of(7) ok(a1 == "casepeer", "bends to the glass") e.s.speed = 3 _, a1 = of(7.1) ok(a1 == nil, "not while he walks")
-- do the hands meet? Each of the four with each of the others, a stool either side
local Pose = require("../folk_pose")
local hands = {}
for i = 1, 4 do
	local M = Pose.new("mate" .. i, { attrs = { SeatHeight = 2.08 }, seed = 3 + i })
	M.s.lookAt = R.Vector3.new(0, 4.35, -5.6)
	M:play("tradesit") for _ = 1, 180 do M:step(1 / 60) end
	local b = M:solve()
	for _, s in { "HandR", "HandL" } do local y = b[s].Position.Y ok(y > 3.1 and y < 3.45, `mate{i} {s} lies on the cloth: {y}`) end
	ok(b.Hips.Position.Y > 2.2 and b.Hips.Position.Y < 2.6, "on the stool, not in it")
	M:play("tradeshake") local most, low, prev, lowT = 0, 9, nil, 0
	for f = 1, 150 do
		M:step(1 / 60) local g = M:solve() local h = g.HandR.Position
		if prev then most = math.max(most, (h - prev).Magnitude * 60) end prev = h
		if f == 66 then ok(g.HandL.Position.Y < 3.5, `mate{i}: the left hand floats: {g.HandL.Position.Y}`) end
		if f == 66 then hands[i] = { h, g.GripR.Position } end
		if g.HandL.Position.Y < low then low, lowT = g.HandL.Position.Y, f end
	end
	ok(low > 3.1, `mate{i}: the left hand goes through the cloth: {low}`)
	ok(most < 14, `mate{i}: no snatching ({most})`)
end
for i = 1, 4 do for j = i + 1, 4 do
	local a, b = (hands[i][1] + hands[i][2]) / 2, (hands[j][1] + hands[j][2]) / 2
	local far = (a - R.Vector3.new(-b.X, b.Y, -6 - b.Z)).Magnitude
	ok(far < 0.45, `mate{i} and mate{j} miss each other by {far}`)
end end
print(if bad == 0 then `away_hallseats: all good, {n} checks` else `away_hallseats: {bad} of {n} FAILED`)
process.exit(if bad == 0 then 0 else 1)
