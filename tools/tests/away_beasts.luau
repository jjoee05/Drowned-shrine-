--!nocheck
-- lune run tools/tests/away_beasts : every movement of the big beasts runs on their new skeletons (beasts/*.py must have been run), nothing breaks or flies off. Owner: creatures chat
local fs, process, serde = require("@lune/fs"), require("@lune/process"), require("@lune/serde")
local ALL = {
	dragon = "sleep wake idle listen stalk walk roar takeoff fly glide dive hover land breathe tailswipe bite hurt fall grounded rise climb dying spared",
	unicorn = "graze idle alert walk approach startle bolt paw rear charge bow touch sleep rise snared limp hurt down",
	phoenix = "huddle flicker hop rebirth idle walk call give bow sleep takeoff fly glide hover land",
	troll = "idle sit walk block talk riddle think listen laugh sad happy sniff sleep startled ouch offer take eat wave point angry roar slam throw hurt fall stuck bow down",
	serpent = "swim dive surface idle listen roar lunge hurt coil trapped calm sink",
	bark_wight = "idle walk run windup attack leap hurt stunned die burst rise sleep bow",
	walking_tree = "rooted frozen uproot idle creep run reach lash plant hurt offer die",
}
local n, bad = 0, 0
for who, list in ALL do
	if not fs.isFile(`build/{who}_skel.json`) then print("no skeleton for " .. who) continue end
	for anim in string.gmatch(list, "%S+") do
		n += 1
		local v = ({ walk = 5, run = 10, creep = 5, bolt = 24, charge = 24, fly = 25, glide = 25, swim = 14, stalk = 6, limp = 2, hop = 2 })[anim] or 0
		local r = process.exec("../bin/lune", { "run", "tools/pose", who, anim, "0.05,0.4,0.9,1.6,2.6", `\{"Speed":{v}}` }, { env = { BEAST = "1", SKEL = `build/{who}_skel.json` } })
		local why
		if not r.ok then why = string.sub(r.stderr, 1, 160) else
			for _, w in serde.decode("json", string.match(r.stdout, "([^\n]*)\n*$")) do
				for b, c in w do for j = 1, 12 do if c[j] ~= c[j] or math.abs(c[j]) > 400 then why = `{b} is lost` end end end
			end
		end
		if why then bad += 1 print(`FAIL {who} {anim}: {why}`) end
	end
end
print(`away_beasts: {n - bad}/{n} passed`)
if bad > 0 then process.exit(1) end
