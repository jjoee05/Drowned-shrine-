--!nocheck
-- lune run tools/day_swishnum [who] [wind] : the swish in numbers, 30 a second: how fast hand, tip, head, chest and feet go, who starts first, the worst jolt. A film is judged by eye; a slide or a jolt is found here. Owner: day.
local process, R = require("@lune/process"), require("@lune/roblox")
local Pose = require("./folk_pose")
local who, wind = process.args[1] or "hob", tonumber(process.args[2]) or 1.4
local P = Pose.new(who, { attrs = { Holding = "wand", Wind = wind, Hold = 2.4 } })
P.s.lookAt = R.Vector3.new(0.4, 5, -7)
local dt = 1 / 60
P:play("take")
for _ = 1, 96 do P:step(dt) end
P:play("swish")
local last, lastv, rows, worst = nil, {}, {}, {}
local NAMES = { "Head", "Chest", "Hips", "UArmR", "HandR", "TIP", "HandL", "FootR", "FootL" }
local first = {}
for f = 0, math.floor((wind + 4) * 60) do
	P:step(dt)
	local w, now = P:solve(), {}
	for _, n in NAMES do if w[n] then now[n] = w[n] end end
	now.TIP = w.GripR * R.CFrame.new(0, 0, -1.82)
	if last then
		local row = { t = f / 60 - wind - 0.4 }
		for n, c in now do
			local v = (c.Position - last[n].Position) / dt
			local _, a = (last[n]:Inverse() * c):ToAxisAngle()
			row[n], row[n .. "a"] = v.Magnitude, math.deg(math.abs(a)) / dt
			if lastv[n] then local j = (v - lastv[n]).Magnitude / dt if j > (worst[n] and worst[n][1] or 0) then worst[n] = { j, row.t } end end
			lastv[n] = v
		end
		table.insert(rows, row)
	end
	last = now
end
print("   t   head°/s chest°/s hips°/s  hand  tip   footR footL")
for i = 1, #rows, 4 do local r = rows[i] print(string.format("%6.2f %6.0f %6.0f %6.0f  %6.1f %6.1f  %5.2f %5.2f", r.t, r.Heada or 0, r.Chesta or 0, r.Hipsa or 0, r.HandR or 0, r.TIP or 0, r.FootR or 0, r.FootL or 0)) end
for n, w in worst do print(string.format("worst jolt %-6s %7.0f studs/s2 at %.2f", n, w[1], w[2])) end
