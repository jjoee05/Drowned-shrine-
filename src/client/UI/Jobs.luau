--!nonstrict
-- MOTHER TANSY'S NIGHT BOARD. Left, her own map of what is out there after dark, with a note pinned to every place that has work. Right, the note you are looking at, who is going, and Tansy. Owner: story screens.
-- Sends ChooseJob(id): a vote, may be changed until the lantern leaves. Pad and mouse: looking at a note reads it, pressing it says yes. Touch: the first tap reads, the second (or the button) says yes.
-- Reads State.jobs, votes, players, countdown, timer. Goes by itself when the phase changes or the job begins.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Theme = require("./Theme")
local WM = require(Shared.WorldMap)
local Draw = require("./Draw")
local C, F, box, text, line, hex = Theme.C, Theme.F, Theme.box, Theme.text, Theme.line, Theme.hex
local INK, FAINT = hex("#3a2614"), hex("#7d5c37")
local MW, MH = 1130, 800 -- the map
local AN = { 0.5, 0.5 }
-- where its note is pinned: beside the drawing, never on it
local PIN = { wood = { 250, 118 }, glade = { 545, 78 }, dragon = { 975, 296 }, bridge = { 622, 322 }, oak = { 262, 426 }, church = { 838, 668 }, cliffs = { 178, 652 } }
local DANGER = { [0] = "None to speak of", "A twisted ankle", "Bruises", "Real", "Write to somebody", "Tansy won't watch" }
-- she talks while you look. Never about anything she could be held to
local HECKLE = {
	oak = { "Ninety years I've walked round that tree. You're going to walk INTO it, aren't you.", "Stand on the side it isn't falling. That's the whole of forestry." },
	wood = { "If a tree says good evening, say it back. If it says your name, don't.", "They only walk when you're not looking. Like cats. Like everyone." },
	bridge = { "Take jam. I'm not joking. I'm holding the jar up so you can see I'm not joking.", "He'll ask you a riddle. The answer's never 'troll'. He's sensitive." },
	glade = { "You'll want clean hands. I don't mean soap.", "Walk like you've nothing to sell. I know. Try." },
	church = { "Bring a towel. Bring somebody else's towel.", "There's singing down there. Compliment it." },
	cliffs = { "Hold on to your hat, then your friend, then the cliff. That's the wrong order. Work it out.", "The wind's not trying to kill you. It simply hasn't noticed you." },
	dragon = { "I've a jar for what's left of people who go up there. It's a small jar.", "It'll be asleep. That's the worst I can say for it: it wakes up." },
	forage = { "Nobody ever wrote a song about sticks. Nobody ever got eaten by one, either.", "Pick up what's lying down. Leave what's standing up." },
	commission = { "Somebody's paid you to be brave. I'd ask for more.", "They want it by the date on the card. They always do. Then they're out." },
	rest = { "Bed? At your age? At ANY age. Go on. I'll mind the dark.", "Shut the window. Not for the cold." },
	locked = { "Not tonight. The road's shut, and it wasn't me who shut it.", "That one's not ready for you. I'm being kind about which way round that is." },
	idle = { "It's a board, not a painting. Pick.", "I've soup on. Some of us have soup on.", "The night's only so long. I've measured it." },
	yes = { "Right. Lantern's by the gate. It's not a loan, it's a loan with feelings.", "Good. Wear the ugly socks.", "Is that your brave face? Keep the other one handy." },
	split = { "One says left and one says right. That's how I lost a husband.", "Argue quietly. Things listen." },
}
local function has(list, id) for _, j in list or {} do if j.id == id then return j end end return nil end

