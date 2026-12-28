--!nocheck
local S = "../../src/shared/Story/"
local m = {}
for _, n in { "Util", "Names", "Wants", "Covers", "Clues", "Papers", "Dialogue", "Newspaper", "Certificate", "Jobs", "Tips", "Toasts", "Journal", "Wrong", "Riddles", "Credits" } do
	local ok, e = pcall(require, S .. n)
	if not ok then print("FAIL", n, e) end
	m[n] = e
end
local x = m.Papers.person(math.random, m.Covers.list[1], 5)
print(x.name, x.papers.issued, m.Papers.today(100).text)
