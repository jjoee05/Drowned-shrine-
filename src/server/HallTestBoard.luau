--!nonstrict
-- IN THE OWNER'S TEST HALL SOMEBODY ASKS TO RIDE WITH HIM (Jamie, 2 Jan 14:09). The other way round, asking for a seat in somebody else's carriage, is Tilda's (server/HallMates, nights). Owner: hands.
-- He calls his carriage; after a moment MABEL stands on the page and asks to come along; take her, and she sits in it and is ready; or say no. She is only on his page: not in server/Hall, no seat, no server.
-- Only server/HallTest hangs it up (Board.guest); in every other hall Board.guest is nil (test: tools/tests/hands_hallboard).
--   Board calls G.see(player, view) after it has written the page, and G.press(player, what, arg) → true if it was ours
local G: any = { ASK = 4 }
G.GUEST = { uid = "stand_guest", name = "Mabel (stand-in)", rank = 1 }
local is = nil :: any
local guest, called = "away", nil :: number? -- guest: away | asks | in | no
function G.see(p, v)
	if not is(p) then return end
	local me = v.mine
	if not me or not me.lead then guest, called = "away", nil return end
	called = called or os.clock()
	if guest == "away" and os.clock() - called > G.ASK then guest = "asks" end
	if #me.folk >= v.seats then return end
	if guest == "asks" then table.insert(me.asks, { uid = G.GUEST.uid, name = G.GUEST.name, rank = G.GUEST.rank }) end
	if guest == "in" then table.insert(me.folk, { uid = G.GUEST.uid, name = G.GUEST.name, rank = G.GUEST.rank, ready = true }) end
end
function G.press(p, what, d): boolean
	if d ~= G.GUEST.uid or not is(p) then return false end
	if guest == "asks" and (what == "take" or what == "no") then guest = if what == "take" then "in" else "no" end
	return true
end
function G.start(board, mine) is = mine board.guest = G end
return G