-- ── the map ──────────────────────────────────────────────────────────────
-- the one map there is (Shared/WorldMap, client/UI/Map): until 2 Jan hers was another, with the sea on the other side
local function drawMap(f, data)
	local pic = Theme.picture(f, "world_map", 0, 0, MW, MH, { z = 1, name = "Drawing" })
	if not pic then
		for _, q in { { "road", "lane" }, { "road", "oak" }, { "oak", "wood" }, { "oak", "glade" }, { "road", "cliffs" }, { "lane", "bridge" }, { "bridge", "dragon" }, { "lane", "church" } } do
			local a, b = WM.byId[q[1]], WM.byId[q[2]]
			Theme.dashes(f, a.u * MW, a.v * MH, b.u * MW, b.v * MH, 4, INK, { z = 1, trans = 0.3, dash = 16, gap = 12 })
		end
	end
	local fog = Theme.image("map_fog")
	local told = {}
	for _, j in data.jobs or {} do told[j.id] = true end
	for _, q in WM.LIST do
		if WM.known(q.id, data) == "fog" and not told[q.id] and fog then
			Theme.new("ImageLabel", { Name = "Fog", BackgroundTransparency = 1, Image = fog, ImageColor3 = hex("#5c4c3e"), ImageTransparency = 0.05, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(q.u * MW, q.v * MH), Size = UDim2.fromOffset(330, 270), ZIndex = 2, Parent = f })
		end
	end
	local home = WM.byId[if (data.stage or 1) >= 2 then "lane" else "road"]
	text(f, "home", home.u * MW - 60, home.v * MH + 26, 120, 40, { font = F.handBold, size = 30, color = C.inkRed, align = "c", v = "m", z = 3 })
end
-- three scratches: how badly this could go
local function claws(f, x, y, n, s)
	for i = 1, 5 do
		for k = -1, 1 do
			local cx = x + (i - 1) * s * 1.18 + s / 2 + k * s * 0.24
			line(f, cx + s * 0.13, y - s * (0.42 - math.abs(k) * 0.08), cx - s * 0.13, y + s * (0.42 - math.abs(k) * 0.08), if i <= n then s * 0.13 else s * 0.07, if i <= n then C.inkRed else C.paperEdge, { round = true, z = 3, trans = if i <= n then 0 else 0.45 })
		end
	end
end

