--!nonstrict
-- Opens, closes and feeds the panels. Owner: panels.
--   UI.open(name, data) · UI.close(name?) · UI.isOpen(name?) → bool · UI.current → name | nil · UI.busy() → true while a panel or a story scene holds the controls
--   UI.changed:Connect(fn(name|nil))   names: Title Customer Workbench Bench Reveal Certificate Catalogue Jobs Newspaper Journal Map Pause Ending   ("Craft" = Workbench, "Papers" = Customer on its papers)
--   UI.assist (0 | 1) "steady hands": easier bench games · UI.setAssist(on)
-- A panel module is function(ui, data) → { root = Frame, first = button?, style?, context = "ui"|"craft", full = bool (hides the world's Hud), dim = 0..1,
--   update(patch)?, action(name)?, back()? → true if it dealt with B itself, closing(done)? , destroy()? }
--   ui = { canvas, gui, data (ClientState.data), send(name, ...), close(), open(name, data), bin (cleaned when the panel goes), me = uid, UI, assist() }
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local ClientState = require("./ClientState")
local Theme = require("@self/Theme")
local new = Theme.new
local UI = { current = nil, assist = 0, changed = Signal.new(), canvas = nil }
local modules = {
	Title = "Title", Customer = "Customer", Workbench = "Workbench", Bench = "Bench", Split = "Split", Melt = "Melt", Reveal = "Reveal", Certificate = "Certificate", Catalogue = "Catalogue", Jobs = "Jobs",
	Newspaper = "Newspaper", GuildLetter = "GuildLetter", GreatWindow = "GreatWindow", Journal = "Journal", Map = "Map", Pause = "Pause", Ending = "Ending", Trade = "Trade", Case = "Case", Board = "Board", RankUp = "RankUp", Ask = "Ask", Person = "Person", Greet = "Greet", Commissions = "Commissions",
}
local alias = { Craft = "Workbench", Papers = "Customer", JobBoard = "Jobs", Settings = "Pause" }
-- phases in which a panel may stay up; nil = any but Title and Ending
local phases = {
	Title = { Title = true }, Ending = { Ending = true }, Customer = { Day = true, Closing = true, Dawn = true }, Workbench = { Dawn = true, Day = true, Closing = true }, Bench = { Dawn = true, Day = true, Closing = true },
	Split = { Dawn = true }, Melt = { Dawn = true }, Certificate = { Closing = true, Dawn = true }, Catalogue = { Closing = true, Dawn = true, Day = true }, Jobs = { Night = true, Closing = true }, Pause = { Title = true, Dawn = true, Day = true, Closing = true, Night = true, Finale = true, Ending = true },
}
local cur, curName = nil, nil -- the panel that holds the controls
local parked = nil -- a panel waiting behind a story scene
local gui, canvas, veil, dim, blur
local mods = {}
local function optional(name) -- another owner's client module, if it is there
	if mods[name] == nil then
		local m = script.Parent:FindFirstChild(name)
		local ok, r = pcall(function() return m and require(m) end)
		mods[name] = ok and r or false
	end
	return mods[name]
end
UI.optional = optional
local function allowed(name)
	local ph = ClientState.data.phase or "Title"
	if ph == "Demo" then return name ~= "Title" and name ~= "Ending" end -- the demo may open anything (server/Demo)
	local p = phases[name]
	if p then return p[ph] == true end
	return ph ~= "Title" and ph ~= "Ending"
end
local held, hudHidden = false, false
local function grab(on, context, full, amount)
	local Controls, Camera, Hud = optional("Controls"), optional("Camera"), optional("Hud")
	if on then
		if Controls and Controls.setContext then Controls.setContext(context or "ui") end
		if Camera and Camera.setUIMode then Camera.setUIMode(true, "panel") end
	elseif held then
		if Controls and Controls.setContext and (Controls.context == "ui" or Controls.context == "craft") then Controls.setContext("play") end
		if Camera and Camera.setUIMode then Camera.setUIMode(false, "panel") end
	end
	local hide = on and full == true
	if Hud and Hud.show and hide ~= hudHidden then
		hudHidden = hide
		pcall(Hud.show, not hide)
	end
	held = on
	dim(on and (amount or 0) > 0, amount)
	if blur then
		blur.Enabled = true
		Theme.tween(blur, 0.3, { Size = if on and (amount or 0) > 0.3 then 16 else 0 })
	end
end
local function report(name, what, err) warn(`[UI] {name} {what}: {err}`) end
-- On a phone the pages stand under Roblox's bar: it lay over every title and every tab (Jamie's phone, 2 Jan), and a tap there never reached us. These take the whole glass: their top left is empty
local WHOLE = { Bench = true, Title = true, Reveal = true, Ending = true, Customer = true, Workbench = true }
local page
local function under() -- the canvas less the bar
	local _, bar = Theme.pills(canvas)
	if bar == 0 then return canvas end
	if not page or page.Parent ~= canvas then
		page = new("Frame", { Name = "Page", BackgroundTransparency = 1, Parent = canvas })
		local function fit() local _, b = Theme.pills(canvas) page.Position, page.Size = UDim2.fromOffset(0, b), UDim2.fromOffset(canvas.Size.X.Offset, canvas.Size.Y.Offset - b) end
		canvas:GetPropertyChangedSignal("Size"):Connect(fit)
		page:SetAttribute("Fit", true)
		fit()
	end
	return page
