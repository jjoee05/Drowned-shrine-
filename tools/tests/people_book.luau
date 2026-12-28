-- every customer has a body, every body its pages. Owner: people.
local fs = require("@lune/fs")
local bad, n = 0, 0
local function ok(c, t) n += 1 if not c then bad += 1 print("FAILED " .. t) end end
local book = require("../../src/shared/PeopleBook") :: any
local text = fs.readFile("src/shared/Story/Regulars.luau")
local seen = 0
for id in string.gmatch(text, '\n%s*{%s*id = "(%w+)"') do
	seen += 1
	ok(book[id], "no body for " .. id)
end
ok(seen >= 40, "only " .. seen .. " regulars")
for _, id in { "crake", "rafe", "granny", "thief" } do ok(book[id], "no body for " .. id) end
for id, b in book do
	ok(fs.isFile(`assets/people/crowd/{id}.npz`), id .. ".npz")
	ok(b.height > 4 and b.height < 7.2, id .. " is " .. b.height)
	ok(b.pieces.head and b.pieces.hands and b.pieces.eyes, id .. " lacks a head, hands or eyes")
	for name, p in b.pieces do
		local f = "assets/people/crowd/pages/" .. p[1]
		ok(fs.isFile(f .. "_c.jpg") or fs.isFile(f .. "_c.png"), `{id}.{name}: page {p[1]}`)
	end
end
print(`people_book: {seen} regulars, {n} checks, {bad} failed`)
if bad > 0 then error("failed") end
