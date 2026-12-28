--!nocheck
-- lune run tools/tests/away_evening : ONE unbroken first evening in one session, on pad, touch and mouse, alone and with a friend. Every screen in order, pressing the real buttons, the server's
-- answers played back in the shapes of docs/PAYLOADS.md: title, first wand (all four hand games and the beats between), the reveal, the first customer, haggling, the certificate, the
-- catalogue, lock-up, night, pause and journal in every phase. After each step: the right screen, no errors, nothing sent twice, and on a pad something visible is always selected.
-- Not Roblox: the 3D rooms (forge, inspect) are absent, so their panels run as they do when a map fails to load. Owner: front.
local process = require("@lune/process")
local Stub, scenes = require("../uishot/stub"), require("../uishot/scenes")
local R = require("@lune/roblox")
local n, faults, order = 0, {}, {}
local function fault(m) if not faults[m] then faults[m] = 0 table.insert(order, m) end faults[m] += 1 end
local function check(ok, m) n += 1 if not ok then fault(m) end return ok end
local WANTS = { jo = { name = "Jo", coat = 1, ready = false, hp = 100, maxHp = 100, down = false, where = "Shop" }, al = { name = "Al", coat = 2, ready = false, hp = 100, maxHp = 100, down = false, where = "Shop" } }
local function evening(device, w, h, coop)
	local W = Stub.new({ w = w, h = h, device = device })
	local tag = function(m) return m .. "  [" .. device .. (if coop then ", two players" else "") .. "]" end
	local players = { ["1"] = WANTS.jo, ["2"] = if coop then WANTS.al else nil }
	local errs = 0
	local function sent(name) local k, last = 0, nil for _, s in W.sent do if s[1] == name then k += 1 last = s end end return k, last end
	local function state(p) W.fire("State", p, false) W.step(0.4) end
	local function at(screen, where)
		check(W.UI.current == screen, tag(`{where} | expected {screen or "no panel"}, found {W.UI.current or "no panel"}`))
		while errs < #W.errors do errs += 1 if not string.find(W.errors[errs], "map is not loaded") then fault(tag(`{where} | error: ` .. string.sub(W.errors[errs], 1, 160))) end end
		if device == "gamepad" and screen and screen ~= "Bench" and W.panel() then
			local gs = W.gui
			local sel = W.selected and W.selected() or (gs and gs._p.SelectedObject)
			if check(sel ~= nil, tag(`{where} | nothing is selected, a pad player is stuck`)) then
				check(W.shown(sel) ~= false, tag(`{where} | the selected button is not visible`))
			end
		end
		return W.UI.current == screen
	end
	local function find(k) return W.panel() and W.panel().root:FindFirstChild(k, true) end
	local function press(b, where) if check(b ~= nil, tag(where .. " | the button is missing")) then W.step(0.25) W.click(b) W.step(0.5) return true end return false end
	local function peek(where) -- pause and journal must open anywhere, and leave everything as it was
		if W.UI.current then return end
		for _, a in { "Pause", "Journal" } do
			W.press(a) W.step(0.6)
			at(a, `{a} from {where}`)
			W.press(a) W.step(0.6)
			at(nil, `{a} closed again from {where}`)
			W.press(a) W.step(0.6) W.press("Back") W.step(0.6)
			at(nil, `{a} left with Back from {where}`)
		end
	end
	-- 1 title
	W.UI = scenes.boot(W, { phase = "Title", players = players, stage = 1, title = { host = "1", hostName = "Jo", ready = true } })
	W.step(3)
	at("Title", "title")
	press(W.find("Open for business"), "title")
	check(sent("Begin") == 1, tag("title | Begin sent " .. sent("Begin") .. " times"))
	-- 2 dawn of the first day
	state({ phase = "Dawn", day = 1, stage = 1, chapter = 1, coins = 0, rep = 50, materials = { twig = 5, rope = 1 }, wands = {}, upgrades = {}, flags = {}, records = {}, crafting = {}, customersLeft = 1 })
	W.step(1)
	at(nil, "first dawn")
	peek("dawn")
	W.fire("Open", "Craft", {}) W.step(1.2)
	at("Workbench", "workbench")
	if W.UI.current == "Workbench" and find("Start") == nil then -- the pattern book is open over it
		W.press("Back") W.step(0.6)
		at("Workbench", "pattern book left with Back")
	end
	local start = find("Start")
	if start then
		press(start, "workbench") W.step(1)
		if sent("CraftStart") == 0 and W.UI.current == "Workbench" then press(find("Start"), "workbench, second press") fault(tag("workbench | Make this wand needs two presses")) end
	end
	local c, msg = sent("CraftStart")
	check(c == 1, tag(`workbench | CraftStart sent {c} times`))
	local d = type(msg) == "table" and type(msg[2]) == "table" and msg[2] or {}
	check(d.wood == "twig", tag(`workbench | asked for wood {tostring(d.wood)}, only twigs are in the box`))
	-- 3 the bench: all four games in one go
	W.fire("CraftBegin", { jobId = "j1", wood = "twig", core = "none", design = { pattern = "street_twig", rune = "none", handle = "bare", length = 11 }, steps = { "carve", "core", "bind", "flick" }, coop = false, tutorial = true })
	W.step(1)
	at("Bench", "bench")
	W.press("Pause") W.step(0.3)
	check(W.UI.current == "Bench", tag("bench | Pause threw the player off the bench"))
	local clock = 0
	while sent("CraftDone") == 0 and clock < 300 do scenes.play(W, W.UI, 5) clock += 5 end
	check(sent("CraftDone") == 1, tag(`bench | CraftDone sent {sent("CraftDone")} times after {clock} s`))
	while errs < #W.errors do errs += 1 if not string.find(W.errors[errs], "map is not loaded") then fault(tag("bench | error: " .. string.sub(W.errors[errs], 1, 160))) end end
	if clock > 150 then fault(tag(`bench | the first wand takes a good player {clock} s`)) end
	print(`note: the first wand took a steady player {clock} seconds  [{device}]`)
	local _, done = sent("CraftDone")
	local wand = table.clone(scenes.wands.w1)
	wand.id, wand.name, wand.wood, wand.core, wand.maker = "n1", "The Street Twig", "twig", "none", "Jo"
	wand.marks = done and done[2] and done[2].marks
	W.fire("CraftReveal", { wand = wand, exploded = false, by = "Jo", coop = false })
	W.step(4)
	at("Reveal", "reveal")
	state({ wands = { n1 = wand }, materials = { twig = 4, rope = 1 } })
	at("Reveal", "reveal after the wand arrives in stock")
	press(find("Carry"), "reveal")
	W.step(0.6)
	check(sent("EquipWand") == 1, tag("reveal | EquipWand sent " .. sent("EquipWand") .. " times"))
	at(nil, "after the reveal")
	-- 4 the first customer
	local q = scenes.customer({ tools = {}, name = "Ambrose Wick", want = "Something with a story", wantLine = "I'll take the worst one you have." })
	state({ phase = "Day", customer = q, customersLeft = 0 }) -- the server counts the queue down when the last one reaches the counter
	peek("day")
	W.fire("Open", "Customer", {}) W.step(1.2)
	at("Customer", "counter")
	press(find("Ask_home"), "counter, first question")
	check(sent("Ask") == 1, tag("counter | Ask sent " .. sent("Ask") .. " times"))
	q = table.clone(q) q.answers = { home = "Grey, loud and honest. I miss it already." }
	state({ customer = q })
	W.fire("Dialogue", { speaker = "Ambrose Wick", text = "Grey, loud and honest.", key = "k", auto = 3 }) W.step(4)
	at("Customer", "counter after an answer")
	W.press("Next") W.step(0.8) W.press("Back") W.step(0.8)
	at("Customer", "counter after leaning in and out")
	press(find("Offer"), "counter, offer a wand")
	local give = find("W_n1") if give then press(give, "wand box") end
	press(find("Give"), "wand box, hand it over")
	check(sent("OfferWand") == 1, tag("counter | OfferWand sent " .. sent("OfferWand") .. " times"))
	q = table.clone(q) q.stage, q.wandId, q.haggle = "haggling", "n1", { offer = 4, ask = 6, patience = 0.7, beat = 1, max = 3, mood = "hold" }
	state({ customer = q }) W.step(1)
	at("Customer", "haggling")
	local move = find("Move_accept") or find("Move_take") or W.find("Take 4")
	press(move, "haggling, take the money")
	check(sent("HaggleMove") == 1, tag("haggling | HaggleMove sent " .. sent("HaggleMove") .. " times"))
	q = table.clone(q) q.stage, q.haggle = "leaving", nil
	state({ customer = q, wands = {}, coins = 4 }) W.step(1.5)
	state({ customer = "\0nil" }) W.step(4)
	at(nil, "after the first sale")
	-- 5 closing: certificate, catalogue, lock up
	state({ phase = "Closing", countdown = { at = 1e6 + 300, label = "Locking up", ready = 0, need = if coop then 2 else 1 } })
	local cert = table.clone(scenes.cert) cert.day, cert.first, cert.awards, cert.players = 1, true, {}, { "Jo" }
	W.fire("Certificate", cert) W.step(9)
	at("Certificate", "certificate")
	press(W.find("Spend some of it"), "certificate")
	at("Catalogue", "catalogue from the certificate")
	W.press("Back") W.step(0.8)
	if W.UI.current then W.press("Back") W.step(0.8) end
	at(nil, "leaving the certificate and the catalogue with Back")
	W.fire("Open", "Catalogue", {}) W.step(1)
	at("Catalogue", "catalogue from the shop")
	press(find("ReadyButton"), "catalogue, lock up")
	check(sent("ReadyUp") == 1, tag("lock up | ReadyUp sent " .. sent("ReadyUp") .. " times"))
	state({ phase = "Night" }) W.step(1)
	at(nil, "night falls with the catalogue open")
	peek("night")
	state({ jobs = scenes.jobs, votes = {}, timer = 1e6 + 300 })
	W.fire("Open", "Jobs", {}) W.step(2)
	if at("Jobs", "the night board") then
		local note
		for _, j in scenes.jobs do if j.unlocked and not note then note = find("Job_" .. j.id) end end
		if press(note, "the night board, first note") and sent("ChooseJob") == 0 then press(find("Go"), "the night board, I'll go") end
		check(sent("ChooseJob") == 1, tag("the night board | ChooseJob sent " .. sent("ChooseJob") .. " times"))
		W.press("Back") W.step(1)
		at(nil, "the night board left with Back")
	end
	W.fire("Dialogue", { speaker = "tansy", text = "Mind the roots. They mind you.", key = "k1", auto = 3 }) W.step(4)
	at(nil, "a line in the night")
	state({ phase = "Dawn", day = 2 }) W.step(1)
	at(nil, "second dawn")
	return W
