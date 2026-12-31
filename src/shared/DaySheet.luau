--!nonstrict
-- THE INSPECTOR'S WORD at the counter instead of on a page: what the server says of it (State.sheet = { n, at, stars, actor }). How it looks: client/DaySheet, client/Anim/day_stamp, client/Anim/day_sheet. Owner: day.
local Sheet = { SHOWN = 4.75, LONG = 10 } -- seconds until the board is turned to us, and until it is put away
function Sheet.stars(score: number): number return if score >= 82 then 5 elseif score >= 70 then 4 elseif score >= 58 then 3 elseif score >= 34 then 2 else 1 end
return Sheet
