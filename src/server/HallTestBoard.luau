--!nonstrict
-- A SHOP ON THE BOARD OF THE OWNER'S TEST HALL (Jamie, 2 Jan 14:09): nobody else is there, so that asking, being let in, saying "ready" and the carriage can be tried. Owner: hands.
-- Nothing of it is real: no party in server/Hall, no seat, no server. Only server/HallTest hangs it up (Board.guest); in every other hall Board.guest is nil (test: tools/tests/hands_hallboard).
--   G.start(Board, is, drive)      is(player) → is it the owner?      drive(player) = the carriage's picture: away, and round to the same door again
--   Board calls G.see(player, view) after it has written the page, and G.press(player, what, arg) → true if it was ours
-- 1. ROWAN'S SHOP stands on the page. Ask → after a moment he lets you in → ready → it drives.   2. Your own carriage: MABEL asks to come along; take her, and she sits in it and is ready.
local G: any = { LET = 2.5, GO = 2.5, ASK = 4 }
G.SHOP = { uid = "stand_in", name = "Rowan (stand-in)", stage = 4, day = 22, rank = 3 }
G.MATE = { uid = "stand_mate", name = "Ivy (stand-in)", rank = 2 }
G.GUEST = { uid = "stand_guest", name = "Mabel (stand-in)", rank = 1 }
local Board, is, drive = nil :: any, nil :: any, nil :: any
local at = "open" -- open | asked | in | going
local ready, turn, guest, called = false, 0, "away", 0 -- guest: away | asks | in | no
local function later(s, fn) -- unless he has changed his mind by then
	turn += 1
	local mine = turn
	task.delay(s, function() if turn == mine then fn() end end)
end
local function person(q, more) local r = { uid = q.uid, name = q.name, rank = q.rank } for k, v in more or {} do r[k] = v end return r end
function G.state(): (string, string) return at, guest end
function G.see(p, v)
	if not is(p) then return end
	local me = v.mine
	if me then -- his own carriage stands at the door, a real one
		if at ~= "open" then at, ready = "open", false turn += 1 end
		if called == 0 then called = os.clock() end
		if guest == "away" and os.clock() - called > G.ASK then guest = "asks" end
		if me.lead and guest == "asks" and #me.folk < v.seats then table.insert(me.asks, person(G.GUEST)) end
		if me.lead and guest == "in" and #me.folk < v.seats then table.insert(me.folk, person(G.GUEST, { ready = true })) end
	else
		called, guest = 0, "away"
		if at == "in" or at == "going" then
			v.mine = { uid = G.SHOP.uid, name = G.SHOP.name, lead = false, going = at == "going", ready = ready, may = ready, asks = {}, folk = {
				person(G.SHOP, { lead = true, ready = true }), person(G.MATE, { ready = true }), { uid = tostring(p.UserId), name = p.DisplayName, ready = ready, rank = p:GetAttribute("Rank") },
			} }
			return
		end
	end
	table.insert(v.shops, 1, { uid = G.SHOP.uid, name = G.SHOP.name, stage = G.SHOP.stage, day = G.SHOP.day, n = 2, max = v.seats, folk = { G.MATE.name }, friend = false, asked = at == "asked", going = false })
end
function G.press(p, what, d): boolean
	if not is(p) then return false end
	if what == "ask" and d == G.SHOP.uid then
		if at == "open" then at = "asked" later(G.LET, function() at, ready = "in", false end) end
		return true
	elseif d == G.GUEST.uid and (what == "take" or what == "no") then
		if guest == "asks" then guest = if what == "take" then "in" else "no" end
		return true
	elseif at == "in" or at == "going" then
		if what == "leave" and at == "in" then at, ready = "open", false turn += 1 return true end
		if what == "ready" and at == "in" then
			ready = d == true
			turn += 1
			if ready then later(G.GO, function()
				at = "going"
				later(1.5, function()
					drive(p)
					at, ready = "open", false
				end)
			end) end
			return true
		end
		return what ~= "look" and what ~= "orders"
	end
	return false
end
function G.start(board, mine, go) Board, is, drive = board, mine, go Board.guest = G end
return G
