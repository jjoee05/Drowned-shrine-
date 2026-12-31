--!nonstrict
-- The very first thing a player sees: our own screen instead of the grey one. client/Loading takes it from here. Owner: hands.
local First = game:GetService("ReplicatedFirst")
local ok, Screen = pcall(require, script:WaitForChild("LoadScreen"))
if ok then ok = pcall(Screen.show, nil, "Somebody is looking for the key.", true) end
if ok then First:RemoveDefaultLoadingScreen() end
task.delay(75, function() if ok and Screen.up and not Screen.owned then Screen.hide(1) end end) -- whatever has gone wrong, nobody sits in the dark for ever
