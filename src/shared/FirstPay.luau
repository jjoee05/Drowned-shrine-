--!nonstrict
-- THE FIRST MONEY WE EVER EARN. Ambrose counts it out on the cloth of the cart, coin by coin: nine, and then, no, ten. It lies there in the lantern's light until we take it. Pure. Owner: day.
-- Server: Customers (serveAmbrose). Client: client/FirstPay. Test: tools/tests/day_firstpay.
--   at = the middle of the place on the cloth, its -Z towards the customer, so +Z is our side
local V3, CF = Vector3.new, CFrame.new
local Pay = { WAY = 0.42, EACH = 0.24, DOUBT = 1.0, WAIT = 14, SIZE = 0.3, THICK = 0.034 } -- DOUBT: how long he looks at nine coins before he puts down the tenth
local function h(n) local x = math.sin(n * 127.1 + 311.7) * 43758.5453 return x - math.floor(x) end
function Pay.leaves(i: number, n: number): number -- when coin i leaves his hand
	return (i - 1) * Pay.EACH + (if i == n and n > 1 then Pay.DOUBT else 0)
end
function Pay.long(n: number): number return Pay.leaves(n, n) + Pay.WAY + 0.25 end -- all of them lie still
function Pay.rest(i: number, n: number): CFrame -- two rows, not quite straight; the last one by itself, nearest to us
	local turn = CFrame.Angles(0, h(i) * 6.28, 0)
	if i == n and n > 1 then return CF(0.17, 0, 0.44) * turn end
	local row = (n - 1) // 2 + (n - 1) % 2
	local back = i > row
	local k = if back then i - row else i
	local many = if back then n - 1 - row else row
	return CF((k - (many + 1) / 2) * 0.35 + 0.12 + (h(i + 3) - 0.5) * 0.05, 0, (if back then 0.08 else -0.24) + (h(i + 7) - 0.5) * 0.06) * turn
end
function Pay.fly(from: Vector3, at: CFrame, i: number, n: number, t: number): CFrame? -- t = seconds since he began; nil = still in his hand
	local x = t - Pay.leaves(i, n)
	if x < 0 then return nil end
	local lie = at * Pay.rest(i, n)
	local u = math.min(1, x / Pay.WAY)
	if u < 1 then
		local p = from:Lerp(lie.Position, u) + V3(0, 1.1 * u * (1 - u), 0)
		return CF(p) * CFrame.Angles(u * 9 + i, i * 2, u * 5)
	end
	local y = x - Pay.WAY -- it rings round on its edge and lies down
	local lean = 0.55 * math.exp(-y * 9)
	return lie * CF(0, Pay.THICK / 2 + lean * Pay.SIZE * 0.4, 0) * CFrame.Angles(0, y * 16 * math.exp(-y * 5), 0) * CFrame.Angles(lean, 0, 0)
end
return Pay
