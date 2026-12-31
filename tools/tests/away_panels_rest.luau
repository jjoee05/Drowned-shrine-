--!nocheck
-- lune run tools/tests/away_panels_rest [name] : opens, uses and closes the REAL Certificate, Catalogue, Jobs, Pause, Newspaper, Journal and Ending files in the UI stub,
-- with the payloads the server really sends. Every panel: pad, touch and mouse; focus trapped; B closes and gives the controls back; phase pulled away; somebody else first; joining late; no pictures uploaded. Owner: panels.
local process = require("@lune/process")
local Stub, scenes = require("../uishot/stub"), require("../uishot/scenes")
local only = process.args[1]
local fails, count, where = 0, 0, ""
local function check(ok, msg)
	count += 1
	if not ok then
		fails += 1
		print("FAIL " .. where .. ": " .. msg)
	end
end
local P = {}
local function sent(W, name) -- the last message of that name
	for i = #W.sent, 1, -1 do if W.sent[i][1] == name then return W.sent[i][2], i end end
	return nil
end
local function copy(t)
	if type(t) ~= "table" then return t end
	local r = {}
	for k, v in t do r[k] = copy(v) end
	return r
end
local function patch(W, p) W.fire("State", p, false) end
local function sel(W) return W.gui.SelectedObject end
local function world(o, state)
	local W = Stub.new({ w = o.w or 1920, h = o.h or 1080, device = o.device or "gamepad", images = o.images })
	local b = scenes.boot(W, copy(state))
	W.step(0.2)
	return W, b