end
local function build(name, data)
	if type(mods["@" .. name]) ~= "function" then
		local m = script:FindFirstChild(modules[name])
		if not m then error("no panel module " .. name) end
		mods["@" .. name] = require(m)
	end
	local ui = { canvas = if WHOLE[name] then canvas else under(), gui = gui, data = ClientState.data, bin = Theme.bin(), me = tostring(Players.LocalPlayer.UserId), UI = UI, name = name }
	ui.send = function(n, ...) Net.send(n, ...) end
	ui.open = function(n, d) UI.open(n, d) end
	ui.assist = function() return UI.assist end
	ui.optional = optional
	local p
	ui.close = function()
		if cur == p and p then UI.close(name) end
	end
	p = mods["@" .. name](ui, data or {})
	p.ui, p.name = ui, name
	return p
end
local function drop(p, quiet)
	if not p or p.gone then return end
	p.gone = true
	if p.token then Theme.popFocus(p.token) end
	local function fin()
		p.ui.bin:clean()
		if p.destroy then
			local ok, e = pcall(p.destroy)
			if not ok then report(p.name, "destroy", e) end
		end
		if p.root then p.root:Destroy() end
	end
	if p.closing then
		local ok, e = pcall(p.closing, fin)
		if not ok then
			report(p.name, "closing", e)
			fin()
		end
	else
		Theme.close(p.root, p.style, fin, quiet)
	end
end
function UI.isOpen(name)
	if name then
		name = alias[name] or name
		return curName == name or (parked ~= nil and parked.name == name)
	end
	return cur ~= nil
end
function UI.panel() return cur end -- the open panel's own table (tests)
function UI.busy() return cur ~= nil or UI.sceneUp == true end
function UI.open(name, data)
	local asked = name
	name = alias[name] or name
	if not modules[name] then return report(tostring(name), "open", "unknown panel") end
	if not canvas or not allowed(name) then return nil end
	if asked == "Papers" then data = { tab = "papers" } end
	if curName == name then
		if cur.reopen then cur.reopen(data or {}) end
		return cur
	end
	-- never pull the bench or the title away under somebody's hands
	if cur and (curName == "Bench" or curName == "Title") and name ~= "Reveal" and name ~= "Pause" and allowed(curName) then return nil end
	if parked and name ~= "Pause" then
		drop(parked, true)
		parked = nil
	end
	local ok, p = pcall(build, name, data)
	if not ok then
		report(name, "failed", p)
		return nil
	end
	if name ~= "Bench" and p.root and p.root:FindFirstChild("Close", true) then -- whatever can be closed has the same word in the same place; on glass the small cross goes (it stood under the menu button)
		local okL, e = pcall(function()
			local x = p.root:FindFirstChild("Close", true)
			local lv = Theme.leave(canvas, canvas, function() if cur == p then if not (p.back and p.back()) then UI.close(name) end end end)
			lv.Visible = Theme.device() == "touch" -- with a pad or a mouse the cross says it, with its key beside it
			x.Visible = not lv.Visible
			p.root.Destroying:Connect(function() lv:Destroy() end)
			p.root:GetPropertyChangedSignal("Visible"):Connect(function() lv.Visible = p.root.Visible and Theme.device() == "touch" end)
			p.leaveButton = lv
		end)
		if not okL then report(name, "leave", e) end
	end
	local old = cur
	cur, curName, UI.current = p, name, name
	if old then drop(old, true) end
	Theme.sound(p.openSound or "open")
	if not p.selfOpen then Theme.open(p.root, p.style, true) end
	p.token = Theme.pushFocus(p.root, p.first)
	grab(true, p.context, p.full, p.dim)
	UI.changed:Fire(name)
	return p
