--!nonstrict
-- Steps a panel aside so a wand can be looked at on the maker's board (WandInspect), with buttons for every device, and brings it back. Owner: panels.
--   Closeup.can() → bool     Closeup.open(ui, p, wand, done?) → bool     Closeup.back(p) → true while the board is up (call it from p.back)
local Theme = require("./Theme")
local Closeup = {}
function Closeup.can(ui)
	local W = ui.optional("WandInspect")
	if not W or not W.show then return false end
	local ok, map = pcall(function() return workspace:FindFirstChild("Inspect") end)
	return ok and map ~= nil
end
function Closeup.back(p) return p.closeup ~= nil end
function Closeup.open(ui, p, wand, done)
	local W = ui.optional("WandInspect")
	if p.closeup or not W then return false end
	local ok, shown = pcall(W.show, wand, { own = true })
	if not ok or not shown then return false end
	local back = p.token and p.token.first
	if p.token then Theme.popFocus(p.token) end
	p.root.Visible = false
	local bar = Theme.box(ui.canvas, 0, 0, 1180, 96, { name = "CloseupBar", z = 90 })
	bar.AnchorPoint, bar.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -44)
	local first = Theme.brassButton(bar, 0, 0, 400, 88, { text = "Test its power", name = "Empower", on = function() W.empower() end })
	Theme.brassButton(bar, 420, 0, 360, 88, { text = "Look closer", action = "Next", color = "dark", name = "Closer", on = function() W.lean() end })
	Theme.brassButton(bar, 800, 0, 380, 88, { text = "Put it down", action = "Back", color = "dark", name = "PutDown", on = function() W.hide() end })
	local s = { token = Theme.pushFocus(bar, first) }
	p.closeup = s
	local con
	local function finish(gone)
		if s.over then return end
		s.over = true
		con:Disconnect()
		Theme.popFocus(s.token)
		bar:Destroy()
		if gone or p.gone then return end
		p.root.Visible = true
		p.token = Theme.pushFocus(p.root, if back and back.Parent then back else p.first)
		task.defer(function() p.closeup = nil end) -- the same press of B must not close the panel as well
		if done then done() end
	end
	con = W.changed:Connect(function(what) if what == "close" then finish() end end)
	ui.bin:add(function()
		if s.over then return end
		finish(true)
		W.hide()
	end)
	return true
end
return Closeup
