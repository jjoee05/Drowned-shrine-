--!nocheck
-- lune run tools/folk_signshot <in.json> <out.json> : Hollow signs (client/Anim/folk_sign) with the board, the pen and the ink in his hands, for tools/folk_film.mjs --pose tools/folk_signshot. in = [{ who, anim = "stamped", times, sheet = json of the board's pieces }]. Owner: characters.
local fs, serde, process, R = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox")
local V3, CF = R.Vector3.new, R.CFrame.new
local Pose = require("./folk_pose")
local Plan, Sign = Pose.load("src/client/Anim/day_sheet.luau"), Pose.load("src/client/Anim/folk_sign.luau")
local PEN = { { 0.000, 0.075, 0.016, "#8d8a86" }, { 0.070, 0.090, 0.036, "#d8c9a4" }, { 0.155, 0.240, 0.026, "#d8c9a4" } }
local all, worst = {}, 0
for _, q in serde.decode("json", fs.readFile(process.args[1])) do
	local P = Pose.new(q.who, q)
	P.s.lookAt = V3(0.4, 5, -7)
	P:play("idle")
	for _ = 1, 60 do P:step(1 / 60) end
	P:play("stamp")
	while P.t < 1 + Plan.SHOWN do P:step(1 / 60) end
	P:play("stamped")
	local t, frames = Plan.SHOWN, {}
	local sheet = if q.sheet then serde.decode("json", fs.readFile(q.sheet)) else { pieces = {} }
	for _, want in q.times do
		while t < want do P:step(1 / 60) t += 1 / 60 end
		local w, out = P:solve(), {}
		local board = Plan.place(w.HandL, w.HandR, CF(), t)
		local function put(c, size, color, p) table.insert(out, { c = { c:GetComponents() }, z = size, k = color, p = p }) end
		for _, p in sheet.pieces do
			if p.bone == "Root" and not (string.match(p.id, "^star_") and tonumber(string.sub(p.id, 6)) >= 4) then put(board * CF(p.pos[1], p.pos[2], p.pos[3]), nil, if p.id == "mark" or string.match(p.id, "^star_") then "#7a1f24" else p.color, p.p) end
		end
		for _, i in Sign.ink do if t >= i[4] then put(board * R.CFrame.lookAt((i[1] + i[2]) / 2, i[2]), { i[3], 0.004, (i[2] - i[1]).Magnitude + i[3] * 0.7 }, "#1c2a4a") end end
		local fist = w.HandR * V3(0, -0.12, 0)
		local h = board:PointToObjectSpace(fist)
		if q.who == "hollow" and Sign.busy(t) > 0.05 then
			local nib = board * Sign.tip(t)
			local pen = R.CFrame.lookAt(nib, nib + (w.Index1R.Position:Lerp(w.Thumb2R.Position, 0.35) + w.HandR.ZVector * -0.03 - nib).Unit, board.UpVector)
			for _, x in PEN do put(pen * CF(0, 0, -(x[1] + x[2] / 2)), { x[3], x[3], x[2] }, x[4]) end
			if t > Sign.FROM and t < Sign.OFF then worst = math.max(worst, ((h - Sign.tip(t)) - Sign.GRIP).Magnitude) end
			local tip = board:PointToObjectSpace(w.Index2R * V3(0, -0.20, 0)) - Sign.tip(t)
			local web = board:PointToObjectSpace(w.Index1R.Position) - Sign.tip(t)
			print(string.format("   finger tip %.2f %.2f %.2f   knuckle %.2f %.2f %.2f", tip.X, tip.Y, tip.Z, web.X, web.Y, web.Z))
			print(string.format("t %.2f fist from the nib %.2f %.2f %.2f", t, h.X - Sign.tip(t).X, h.Y - Sign.tip(t).Y, h.Z - Sign.tip(t).Z))
		end
		local f = { _things = out }
		for n, c in w do f[n] = { c:GetComponents() } end
		table.insert(frames, f)
	end
	table.insert(all, frames)
end
print(string.format("furthest his fist is from where it should be: %.2f", worst))
fs.writeFile(process.args[2], serde.encode("json", all))
