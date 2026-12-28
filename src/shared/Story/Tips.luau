--!strict
-- LOADING / TITLE TIPS (pure). Owner: writer. Tips.list = {string}; Tips.pick(rng, chapter) -> string. Entries may be {chapter=n, text=...} (only from that chapter).
local Util = require("./Util")
local Tips = {}
Tips.list = { "One odd thing is a person. Two odd things is a pattern.", "Oak forgives a heavy hand. Birch keeps a diary." } :: { any }
function Tips.pick(rng: any, chapter: number?): string
	local pool: { string } = {}
	for _, t: any in Tips.list do
		if type(t) == "string" then table.insert(pool, t) elseif t.chapter <= (chapter or 1) then table.insert(pool, t.text) end
	end
	return Util.pick(rng, pool)
end
return Tips
