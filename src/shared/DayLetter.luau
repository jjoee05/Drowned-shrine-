--!nonstrict
-- THE FORGED ORDER (chapter 2). A letter hangs over our counter one morning, in the Constable's name: one wand that puts out lights. It is in Hollow's hand, and his hooked V stands very small in its corner. Nobody says so.
-- Somebody comes for the wand. He gets it, or the letter is torn up in front of him; the real Constable comes the day after (Story/Dialogue forged_*). Pure: words, places, clocks. Owner: day.
-- server: Game (morning, prompt), Customers (the man). client: client/DayLetter. State: order.forged while it is due; flags.forged = "here" | "sold" | "torn" | "left", flags.forgedDay
local Letter = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
Letter.SIZE = { 0.98, 1.32 } -- of the sheet, in studs
Letter.CANVAS = { 700, 943 }
Letter.HEAD = "To the Wand Cart, Lantern Lane"
Letter.LINES = { "One wand, please, that puts out lights.", "It is for the Watch. My man will call today. He does not talk much.", "There is no need to mention it to me when we meet." }
Letter.HIGH = { 134, 164, 112 } -- how much room each of them takes on the sheet
Letter.NAME = "M. Brack, Constable"
Letter.ORDER = { id = "forged", from = "Constable Brack", title = "For The Watch", text = "One wand, please, that puts out lights. My man will call today. There is no need to mention it to me.", want = "douse", minGrade = 22 }
Letter.MAN = { name = "The Watch's man", first = "the Watch's man", hello = "Good evening.", want = "It is in the letter.", thanks = "He will be so pleased. It is very bright out there.", torn = "As you like. He only ever asks once." }
Letter.GOAL = { read = "A letter hangs over the counter. Read it", choose = "Give him the wand, or tear up the letter" }
Letter.AT = V3(1.75, 5.62, 4.87) -- from the marker Customer, in the town cart: nailed to the rail over the counter, our side, right of the cushion
Letter.HOLD = 14 -- so long it stays up in front of you, if you do not walk away
Letter.WALK = 3 -- further than this from where you read it: it goes back to its nail
function Letter.due(flags, stage: number, chapter: number, order, day: number): boolean -- another order may wait a day for it, unless it is for today
	return stage == 2 and chapter == 2 and (flags.chapterDay or 1) >= 2 and flags.forged == nil and (order == nil or order.due > day)
end
function Letter.spot(customer: CFrame): CFrame return CF(customer.Position + Letter.AT) * A(0, math.pi, 0) end -- its face (-Z) towards us, who stand at +Z of it
local function sm(a, b, t) local u = math.clamp((t - a) / (b - a), 0, 1) return u * u * (3 - 2 * u) end
Letter.sm = sm
-- on its one nail it hangs a little askew and never quite still
function Letter.hang(t: number): CFrame return CF(0, 0.6, 0) * A(0.05 + 0.018 * math.sin(t * 0.9) + 0.01 * math.sin(t * 2.3), 0, 0.045 + 0.014 * math.sin(t * 1.3)) * CF(0, -0.6, 0) end
-- held up to be read: k = 0 on the nail .. 1 before the eyes. It comes in an arc, and turns to us on the way
function Letter.held(cam: CFrame, tall: number): CFrame -- tall = the vertical field of view in radians: it fills four fifths of the height, on a phone as on a television
	return cam * CF(0, 0, -(Letter.SIZE[2] / 0.80) / (2 * math.tan(tall / 2))) * A(0.02, math.pi, -0.015)
end
-- torn across from the top, slowly and then all at once; both halves swing down and fall. i = -1 | 1 → how the half lies from where the sheet hung
Letter.TEAR = 2.6
function Letter.torn(i: number, t: number): CFrame
	local open = 0.10 * sm(0.05, 0.55, t) + 0.5 * sm(0.5, 0.75, t)
	local fall = math.max(0, t - 0.62 - (if i > 0 then 0.12 else 0))
	local drop = 2.1 * fall * fall / (1 + 0.55 * fall) -- paper: it sails
	return CF(i * (0.05 * sm(0, 0.5, t) + 0.35 * fall) + 0.16 * math.sin(fall * 6 + i), -drop, -0.35 * fall) * A(0.9 * math.sin(fall * 5) * math.min(1, fall * 2), 0, -i * open - i * fall * 1.1)
end
return Letter
