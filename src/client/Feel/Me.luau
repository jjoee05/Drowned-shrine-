--!strict
-- Small shared lookups: my own record in the replicated state, and other modules that may be missing. Owner: controls.
local Players = game:GetService("Players")
local ClientState = require("../ClientState")
local Me = {}
-- players may be keyed by UserId or name
function Me.infoOf(p: Player): any
	local list = ClientState.data.players or {}
	return list[tostring(p.UserId)] or list[p.Name]
end
function Me.info(): any return Me.infoOf(Players.LocalPlayer :: Player) end
function Me.down(): boolean
	local i = Me.info()
	return i ~= nil and i.down == true
end
-- late, safe use of a sibling client module (avoids require cycles; silent if it is not there)
local loaded: { [string]: any } = {}
function Me.module(name: string): any
	if loaded[name] == nil then
		local root = (script.Parent :: Instance).Parent :: Instance
		local s = root:FindFirstChild(name)
		if not s then return nil end
		local req: any = require
		local ok, m = pcall(function() return req(s) end)
		if not ok then warn(`[Feel] {name}: {m}`) end
		loaded[name] = if ok and type(m) == "table" then m else false
	end
	return loaded[name] or nil
end
function Me.sound(name: string, where: any?, opts: any?)
	local a: any = Me.module("Audio")
	if a then a.play(name, where, opts) end
end
function Me.fx(name: string, where: any, params: any?)
	local f: any = Me.module("FX")
	if f and f.play then f.play(name, where, params) end
end
return Me