end
function UI.close(name)
	if name then name = alias[name] or name end
	if parked and (name == nil or parked.name == name) then
		drop(parked, true)
		parked = nil
	end
	if not cur or (name and curName ~= name) then return end
	local p = cur
	cur, curName, UI.current = nil, nil, nil
	drop(p)
	if not UI.sceneUp then grab(false) end
	UI.changed:Fire(nil)
end
-- a story scene takes the stage: the panel steps back and returns afterwards. Dialogue.luau calls these.
function UI.sceneStart()
	if UI.sceneUp then return true end
	if cur and (curName == "Bench" or curName == "Reveal" or curName == "Title" or curName == "Pause" or curName == "Certificate") then return false end -- only listen in
	UI.sceneUp = true
	if cur then
		parked = cur
		if cur.token then Theme.popFocus(cur.token) end
		cur.token = nil
		cur.root.Visible = false
		cur, curName, UI.current = nil, nil, nil
	end
	grab(true, "ui", false, 0)
	return true
end
function UI.sceneEnd()
	if not UI.sceneUp then return end
	UI.sceneUp = false
	local p = parked
	parked = nil
	if p and not p.gone and allowed(p.name) then
		cur, curName, UI.current = p, p.name, p.name
		p.root.Visible = true
		Theme.open(p.root, p.style, true)
		p.token = Theme.pushFocus(p.root, p.first)
		grab(true, p.context, p.full, p.dim)
	else
		if p then drop(p, true) end
		if not cur then grab(false) end
	end
end
function UI.setAssist(on)
	UI.assist = if on then 1 else 0
	local S = optional("Settings")
	if S then pcall(S.set, "craftAssist", on == true) end
end
local function readSettings()
	local S = optional("Settings")
	if not S then return end
	local ok, v = pcall(S.get, "craftAssist")
	if ok then UI.assist = if v then 1 else 0 end
	local ok2, sh = pcall(S.get, "shake")
	Theme.calm = ok2 and type(sh) == "number" and sh <= 0.05
	local ok3, ts = pcall(S.get, "textSize")
	Theme.textScale = if ok3 and type(ts) == "number" then ts else 1
end
local function onPhase(ph)
	if curName and not allowed(curName) then
		if cur.forced then pcall(cur.forced) end
		UI.close(curName)
	end
	if parked and not allowed(parked.name) then
		drop(parked, true)
		parked = nil
	end
	if ph == "Title" then
		UI.open("Title")
	elseif ph == "Ending" then
		task.delay(UI.endingWait or 1.5, function()
			if ClientState.data.phase == "Ending" then UI.open("Ending", UI.endingData) end
		end)
	end
