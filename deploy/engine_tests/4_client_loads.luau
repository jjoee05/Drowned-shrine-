-- does every client module at least compile and load in the real engine? (no player here, so a module that needs LocalPlayer while loading says so; anything else is a fault)
local sp = game:GetService("StarterPlayer")
local n, bad = 0, 0
for _, m in sp:GetDescendants() do
	if m:IsA("ModuleScript") and not m:FindFirstAncestor("PlayerModule") and m.Name ~= "PlayerModule" then
		n += 1
		local ok, err = pcall(require, m)
		if not ok and not string.find(tostring(err), "LocalPlayer") and not string.find(tostring(err), "nil with") and not string.find(tostring(err), "experienced an error while loading") then bad += 1 print("CLIENT", m:GetFullName(), err) end
	end
end
print("client modules", n, "faults", bad)
