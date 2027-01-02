--!nonstrict
-- HOW ONE COMES TO THE BENCH. Owner: day. Jamie, 2 Jan: "the wand making thing doesn't make sense". It was a hard cut: one moment in front of the counter, the next in a room nobody had walked into.
-- Now the eye leans down over the bench one is standing at, the light goes for a third of a second, and comes up on the work: it is this bench, seen from close to.
--   BenchDoor.enter(open)    open() is called once, always, at most 0.8 s later: in the dark, or at once if there is no bench near or no camera to lead
local Players, RunService = game:GetService("Players"), game:GetService("RunService")
local M = { LEAN = 0.8, DARK = 0.3, UP = 0.45, NEAR = 16 }
local CF, V3 = CFrame.new, Vector3.new
local Camera = nil
local function smooth(k) k = math.clamp(k, 0, 1) return k * k * (3 - 2 * k) end
-- the bench one stands at: where its marker is, and which way it looks. maps = what is in the world
function M.find(at: Vector3, maps: { Instance })
	local best, bd, cart = nil, M.NEAR, nil
	for _, m in maps do
		local marks = (string.match(m.Name, "^Shop%d") or string.match(m.Name, "^Area_road")) and m:FindFirstChild("Markers")
		if marks then for i = 1, 4 do
			local p = marks:FindFirstChild(if i == 1 then "Bench" else "Bench" .. i)
			if p then
				local d = (p.CFrame.Position - at).Magnitude
				if d < bd then
					best, bd, cart = p.CFrame, d, nil
					if not string.match(m.Name, "^Shop[3-6]") then -- a cart or a wagon IS the bench (Shared/WorkPlace): one turns to it, and not to the stump beside the fire
						local c = marks:FindFirstChild("Cart") or marks:FindFirstChild("Bell")
						cart = c and c.CFrame.Position
					end
				end
			end
		end end
	end
	return best, cart
end
-- the eye at time t of the lean, from where it was
function M.eye(from: CFrame, bench: CFrame, t: number, cart: Vector3?): CFrame
	if cart then
		local foot = bench.Position
		local way = (cart - foot) * V3(1, 0, 1)
		if way.Magnitude > 0.5 then
			local near = math.clamp(way.Magnitude - 4.5, 0, 1.6)
			return from:Lerp(CFrame.lookAt(foot + way.Unit * near + V3(0, 5, 0), foot + way + V3(0, 3.6, 0)), smooth(t / M.LEAN))
		end
	end
	local flat = bench.LookVector * V3(1, 0, 1)
	flat = if flat.Magnitude > 0.1 then flat.Unit else V3(0, 0, -1)
	local foot = bench.Position
	local top = foot + flat * 3 + V3(0, 3.1, 0)
	return from:Lerp(CFrame.lookAt(foot + flat * 1.1 + V3(0, 5, 0), top), smooth(t / M.LEAN))
end
local gui = nil
local function dark(): any
	if gui and gui.Parent then return gui:FindFirstChildOfClass("Frame") end
	local pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChild("PlayerGui")
	if not pg then return nil end
	gui = Instance.new("ScreenGui")
	gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = "BenchDoor", true, false, 60
	local f = Instance.new("Frame")
	f.Size, f.BackgroundColor3, f.BorderSizePixel, f.BackgroundTransparency = UDim2.fromScale(1, 1), Color3.new(0, 0, 0), 0, 1
	f.Parent = gui
	gui.Parent = pg
	return f
end
local busy = false
function M.enter(open: () -> ())
	local root = Players.LocalPlayer and Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	local bench, cart = nil, nil
	if root then bench, cart = M.find(root.Position, workspace:GetChildren()) end
	if busy or not bench or not Camera or not Camera.cutscene or Camera.mode ~= "play" then return open() end
	busy = true
	local from = Camera.cframe or workspace.CurrentCamera.CFrame
	local veil, t, opened, con = dark(), 0, false, nil
	local lead = Camera.cutscene(function(s) return M.eye(from, bench, s, cart), nil end, { hold = true, blend = 0, sway = 0.2 })
	con = RunService.Heartbeat:Connect(function(dt)
		t += dt
		if not opened then
			if veil then veil.BackgroundTransparency = 1 - math.clamp((t - M.LEAN + M.DARK) / (M.DARK - 0.06), 0, 1) end
			if t >= M.LEAN then
				opened = true
				local ok, e = pcall(open)
				if not ok then warn("[BenchDoor] " .. tostring(e)) end
				if not lead.done then pcall(lead.stop) end -- nobody took the eye over: give it back
			end
			return
		end
		local k = (t - M.LEAN - 0.1) / M.UP -- a breath of dark, until the work is drawn
		if veil then veil.BackgroundTransparency = math.clamp(k, 0, 1) end
		if k >= 1 then
			con:Disconnect()
			busy = false
			if gui then gui:Destroy() gui = nil end
		end
	end)
end
function M.init()
	local ok, c = pcall(require, script.Parent.Camera)
	Camera = ok and c or nil
end
return M