end
-- the bell rings under an open screen: it either stays and still works, or it goes and gives the hands back
local NEXT = { Dawn = "Day", Day = "Closing", Closing = "Night", Night = "Dawn" }
local opened = 0
local function bells(device, w, h)
	for phase, after in NEXT do
		for _, name in { "Craft", "Customer", "Catalogue", "Certificate", "Pause", "Journal", "Reveal", "Burst", "Jobs", "Newspaper" } do
			local W = Stub.new({ w = w, h = h, device = device })
			W.UI = scenes.boot(W, { phase = phase, players = { ["1"] = WANTS.jo }, day = 3, stage = 3, chapter = 3, coins = 90, rep = 50, materials = { twig = 5, ash = 1 }, wands = scenes.wands, upgrades = {}, flags = {}, records = {}, crafting = {}, customersLeft = 2, jobs = scenes.jobs, votes = {}, customer = if phase == "Day" then scenes.customer({}) else nil })
			W.step(0.5)
			if name == "Certificate" then W.fire("Certificate", scenes.cert) elseif name == "Reveal" or name == "Burst" then W.fire("CraftReveal", { wand = scenes.wands.w1, exploded = name == "Burst", by = "Jo" }) else W.UI.open(name, {}) end
			W.step(2)
			local had = W.UI.current
			if had then
				opened += 1
				W.fire("State", { phase = after, customer = "\0nil" }, false) W.step(4)
				local where = `{had}{if name == "Burst" then " (burst)" else ""} open when {phase} becomes {after}`
				for _, e in W.errors do if not string.find(e, "map is not loaded") then fault(`{where} | error: ` .. string.sub(e, 1, 160)) end end
				for _ = 1, 3 do if W.UI.current then W.press("Back") W.step(1) end end
				check(W.UI.current == nil, `{where} | Back does not leave it  [{device}]`)
				check(not W.UI.busy(), `{where} | the controls stay taken  [{device}]`)
				check(W.controls == nil or W.controls.context == "play", `{where} | controls left in {W.controls and W.controls.context}  [{device}]`)
			end
		end
	end
