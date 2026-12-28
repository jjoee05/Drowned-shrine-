--!nonstrict
-- What the night missions say (mission-specific lines and objectives; anything missing falls back to Story/Jobs goals). Owner: missions.
-- Lines.get("oak.knock", vars, rng) → string ("" if unknown)     Lines.goal(missionId, step, vars) → objective line     {name} in a text is filled from vars
local Story = game:GetService("ReplicatedStorage").Shared:FindFirstChild("Story")
local Lines = {}
local function story(name)
	local m = Story and Story:FindFirstChild(name)
	if not m then return nil end
	local ok, r = pcall(require, m)
	return ok and r or nil
end
local Jobs = story("Jobs")
local T: any = {}
Lines.text = T
-- T.oak: in Missions/oak itself
function Lines.fill(s, vars)
	return (string.gsub(s, "{(%w+)}", function(k) return if vars and vars[k] ~= nil then tostring(vars[k]) else "" end))
end
local function num(rng) return if type(rng) == "function" then rng() elseif rng ~= nil then rng:NextNumber() else math.random() end
function Lines.get(key, vars, rng)
	local m, k = string.match(key, "^([^%.]+)%.(.+)$")
	local v = T[m] and T[m][k]
	if v == nil then return "" end
	if type(v) == "table" then v = v[math.min(#v, 1 + math.floor(num(rng) * #v))] end
	return Lines.fill(v, vars)
end
function Lines.goal(id, step, vars)
	local g = T[id] and T[id].goals and T[id].goals[step]
	if g then return Lines.fill(g, vars) end
	local s = Jobs and Jobs.goal and Jobs.goal(id, step) or ""
	return if s ~= "" then s else "Finish the job, then head for the lantern"
end
return Lines
