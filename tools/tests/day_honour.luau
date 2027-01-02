--!nocheck
-- lune run tools/tests/day_honour : the fourteenth shield on the real built hall, with the real client, server and times. Not Roblox. Owner: day
local fs, luau, R = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local n, bad = 0, 0
local function ok(c, m) n += 1 if not c then bad += 1 print("  FAIL " .. m) end end
local H = require("../../src/shared/HallHonour")
-- times
local seen = {}
for t = 0, H.END, 1 / 30 do local i, k = H.name(t) if i and k > 0.9 then seen[i] = true end ok(H.dark(t) >= 0 and H.dark(t) <= 1 and H.fire(t) > 0.4 and H.fire(t) < 1.75, "out of bounds at " .. t) end
for i = 1, 13 do ok(seen[i], "name " .. i .. " is never read") end
ok(H.name(H.FALL) == nil and H.card(H.FALL) == 0 and H.card(H.CARD + 2) == 1 and H.card(H.END) == 0 and H.fire(0) == 1 and H.dark(H.END) == 0, "begins and ends as always")
ok(H.END < 27, "too long: " .. H.END)
local was = 0
for s = 0, 3, 0.05 do local d = H.cloth(s, 13) ok(d >= was and d <= 13, "the cloth goes up") was = d end
ok(select(3, H.cloth(3, 13)) == 1, "the cloth stays on the hearth")
-- the server: once, only him, only when he has stood there, never at a table
local V3, CF = R.Vector3.new, R.CFrame.new
local sent, saves = {}, { a = { flags = {} }, b = { flags = {} }, c = { flags = { fourteenth = true } } }
local function man(id, makers) local at = {} at.Makers = makers return { id = id, UserId = #id + string.byte(id), DisplayName = "Maker " .. id, Parent = true, pos = V3(0, 0, 200), GetAttribute = function(_, k) return at[k] end, SetAttribute = function(_, k, v) at[k] = v end } end
local A, B, C = man("a", string.rep("1", 13)), man("b", string.rep("1", 12) .. "0"), man("c", string.rep("1", 13))
local stubs = { ["./Maps"] = { marker = function() return CF(0, 0, 0) end }, ["./Players"] = { list = function() return { A, B, C } end, uid = function(p) return p.id end, root = function(p) return { Position = p.pos } end } }
local shared = { HallHonour = H, Net = { all = function(...) table.insert(sent, { ... }) end } }
local senv = { game = { GetService = function() return { Shared = shared } end }, require = function(x) return type(x) == "string" and stubs[x] or x end }
local Server = luau.load(fs.readFile("src/server/HallHonour.luau"), { debugName = "server", environment = setmetatable(senv, { __index = { string = string, math = math, type = type, pairs = pairs, pcall = pcall, warn = warn, tostring = tostring, os = os } }) })()
local refuse = true
local Saves = { saveOf = function(u) return saves[u] end, change = function(u, f) if refuse then return false end f(saves[u]) return true end }
local now = 0
local function wait(s) for _ = 1, s * 2 do now += 0.5 Server.step(Saves, now, 0.5) end end
wait(30) ok(#sent == 0 and C:GetAttribute("Fourteenth"), "far away: nothing, but the old honour is known")
for _, p in { A, B, C } do p.pos = V3(0, 0, -8) end
wait(6) ok(#sent == 0, "too soon")
wait(10) ok(#sent == 0 and not saves.a.flags.fourteenth, "a save that cannot be written: no show")
refuse = false
Server.free = function() return false end wait(20) ok(#sent == 0, "never while he trades")
Server.free = function() return true end wait(12)
ok(#sent == 1 and sent[1][2] == "HallHonour" and sent[1][3].user == A.UserId and saves.a.flags.fourteenth == true, "him, once, written first: " .. #sent)
wait(90) ok(#sent == 1 and not saves.b.flags.fourteenth, "never again, and not for twelve lamps")
-- this screen, in the real hall
local function signal() local s = { l = {} } function s:Connect(f) table.insert(s.l, f) return {} end function s:Fire(...) for _, f in s.l do f(...) end end return s end
local hall = require("../../world/Area_hall")(require("../../world/lib/Kit"))
local veil, sh = hall:FindFirstChild("Prop_hall_veil", true), hall:FindFirstChild("Prop_hall_shield_14", true)
ok(veil and sh, "shield and cloth are in the map")
local render, warned, heard, on, shots, attr, made = signal(), {}, {}, {}, 0, {}, {}
local function thing(class, p) local t = { Class = class, Parent = true } for k, v in p or {} do t[k] = v end function t:Destroy() t.gone = true t.Parent = nil end function t:FindFirstChildOfClass() return nil end t.ViewportSize = nil table.insert(made, t) return t end
local hearth = { power = 1 }
local move = V3(0, 0, 0)
local me = { UserId = 7, GetAttribute = function(_, k) return attr[k] end, WaitForChild = function() return {} end, Character = { FindFirstChildOfClass = function() return { MoveDirection = move } end } }
me.Character.FindFirstChildOfClass = function() return { MoveDirection = move } end
local mods = {
	Audio = { play = function(k) table.insert(heard, k) end }, HearthFire = hearth,
	Camera = { cutscene = function(f) shots += 1 local cf = f(0, 0) assert(cf) return { stop = function() shots -= 1 end } end },
	UI = { Theme = { new = thing, text = function() return thing("TextLabel") end, F = {} } },
}
local sh2 = { HallHonour = H, Story = { Names = { vanished = (function() local l = {} for i = 1, 13 do l[i] = { name = "N" .. i, shop = "S" .. i } end return l end)() } }, Net = { on = function(k, f) on[k] = f end } }
local cam = { ViewportSize = { X = 844, Y = 390 }, CFrame = CF() }
local env = { game = { GetService = function(_, s) return ({ ReplicatedStorage = { WaitForChild = function() return sh2 end }, RunService = { RenderStepped = render }, Players = { LocalPlayer = me }, Lighting = {} })[s] end },
	workspace = { FindFirstChild = function(_, k) return k == "Area_hall" and hall or nil end, CurrentCamera = cam }, script = { Parent = setmetatable({ FindFirstChild = function(_, k) return mods[k] end }, { __index = mods }) },
	require = function(x) return x end, Color3 = R.Color3, CFrame = R.CFrame, Vector3 = R.Vector3, Vector2 = R.Vector2, UDim2 = R.UDim2, warn = function(...) table.insert(warned, table.concat({ ... }, " ")) end }
local M = luau.load(fs.readFile("src/client/HallHonour.luau"), { debugName = "client", environment = setmetatable(env, { __index = { string = string, math = math, type = type, pairs = pairs, pcall = pcall, tostring = tostring, table = table, next = next, ipairs = ipairs, typeof = typeof, tonumber = tonumber } }) })()
M.init() M.start()
local function run(s) for _ = 1, math.ceil(s * 30) do render:Fire(1 / 30) end end
local function cloth() for _, p in veil:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 1 then return true end end return false end
run(2) ok(cloth(), "the cloth hangs until then")
on.Cutscene("Something", {}) run(1) ok(M.debug() == nil, "other scenes are not his")
on.Cutscene("HallHonour", { user = 7, name = "Jamie" })
run(1) ok(shots == 1, "he looks up") ok(hearth.power > 1, "the fire leaps")
run(H.HUSH - 1) local bells = 0 for _, k in heard do if k == "bell_silver" then bells += 1 end end ok(bells == 13, "thirteen bells: " .. bells)
ok(cloth(), "still covered") run(H.CARD - H.HUSH + 2) ok(not cloth(), "the cloth is down")
run(H.END - H.CARD) ok(shots == 0 and hearth.power == 1 and M.debug() == nil, "afterwards all as before")
local left = 0 for _, t in made do if (t.Class == "Part" or t.Class == "ScreenGui" or t.Class == "ColorCorrectionEffect") and not t.gone then left += 1 end end ok(left == 0, "left behind: " .. left)
on.Cutscene("HallHonour", { user = 8, name = "Another" }) run(3) ok(shots == 0, "nobody takes another's eyes") run(H.END) ok(not cloth(), "and mine stays bare")
on.Cutscene("HallHonour", { user = 7 }) run(3) ok(shots == 1, "again his") move = V3(1, 0, 0) run(1) ok(shots == 0, "he may walk on") run(H.END) ok(hearth.power == 1, "and the hall ends it by itself")
on.Cutscene("HallHonour", "rubbish") run(1)
ok(#warned == 0, "warned: " .. tostring(warned[1]))
print(if bad == 0 then `day_honour: all good, {n} checks, {math.floor(H.END * 10) / 10} s` else `day_honour: {bad} FAILED of {n}`)