return function(ui, d)
	local root = Theme.stage(ui.canvas, 1840, 1000, { name = "Jobs", pad = 14 })
	local p = { root = root, style = "drop", context = "ui", full = true, dim = 0.6, openSound = "page" }
	local D = function() return ui.data end
	local frame = Theme.woodFrame(root, 0, 34, 1214, 958, { thick = 34, tone = "dark", z = 1 })
	box(frame, 0, 0, 1146, 890, { grad = { hex("#5e4229"), hex("#3f2a18") }, gradRot = 70, z = 0 })
	-- on glass Roblox's own two buttons lie over the top left corner: the title stands clear of them, and so does the highest note
	Theme.ribbon(root, if Theme.device() == "touch" then 520 else 262, 6, 690, 72, { text = "Work, After Dark", color = C.night, z = 20 })
	local map = Theme.parchment(frame, 8, 30, MW, MH, { tone = "old", seed = 23, rot = -0.3, z = 2, mug = false, foldTrans = 0.2 })
	drawMap(map, D())
	local shelf = box(root, 34, 846, 1146, 130, { name = "Shelf", z = 6 }) -- the quiet notes, along the bottom rail
	local pins = box(map, 0, 0, MW, MH, { name = "Pins", z = 10 })
	local side = Theme.slate(root, 1240, 20, 592, 640, { seed = 31, tone = "cream", rot = 0.5, z = 3, lift = 14, mug = false })
	Theme.nail(side, 296, 22, 26, 8)
	local face = box(side, 0, 0, 592, 640, { name = "Read" })
	local sel, tapped, asked = nil, nil, 0
	local function mine() return (D().votes or {})[ui.me] end
	local go = Theme.brassButton(root, 1262, 676, 548, 92, { name = "Go", hold = true, text = "I'll go", action = nil, color = "green", size = 46, sound = "seal", z = 6, on = function() if sel and mine() == sel then p.wait() else p.vote() end end })
	-- Tansy, under her lantern
	local talk = Theme.slate(root, 1240, 818, 592, 172, { seed = 12, tone = "green", rot = -0.5, z = 4, mug = false, stain = false })
	text(talk, "Mother Tansy", 138, 8, 420, 38, { font = F.head, size = 32, color = hex("#4c5a24"), v = "m" })
	local said = text(talk, "", 138, 46, 430, 116, { font = F.hand, size = 31, color = C.ink, scaled = true, min = 23 })
	local clock = text(root, "", 1262, 770, 548, 42, { font = F.hand, size = 31, color = C.waxCandle, align = "c", v = "m", z = 8, stroke = 1.5, strokeColor = C.shadow, strokeTrans = 0.4, scaled = true })
	local typing, lastLine, count, spoke = nil, nil, {}, 0
	local function tansy(kind)
		local l = HECKLE[kind]
		if not l then return end
		count[kind] = (count[kind] or math.random(0, #l - 1)) + 1
		local s = l[(count[kind] - 1) % #l + 1]
		if s == lastLine then return end
		lastLine, spoke = s, os.clock()
		if typing and not typing.done then typing.skip() end
		said.Text = s
		typing = Theme.typeOn(said, 48)
		if p.voice then pcall(p.voice.stop, p.voice, 0.1) end
		local A = Theme.audio()
		if A and A.voice then
			local ok, v = pcall(A.voice, "tansy", math.min(#s, 60))
			p.voice = ok and v or nil
		end
	end
	local notes = {}
	local function votesFor(id)
		local l = {}
		for uid, v in D().votes or {} do
			if v == id then
				local q = (D().players or {})[uid] or {}
				table.insert(l, { uid = uid, name = q.name or "?", coat = q.coat or 1 })
			end
		end
		table.sort(l, function(a, b) return if a.coat == b.coat then a.uid < b.uid else a.coat < b.coat end)
		return l
	end
	local function seals(parent, l, x, y, size, step)
		for i, q in l do Theme.waxSeal(parent, x + (i - 1) * step, y, size, { color = Theme.ink[(q.coat - 1) % 4 + 1], letter = string.upper(string.sub(q.name, 1, 1)), seed = i + 2, z = 12, name = "Seal_" .. q.uid }) end
	end
	-- ── the note being read ────────────────────────────────────────────────────────────────────────────────
	local function read()
		Theme.clear(face)
		local j = has(D().jobs, sel)
		if not j then
			text(face, "No work tonight.", 40, 200, 512, 70, { font = F.head, size = 52, align = "c", v = "m" })
			text(face, "The board is bare. Enjoy it. Something will turn up, and it won't knock.", 50, 280, 492, 130, { font = F.hand, size = 33, align = "c", color = C.inkSoft })
			go.Visible = false
			return
		end
		go.Visible = true
		local open = j.unlocked ~= false
		text(face, j.title or j.id, 38, 40, 516, 72, { font = F.title, size = 56, color = C.ink, align = "c", v = "m", scaled = true, min = 30 })
		Theme.rule(face, 96, 118, 400)
		text(face, if j.blurb and j.blurb ~= "" then "“" .. j.blurb .. "”" else "She has written nothing here, and underlined it.", 44, 134, 504, 164, { font = F.hand, size = 34, color = C.inkSoft, align = "c", v = "m", scaled = true, min = 24 })
		local dn = math.clamp(math.floor(j.danger or 0), 0, 5)
		text(face, "Danger", 44, 312, 140, 40, { font = F.head, size = 33, v = "m" })
		claws(face, 178, 332, dn, 34)
		text(face, DANGER[dn], 384, 312, 178, 40, { font = F.hand, size = 27, color = if dn >= 3 then C.inkRed else C.inkSoft, v = "m", scaled = true, min = 20 })
		text(face, "Brings", 44, 372, 140, 40, { font = F.head, size = 33, v = "m" })
		text(face, if j.reward and j.reward ~= "" then j.reward else "What you can carry", 178, 364, 374, 56, { font = F.body, size = 30, color = C.inkGreen, v = "m", scaled = true, min = 22 })
		local n = j.times or 0
		if n > 0 then text(face, if n == 1 then "Done once. You came back." elseif n == 2 then "Done twice. It knows you now." else `Done {n} times. Show-off.`, 44, 424, 504, 40, { font = F.hand, size = 28, color = C.inkBlue, v = "m", scaled = true, min = 22 }) end
		Theme.rule(face, 146, 476, 300, C.inkFaint)
		local l = votesFor(j.id)
		if not open then
			text(face, (if Draw.items().stages[j.chapter or 0] then `Not yet. First: {Draw.items().stages[j.chapter].name}` else "Not tonight. The road is shut."), 44, 496, 504, 100, { font = F.hand, size = 36, color = C.inkRed, align = "c", v = "m", scaled = true })
		elseif #l == 0 then
			text(face, "Nobody has signed for this.", 44, 496, 504, 100, { font = F.hand, size = 33, color = C.inkFaint, align = "c", v = "m", scaled = true })
		else
			text(face, "Going:", 44, 512, 110, 70, { font = F.head, size = 33, v = "m" })
			seals(face, l, 196, 548, 78, 90)
		end
		Theme.enable(go, open)
		Theme.label(go).Text = if not open then "Not yet" elseif mine() == j.id then "Wait, not yet" elseif j.id == "rest" then "To bed" else "I'll go"
	end
	local function select(id, quiet)
		if sel == id then return end
		sel = id
		for k, n in notes do
			Theme.tween(n.lift, 0.18, { Scale = if k == id then 1.12 else 1 }, Enum.EasingStyle.Back)
			n.b.ZIndex = if k == id then 20 else 10
			if n.glow then n.glow.Transparency = if k == id then 0.1 else 1 end
		end
		read()
		if not quiet then
			local j = has(D().jobs, id)
			if os.clock() - spoke > 1.1 then tansy(if j and j.unlocked == false then "locked" else id) end
		end
	end
	function p.vote(id)
		local j = has(D().jobs, id or sel)
		if not j then return end
		if j.unlocked == false then
			Theme.sound("bad", { vol = 0.6 })
			if notes[j.id] then Theme.shake(notes[j.id].b, 8, 0.3) end
			tansy("locked")
			return
		end
		if mine() == j.id then return end
		asked = os.clock()
		ui.send("ChooseJob", j.id)
		Theme.sound("seal")
		local others = false
		for uid, v in D().votes or {} do if uid ~= ui.me and v ~= j.id then others = true end end
		tansy(if others then "split" elseif j.id == "rest" then "rest" else "yes")
	end
	function p.wait() -- his name off the board again, while the lantern is still here
		if os.clock() - asked < 0.6 then return end -- the second half of a double tap is not a change of mind
		asked = os.clock()
		tapped = nil
		ui.send("ChooseJob", "wait")
		Theme.sound("paper")
	end
	-- ── the notes on the map ────────────────────────────────────────────────────────────────────────────────
	local function drawNotes()
		local gs = game:GetService("GuiService")
		local kept = gs.SelectedObject
		kept = kept and kept:IsDescendantOf(root) and kept.Name or nil
		Theme.clear(pins)
		Theme.clear(shelf)
		notes = {}
		local quiet = {}
		local function pin(j, parent, cx, cy, w, h, place)
			local open = j.unlocked ~= false
			local r = Theme.rng(Draw.hash(j.id))
			local id = j.id
			local b = Theme.button(parent, cx, cy, w, h, { anchor = AN, z = 10, name = "Job_" .. id, rot = r(-2.6, 2.6), sound = "paper", hover = function(on) if on then select(id) end end, on = function()
				if Theme.device() == "touch" and tapped ~= id then
					tapped = id
					select(id)
					return
				end
				select(id, true)
				p.vote(id)
			end })
			local lift = Theme.new("UIScale", { Name = "Lift", Parent = b })
			local c = Theme.slate(b, 0, 0, w, h, { tone = if not open then "grey" elseif id == "rest" then "blue" elseif id == "commission" then "rose" else "white", seed = Draw.hash(id) % 40, z = 2, stain = false, mug = false, lift = 7 })
			local rim = box(b, -3, -3, w + 6, h + 6, { corner = 4, z = 3 })
			local glow = Theme.stroke(rim, 4, C.brassLight, 1)
			text(c, j.title or id, 12, 15, w - 24, 46, { font = F.handBold, size = 30, color = if open then C.ink else C.inkFaint, align = "c", v = "m", scaled = true, min = 20 })
			if open then
				if (j.danger or 0) > 0 then claws(c, w / 2 - 5 * 24 * 1.18 / 2, 74, j.danger, 24) else text(c, if id == "rest" then "z z z" else "quiet", 12, 54, w - 24, 40, { font = F.hand, size = 30, color = C.inkFaint, align = "c", v = "m" }) end
			else text(c, "not yet", 12, 54, w - 24, 40, { font = F.hand, size = 30, color = C.inkRed, align = "c", v = "m" }) end
			Theme.nail(b, w / 2, 8, 20, 9)
			if (j.times or 0) > 0 and open then text(c, "✓", w - 38, h - 40, 30, 34, { font = F.bold, size = 26, color = C.inkGreen, align = "c", v = "m" }) end
			notes[id] = { b = b, lift = lift, glow = glow, w = w, h = h, seals = box(b, 0, 0, w, h, { z = 14, name = "Votes" }), sig = "" }
			return b
		end
		for _, j in D().jobs or {} do
			local at = PIN[j.id]
			if j.kind == "legend" and at then pin(j, pins, at[1], at[2], 236, 102) else table.insert(quiet, j) end
		end
		for i, j in quiet do
			local w = math.min(330, 1100 / #quiet - 24)
			local cx = 573 + (i - (#quiet + 1) / 2) * (w + 26)
			pin(j, shelf, cx, 66, w, 102)
			local q = if j.id == "rest" then WM.byId[if (D().stage or 1) >= 2 then "lane" else "road"] else WM.byArea[j.area or ""]
			local at = q and { q.u * MW, q.v * MH - 4 }
			if at and #quiet <= 4 then -- red thread from the rail to the place
				local x1, y1, x2, y2 = cx - 8, 804, at[1], at[2] + 20
				line(pins, x1, y1 + 2, x2, y2 + 2, 2.4, C.shadow, { trans = 0.6, z = 1 })
				line(pins, x1, y1, x2, y2, 2.4, hex("#a3202c"), { trans = 0.1, z = 1 })
				Theme.nail(pins, x2, y2, 14, 2)
			end
		end
		if not has(D().jobs, sel) then sel = nil end
		local want = sel or mine() or (D().jobs and D().jobs[1] and D().jobs[1].id)
		-- what lies open when the board opens: the first thing you have not done yet
		for _, j in D().jobs or {} do if not sel and not mine() and j.unlocked ~= false and j.id ~= "rest" and (j.times or 0) == 0 then want = j.id break end end
		sel = nil
		if want and has(D().jobs, want) then select(want, true) else read() end
		p.first = sel and notes[sel] and notes[sel].b or go
		if p.token then
			p.token.first = p.first
			if kept then Theme.focus(root:FindFirstChild(kept, true) or p.first) end
		end
	end
	local function drawVotes()
		for id, n in notes do
			local l = votesFor(id)
			local k = ""
			for _, q in l do k ..= q.uid .. "|" end
			if k ~= n.sig then
				local more = #k > #n.sig
				n.sig = k
				Theme.clear(n.seals)
				seals(n.seals, l, n.w - 16 - (#l - 1) * 40, n.h - 4, 50, 40)
				if more then
					Theme.pop(n.seals, 1.25, 0.35)
					Theme.sound("seal", { vol = 0.5 })
				end
			end
		end
		read()
	end
	local sig
	local function board()
		local k = ""
		for _, j in D().jobs or {} do k ..= `{j.id}{j.unlocked}{j.times}{j.title}|` end
		if k ~= sig then
			sig = k
			drawNotes()
		end
		drawVotes()
	end
	Theme.closeButton(root, 1806, 30, function() ui.close() end)
	board()
	tansy(if #(D().jobs or {}) == 0 then "rest" else "idle")
	ui.bin:add(task.spawn(function() -- the lantern oil, and her patience
		while root.Parent do
			local now = workspace:GetServerTimeNow()
			local c, t = D().countdown, D().timer
			local str = ""
			if c and c.at then
				local s = math.max(0, math.ceil(c.at - now))
				str = if s < 100 then `Leaving in {s}` .. (if (c.need or 1) > 1 then `  ·  {c.ready or 0} of {c.need}` else "") else `{c.ready or 0} of {c.need or 1} signed`
				if s <= 3 and s > 0 and clock.Text ~= str then Theme.sound("tick") end
			elseif type(t) == "number" and t > now then
				local s = math.floor(t - now)
				str = string.format("Board shuts in %d:%02d", s // 60, s % 60)
			end
			if clock.Text ~= str then clock.Text = str end
			if os.clock() - spoke > 22 and not mine() then tansy("idle") end
			task.wait(0.25)
		end
	end))
	function p.update(patch, full)
		if full or patch.jobs then board() elseif patch.votes ~= nil or patch.players then drawVotes() end
		if patch.mission ~= nil and type(patch.mission) == "table" then ui.close() end -- the lantern has left
	end
	function p.destroy() if p.voice then pcall(p.voice.stop, p.voice, 0.1) end end
	return p
end
