--!nonstrict
-- A TRADE IS TWO SAVES AND HAPPENS ONCE. Owner: hands. Roblox cannot write two saves in one go, so ONE small record decides, and both saves follow it:
--   1. both saves get a slip of paper: pending = { id, data = what this save will be } (their real data is untouched)
--   2. the record "trade_<id>" is written: "yes". From that moment the trade has happened, whatever breaks afterwards
--   3. both saves take over what is on their slip
-- Whoever opens a save with a slip in it asks the record. Is there none, he writes "no" himself, and then nobody can ever write "yes": a server that was asleep wakes up too late.
-- Receipt.settle(store, rec) → must be called on everything read from the store, before it is used (Save.load, HallSaves). May yield; an error means: not now, try again.
local Receipt = {}
function Receipt.key(id: string) return "trade_" .. id end
-- the first answer stands for ever. Returns the answer that stands
function Receipt.decide(store, id: string, answer: string): string
	local stands = nil
	store:UpdateAsync(Receipt.key(id), function(old)
		stands = if type(old) == "string" then old else answer
		return stands
	end)
	if stands == nil then error("no answer from the store") end
	return stands
end
-- rec = { data, lock, pending? } as read. Returns the data that counts, and whether there was a slip
function Receipt.settle(store, rec: any): (any, boolean)
	local p = rec and rec.pending
	if type(p) ~= "table" or type(p.id) ~= "string" then return rec and rec.data, false end
	if rec.data and rec.data.lastTrade == p.id then return rec.data, true end -- done already, only the slip is left
	if Receipt.decide(store, p.id, "no") == "yes" then return p.data, true end
	return rec.data, true
end
return Receipt
