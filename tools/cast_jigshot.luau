--!nocheck
-- lune run tools/cast_jigshot <in.json> <out.json> : Fitch with his fiddle, and whoever dances to it (Shared/Jig), for tools/folk_film.mjs --pose tools/cast_jigshot. in = [{who, anim = jigplay|jig|jigclap, times, seed}]. Owner: cast
local fs, serde, process, R = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox")
local CF = R.CFrame.new
local Pose = require("./folk_pose")
local Plan = Pose.load("src/shared/Jig.luau")
local all = {}
local geo = { fiddle = serde.decode("json", fs.readFile("build/geo/cast_fiddle.json")), bow = serde.decode("json", fs.readFile("build/geo/cast_bow.json")) }
for _, q in serde.decode("json", fs.readFile(process.args[1])) do
	local P = Pose.new(q.who, q)
	P:play("idle")
	for _ = 1, 60 do P:step(1 / 60) end
	P:play(q.anim)
	local t, frames = 0, {}
	for _, want in q.times do
		while t < want do P:step(1 / 60) t += 1 / 60 end
		local w, out = P:solve(), {}
		if q.anim == "jigplay" then
			local fiddle, bow = Plan.place(w.HandL, w.HandR, w.Neck, CF())
			for n, at in { fiddle = fiddle, bow = bow } do
				for _, p in geo[n].pieces do
					table.insert(out, { c = { (at * CF(p.pos[1], p.pos[2], p.pos[3])):GetComponents() }, k = p.color, p = p.p })
				end
			end
		end
		local f = { _things = if #out > 0 then out else nil }
		for n, c in w do f[n] = { c:GetComponents() } end
		table.insert(frames, f)
	end
	table.insert(all, frames)
end
fs.writeFile(process.args[2], serde.encode("json", all))