end
function UI.init()
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	local back = new("ScreenGui", { Name = "PanelsBack", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 19, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ScreenInsets = Enum.ScreenInsets.None, Parent = pg })
	veil, dim = Theme.vignette(back)
	veil.Active = false
	gui = new("ScreenGui", { Name = "Panels", ResetOnSpawn = false, DisplayOrder = 20, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, ClipToDeviceSafeArea = false, Parent = pg })
	canvas = Theme.canvas(gui)
	UI.canvas, UI.gui = canvas, gui
	blur = new("BlurEffect", { Name = "PanelBlur", Size = 0, Enabled = false, Parent = Lighting })
	readSettings()
	local S = optional("Settings")
	if S and S.changed then S.changed:Connect(readSettings) end
	local Dialogue = require("@self/Dialogue")
	Dialogue.init(UI)
	local Controls = optional("Controls")
	if Controls and Controls.pressed then
		Controls.pressed:Connect(function(a)
			if Dialogue.action(a) then return end
			if (a == "Journal" or a == "Map") and ClientState.data.phase == "Hall" and not cur then -- they would show this server's empty shop, not his
				local H = optional("Hud")
				if H and H.toast then H.toast({ text = if a == "Map" then "The carriage door takes you home." else "The notebook is at home, on the bench.", tone = "info", icon = "bell" }) end
				return
			end
			if (a == "Journal" or a == "Map") and not cur and not require(game:GetService("ReplicatedStorage").Shared.FirstDay).shows(ClientState.data).book then return end -- the first day: the book comes tomorrow
			if a == "Pause" then
				if curName == "Pause" then UI.close("Pause") elseif curName ~= "Bench" and curName ~= "Title" and not UI.sceneUp then UI.open("Pause") end
			elseif a == "Journal" then
				if curName == "Journal" then UI.close("Journal") elseif not cur and not UI.sceneUp then UI.open("Journal") end
			elseif a == "Map" then
				if curName == "Map" then UI.close("Map") elseif not cur and not UI.sceneUp then UI.open("Map") end
			elseif cur then
				local p = cur
				if a == "Back" then
					local ok, used = pcall(function() return p.back and p.back() end)
					if ok and not used then UI.close(p.name) end
				elseif p.action then
					local ok, e = pcall(p.action, a)
					if not ok then report(p.name, "action", e) end
				end
			end
		end)
	end
	task.defer(function() -- the notebook has to hear private clues before the counter is opened for the first time
		if mods["@Customer"] then return end
		local ok, m = pcall(function() return require(script:FindFirstChild("Customer")) end)
		if ok and type(m) == "function" then mods["@Customer"] = m end
	end)
	Net.on("Open", function(name, data) UI.open(name, data) end)
	Net.on("Trade", function(v) -- the trading table in the Guild Hall (server/TradeTable)
		if not v then
			if curName == "Trade" then
				cur.cleared = true
				UI.close("Trade")
			end
		elseif curName == "Trade" then cur.view(v) else UI.open("Trade", v) end
	end)
	Net.on("Board", function(v) -- the noticeboard in the Guild Hall (server/HallBoard)
		if not v then return UI.close("Board") end
		if curName == "Board" then cur.view(v) else UI.open("Board", v) end
	end)
	Net.on("Window", function(v) if curName == "GreatWindow" then cur.view(v) end end) -- a stand of the Great Window (server/WindowDesk)
	Net.on("Commission", function(v) -- the orders on the Guild's board (server/CommissionDesk)
		if curName == "Commissions" then cur.view(v) elseif v.open then UI.open("Commissions", v) end
	end)
	Net.on("CraftBegin", function(job)
		if curName == "Bench" and cur.more and cur.more(job) then return end
		local door = script.Parent:FindFirstChild("BenchDoor") -- one leans over the bench one stands at (day); it opens it in the dark
		if door then require(door).enter(function() UI.open("Bench", job) end) else UI.open("Bench", job) end
	end)
	Net.on("CraftReveal", function(r)
		if type(r) ~= "table" then return end
		if curName == "Bench" and cur.reveal and cur.reveal(r) then return end
		-- everybody is told, but only those who made it stop what they are doing to look
		local mine = false
		for _, n in string.split(r.by or "", " & ") do if n == Players.LocalPlayer.DisplayName then mine = true end end
		if cur and not mine then return end
		local bench = curName == "Bench"
		if not UI.open("Reveal", r) and bench and curName == "Bench" then UI.close("Bench") end -- nothing to show it on: at least give the hands back
	end)
	Net.on("Certificate", function(c)
		if type(c) == "table" then
			UI.lastCertificate = c
			UI.open("Certificate", c)
		end
	end)
	Net.on("Cutscene", function(id, params)
		if id == "Ending" then
			UI.endingWait, UI.endingData = (params and params.seconds or 8) + 0.5, params
		elseif cur and curName ~= "Bench" and curName ~= "Title" then
			UI.close()
		end
	end)
	-- SO FAR: a shop that was going before this evening opens its notebook at "What we know" once, as soon as nothing else is going on (talk/10_STORY.md, 3)
	local told = false
	local function soFar()
		local D = ClientState.data
		if told or not D.phase or D.phase == "Title" or D.phase == "Ending" or D.phase == "Demo" then return end
		told = true
		if (D.day or 1) < 2 then return end -- it has only just begun: there is nothing to look back on
		task.spawn(function()
			local calm = 0
			for _ = 1, 90 do -- it waits for a quiet moment, and gives up when none comes
				task.wait(0.5)
				local ph = ClientState.data.phase
				if ph ~= "Dawn" and ph ~= "Day" then return end
				calm = if not UI.busy() then calm + 1 else 0
				if calm >= 5 then return UI.open("Journal", { tab = "story", sofar = true }) end
			end
		end)
	end
	ClientState.changed:Connect(function(patch, full)
		if patch.phase then onPhase(patch.phase) end
		if full or patch.phase then soFar() end
		for _, p in { cur or false, parked or false } do
			if p and p.update then
				local ok, e = pcall(p.update, patch, full)
				if not ok then report(p.name, "update", e) end
			end
		end
	end)
end
function UI.start()
	if (ClientState.data.phase or "Title") == "Title" then UI.open("Title") end
end
return UI
