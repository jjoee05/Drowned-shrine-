-- the black box: what went wrong and how smoothly it ran while real people played (src/server/Faults.luau)
local ok, log = pcall(function() return game:GetService("DataStoreService"):GetDataStore("CrookedFaults_1"):GetAsync("log") end)
if not ok then print("cannot read the box:", log) return end
if not log then print("the box is empty: nobody has played yet") return end
print("-- faults, newest first")
for i, e in log.faults do if i <= 80 then print(string.format("v%s x%d %s [%s] %s", tostring(e.v), e.n, e.w, e.p, e.m)) end end
print("-- frames a second: average, the worst dozen, memory MB, device, quality, players")
for i, e in log.perf do if i <= 60 then print(string.format("v%s %s / %s  %s MB  %s q%s  %d players  [%s]", tostring(e.v), tostring(e.fps), tostring(e.low), tostring(e.mem), e.dev, tostring(e.q), e.n, e.p)) end end