end
-- saying no: refuse, and call the watch
local function noes(device, w, h)
	for _, k in { { "Refuse", "Refuse" }, { "Guards", "CallGuards" } } do
		local W = Stub.new({ w = w, h = h, device = device })
		W.UI = scenes.boot(W, { phase = "Day", players = { ["1"] = WANTS.jo }, day = 3, stage = 3, chapter = 3, coins = 90, rep = 50, materials = {}, wands = scenes.wands, upgrades = {}, flags = {}, records = {}, crafting = {}, customersLeft = 0, customer = scenes.customer({}) })
		W.step(0.5) W.fire("Open", "Customer", {}) W.step(1.2)
		local b = W.panel().root:FindFirstChild(k[1], true)
		if check(b, `{k[1]} | no button`) then
			W.click(b) W.step(1)
			local yes = W.panel().root:FindFirstChild("Yes", true)
			if check(yes, `{k[1]} | it never asks if you are sure`) then
				local function count() local c = 0 for _, q in W.sent do if q[1] == k[2] then c += 1 end end return c end
				local finger = { UserInputType = R.Enum.UserInputType.Touch }
				yes.InputBegan:Fire(finger) W.step(0.3) yes.InputEnded:Fire(finger) W.step(1)
				check(count() == 0, `{k[1]} | a tap was enough, it must be held  [{device}]`)
				yes.InputBegan:Fire(finger) W.step(2.5)
				check(count() == 1, `{k[1]} | held down, {k[2]} was sent {count()} times  [{device}]`)
			end
		end
	end
end
for _, v in { { "gamepad", 1920, 1080 }, { "touch", 844, 390 }, { "keyboard", 1366, 768 } } do
	for _, f in { bells, noes } do
		local ok, e = pcall(f, v[1], v[2], v[3])
		if not ok then fault(`a side walk stopped on {v[1]}: ` .. string.sub(tostring(e), 1, 300)) end
	end
	for _, coop in { false, true } do
		local ok, e = pcall(evening, v[1], v[2], v[3], coop)
		if not ok then fault(`the walk itself stopped on {v[1]}: ` .. string.sub(tostring(e), 1, 300)) end
	end
end
table.sort(order)
for _, m in order do print("FAULT " .. m .. (if faults[m] > 1 then " x" .. faults[m] else "")) end
print(if #order == 0 then `away_evening: {n} checks, six evenings, {opened} screens interrupted, no faults` else `away_evening: {#order} faults in {n} checks`)
process.exit(if #order == 0 then 0 else 1)
