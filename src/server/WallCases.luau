--!nonstrict
-- THE WAND WALL, server side: whose case is whose, and which wand hangs in it. Owner: hands. The look is client/HallCase, the page is UI/Case.
-- The hall (server/Hall, nights) gives it:
--   Cases.saveOf = fn(uid) → that player's save as it is now, or nil      Cases.keep = fn(uid, wandId) → remembers the choice in his save (save.case); may refuse with false
-- and calls:
--   Cases.init()    Cases.place(list, best?)   list = the cases' marks in order, best = up to three plinths: { Part }, looking out of the glass (world/Hall: Case1-12 and Plinth1-3)
--   Cases.take(player) → number?   he gets the first free case and keeps it until Cases.drop(player)      Cases.refresh()   after a trade, a sale, a new rank
-- Nobody has chosen yet: his best wand hangs there, so the wall is never a row of empty glass. A wand that has left his save leaves the case with it.
-- Net "Case" → client: ("wall", { [i] = { uid, name, rank, wand, best } }), ("open", { i, mine, own })      client → ("put", wandId)
local RS = game:GetService("ReplicatedStorage")
local Net = require(RS.Shared.Net)
local Prompt = require(RS.Shared.Prompt)
local Players = require("./Players")
local Cases: any = { saveOf = nil, keep = nil, rank = nil } -- rank = fn(uid) → "Journeyman"
local marks: { BasePart }, plinths: { BasePart } = {}, {}
local owner: { [number]: string }, caseOf: { [string]: number } = {}, {}
local sent, last = "", {} :: { [string]: number }
Cases.BEST = 100 -- plinths are numbered from 101
local function save(uid) return Cases.saveOf and Cases.saveOf(uid) or nil end
local function better(a, b) -- a fixed order: two equal wands never change places
	if (a.grade or 0) ~= (b.grade or 0) then return (a.grade or 0) > (b.grade or 0) end
	return tostring(a.id) < tostring(b.id)
end
function Cases.shown(uid): any
	local s = save(uid)
	if not s then return nil end
	local all = s.wands or {}
	if s.case and all[s.case] then return all[s.case] end
	local top
	for _, w in all do if not top or better(w, top) then top = w end end
	return top
end
function Cases.wall(): { [string]: any }
	local r, list = {}, {}
	for i, uid in owner do
		local p, w = Players.byUid(uid), Cases.shown(uid)
		local e = { uid = uid, name = p and p.DisplayName or "?", rank = Cases.rank and Cases.rank(uid) or nil, wand = w }
		r[tostring(i)] = e
		if w then table.insert(list, { e = e, i = i }) end
	end
	table.sort(list, function(a, b)
		if (a.e.wand.grade or 0) ~= (b.e.wand.grade or 0) then return better(a.e.wand, b.e.wand) end
		return a.i < b.i
	end)
	for k = 1, math.min(#plinths, #list) do
		local e = table.clone(list[k].e)
		e.best = k
		r[tostring(Cases.BEST + k)] = e
	end
	return r
end
local function sig(w)
	local t = {}
	for k, e in w do table.insert(t, `{k}:{e.uid}:{e.name}:{e.rank}:{e.wand and e.wand.id}:{e.wand and e.wand.grade}`) end
	table.sort(t)
	return table.concat(t, "|")
end
function Cases.refresh(force: boolean?)
	local w = Cases.wall()
	local s = sig(w)
	if s == sent and not force then return end
	sent = s
	Net.all("Case", "wall", w)
end
function Cases.take(player): number?
	local uid = tostring(player.UserId)
	local i = caseOf[uid]
	if not i then
		for k = 1, #marks do if not owner[k] then i = k break end end
		if i then owner[i], caseOf[uid] = uid, i end
	end
	Cases.refresh(true) -- he has seen none of it yet
	return i
end
function Cases.drop(player)
	local uid = tostring(player.UserId)
	local i = caseOf[uid]
	last[uid] = nil
	if i then owner[i], caseOf[uid] = nil, nil end
	Cases.refresh()
end
local function open(player, i: number)
	local uid = tostring(player.UserId)
	local mine = owner[i] == uid
	local own = nil
	if mine then
		own = {}
		for _, w in (save(uid) or {}).wands or {} do table.insert(own, w) end
		table.sort(own, better)
		for k = #own, 61, -1 do own[k] = nil end -- sixty are enough to choose from
	end
	Net.fire(player, "Case", "open", { i = i, mine = mine, own = own })
end
function Cases.place(list: { BasePart }, best: { BasePart }?)
	marks, plinths = list, best or {}
	local function tag(m, i) m:SetAttribute("Case", i) game:GetService("CollectionService"):AddTag(m, "WandCase") end
	for i, m in list do tag(m, i) end
	for k, m in plinths do tag(m, Cases.BEST + k) end
	for i, m in list do Prompt.make(m, { action = "Look closer", object = "Case", dist = 8, name = "CasePrompt" }, function(p) if owner[i] then open(p, i) end end) end
	for k, m in plinths do Prompt.make(m, { action = "Look closer", object = "Best in the hall tonight", dist = 9, name = "CasePrompt" }, function(p) open(p, Cases.BEST + k) end) end
end
function Cases.init()
	Net.on("Case", function(player, a, id)
		if a ~= "put" or type(id) ~= "string" or #id > 40 then return end
		local uid = tostring(player.UserId)
		local i, s, t = caseOf[uid], save(uid), os.clock()
		if not i or not s or not (s.wands or {})[id] or t - (last[uid] or -9) < 0.2 then return end
		last[uid] = t
		if Cases.keep and Cases.keep(uid, id) == false then return end
		Cases.refresh()
	end)
end
return Cases
