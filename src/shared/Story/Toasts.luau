--!strict
-- TOASTS + OBJECTIVES (pure). Owner: writer.
-- Toasts.list[key] = { text (may hold {vars}), tone="good"|"bad"|"info", icon? }   Toasts.get(key, vars) -> {text,tone,icon}  ready for Net "Toast"
-- Toasts.objective[key] = one-line objective for State.objective;   Toasts.goal(key, vars) -> string
local Util = require("./Util")
local Toasts = {}
Toasts.list = { sold = { text = "Sold {wand} for {coins}", tone = "good", icon = "coin" }, exploded = { text = "{player} has made a noise instead of a wand", tone = "bad", icon = "soot" } } :: { [string]: any }
Toasts.objective = { dawn = "Make wands, then ring the bell to open", day = "Serve the queue" } :: { [string]: string }
function Toasts.get(key: string, vars: { [string]: any }?): any
	local t = Toasts.list[key]
	return if t then { text = Util.fill(t.text, vars), tone = t.tone, icon = t.icon } else { text = "", tone = "info" }
end
function Toasts.goal(key: string, vars: { [string]: any }?): string return Util.fill(Toasts.objective[key] or "", vars) end
return Toasts