end
-- what must hold for all of them. q = { name, state, open = fn(W), other = fn(W) (another player acts), kicked = phase that takes it away, kept = phase it survives, settle }
local function common(q)
	for _, v in { { device = "gamepad" }, { device = "touch", w = 844, h = 390 }, { device = "keyboard", w = 1366, h = 768 }, { device = "gamepad", images = false }, { device = "touch", w = 1180, h = 820 } } do
		where = `{q.name} {v.device}{if v.images == false then " without pictures" else ""} {v.w or 1920}`
		local W, UI = world(v, q.state)
		q.open(W)
		W.step(0.1)
		check(UI.current == q.name, "did not open")
		if UI.current == q.name then
			check(W.controls.context == "ui", "the controls are not in the panel")
			for _ = 1, 8 do W.step(0.12) end
			local root = W.panel().root
			if v.device == "gamepad" then
				local s = sel(W)
				check(s ~= nil and (s == root or s:IsDescendantOf(root)), "nothing in the panel is selected")
				check(root.SelectionGroup == true and root.SelectionBehaviorUp.Name == "Stop", "the focus is not trapped")
			else check(sel(W) == nil, "a selection ring on " .. v.device) end
			-- nothing to press may be smaller than a thumb, and nothing may lie outside the screen
			W.step(q.settle or 1)
			for _, d in root:GetDescendants() do
				if d.ClassName == "TextButton" and W.shown(d) and d.Name ~= "Hidden" then
					local a, z = d.AbsolutePosition, d.AbsoluteSize
					local inScroll = d:FindFirstAncestorOfClass("ScrollingFrame") ~= nil
					if v.device == "touch" then check(math.max(z.X, z.Y) >= 28 and math.min(z.X, z.Y) >= 24, `{d.Name} is only {math.floor(z.X)}x{math.floor(z.Y)}`) end
					if not inScroll and d.Name ~= "Reach" then check(a.X > -6 and a.Y > -6 and a.X + z.X < W.w + 6 and a.Y + z.Y < W.h + 6, `{d.Name} hangs off the screen`) end
				end
			end
			if q.other then q.other(W) end
			W.step(0.5)
			check(UI.current == q.name or q.otherCloses, "another player's act closed it")
			if q.use then q.use(W, UI, v) end
			if UI.current ~= q.name then
				q.open(W)
				W.step(0.6)
			end
			for _ = 1, 3 do -- B: back out of whatever is open inside, then out
				if UI.current then
					W.press("Back")
					W.step(0.5)
				end
			end
			if q.stays then check(UI.current == q.name, "B closed it") else
				check(UI.current == nil, "B did not close it")
				check(W.controls.context == "play" and sel(W) == nil and W.uiMode == false, "the controls were not given back")
				W.step(1)
				check(root._dead == true, "the panel is still lying about")
			end
		end
		check(#W.errors == 0, "errors: " .. tostring(W.errors[1]))
	end
	-- the phase goes away underneath, straight after opening and in the middle
	for _, dt in { 0.02, 1.3, 7 } do
		where = q.name .. " phase pulled away after " .. dt
		local W, UI = world({}, q.state)
		q.open(W)
		W.step(dt)
		patch(W, { phase = q.kicked })
		W.step(1.2)
		check(UI.current ~= q.name, "still open in " .. q.kicked)
		check(#W.errors == 0, "errors: " .. tostring(W.errors[1]))
	end
	-- a story scene steps in front and leaves again
	where = q.name .. " scene"
	do
		local W, UI = world({}, q.state)
		q.open(W)
		W.step(1)
		W.fire("Dialogue", { speaker = "pip", text = "Extra!", key = "k9", scene = "x", auto = 3 })
		W.step(1)
		W.fire("Dialogue", nil)
		W.step(1)
		check(UI.current == q.name, "did not come back after the scene")
		W.fire("State", copy(q.state), true) -- a full state again, as after a hiccup
		W.step(0.5)
		check(UI.current == q.name, "a full state closed it")
		check(#W.errors == 0, "errors: " .. tostring(W.errors[1]))
	end
	-- joined late: hardly anything is known yet
	where = q.name .. " joined late"
	do
		local W, UI = world({}, { phase = q.state.phase, players = { ["3"] = { name = "Late", coat = 3 } } })
		q.open(W)
		W.step(1)
		W.fire("State", copy(q.state), true)
		W.step(1)
		check(UI.current == q.name, "did not open for somebody who joined late")
		check(#W.errors == 0, "errors: " .. tostring(W.errors[1]))
	end
end
local two = scenes.players
local function withReady(uid, on)
	local p = copy(two)
	p[uid].ready = on
	return p
end
-- ── certificate ────────────────────────────────────────────────────────────────────────────────────────────
function P.Certificate()
	local quiet = scenes.closing()
	quiet.players = withReady("2", false)
	quiet.countdown = nil
	common({ name = "Certificate", state = quiet, kicked = "Night", settle = 9, open = function(W) W.fire("Certificate", copy(scenes.cert)) end, other = function(W) patch(W, { players = withReady("2", true), countdown = { at = 1e6 + 130, label = "Locking up", ready = 1, need = 2 } }) end,
		use = function(W, UI)
			W.click(W.find("Lock up"))
			W.step(0.2)
			check(sent(W, "ReadyUp") == true, "Lock up did not say ready")
			check(W.find("Wait, not yet") ~= nil, "the button does not show that I am ready")
			patch(W, { players = (function() local p = withReady("2", true) p["1"].ready = true return p end)() })
			W.step(0.3)
			W.click(W.find("Wait, not yet"))
			W.step(0.2)
			check(sent(W, "ReadyUp") == false, "could not take it back")
			patch(W, { players = withReady("2", true) })
			W.step(0.3)
		end })
	where = "Certificate first press"
	local W, UI = world({}, quiet)
	W.fire("Certificate", copy(scenes.cert))
	W.step(1.2)
	W.click(W.find("Lock up"))
	W.step(0.1)
	check(sent(W, "ReadyUp") == nil, "the first press only finishes the writing")
	check(W.panel().root:FindFirstChild("WaxSeal", true) ~= nil and W.shown(W.panel().root:FindFirstChild("WaxSeal", true)), "the seal is not on")
	where = "Certificate odd ones"
	for _, c in { {}, { day = 1, first = true, grade = "x", awards = {}, remark = "" }, { hand = "round", signature = "M. Brack, Constable", sold = 40, awards = { {}, {}, {}, {}, {}, {} }, score = 99 } } do
		local W2, UI2 = world({}, quiet)
		W2.fire("Certificate", copy(c))
		W2.step(12)
		check(UI2.current == "Certificate" and #W2.errors == 0, "errors: " .. tostring(W2.errors[1]))
	end
end
for _, n in { "Certificate", "Catalogue", "Jobs", "Pause", "Newspaper", "Journal", "Ending" } do if P[n] and (not only or only == n) then P[n]() end end
print(if fails == 0 then `away_panels_rest: all good ({count} checks)` else `away_panels_rest: {fails} of {count} FAILED`)
if fails > 0 then process.exit(1) end
