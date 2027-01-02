--!strict
-- Remote events by name. Owner: lead.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Net = {}
Net.names = {
	-- server → client
	"State", -- (patch, full: boolean)
	"Toast", -- ({text, icon?, tone?="good"|"bad"|"info"})
	"Dialogue", -- ({speaker, text, mood?, actor?: Part, auto?: seconds, choices?: {{id,text}}, key?}) client replies DialogueReply(key, choiceId)
	"CraftBegin", -- ({jobId, wood, core, design, steps, role?, coop})  start the bench minigames
	"CraftReveal", -- ({wand, exploded: boolean, by: string})
	"Certificate", -- (certificate table, see Story/Certificate)
	"Cutscene", -- (id, params)
	"FX", -- (name, cframe|vector3, params?)
	"Sound", -- (name, vector3?, params?)
	"MissionCue", -- (kind, payload) mission-specific client cues
	"Hurt", -- ({amount, from: Vector3})
	"Teleported", -- (areaKey) client fades back in, sets atmosphere
	"Loading", -- ({on|need|keys|go, id}) the loading screen: server/LoadGate ↔ client/Loading
	"Haggle", -- ({offer, patience, beat, max})
	"Person", -- looking at somebody in the Guild Hall, both ways, see server/HallPeople
	"TitleHall", -- client → from the title to the Guild Hall, see server/HallTitle
	"FirstPay", -- server → the first money, counted out on the cart (Customers.serveAmbrose; client/FirstPay)
	"HallMe", -- server → { coins } of my own save, in the Guild Hall (HallRoom; drawn by Hud)
	"Greet", -- client → one of the four gestures, see server/HallPeople
	"Slip", -- a yes-or-no slip, both ways, see server/HallPeople
	"Duel", -- the Proving Floor, both ways, see server/HallDuel
	"Board", -- the noticeboard in the Guild Hall, both ways, see server/HallBoard
	"Case", -- the Wand Wall, both ways, see server/WallCases
	"Trade", -- the Guild Hall's trading table, both ways. server → (view | false), see server/TradeTable; client → (action, {..}), see Shared/TradeRules
	"Open", -- (panel, data?) a world prompt asks this player's client to open a panel: "Craft" | "Catalogue" | "Jobs" | "Newspaper" | "Papers" | "Customer" | "Journal"
	-- client → server
	"Loaded", -- ("hello" | id)
	"Demo", -- ("up"|"back"|"town"|"shop"|"next"|"prev") the graphics demo (Shared/DemoMode, server/Demo)
	"Tour", -- (stage: number | "home") the owner only: look at any shop stage without playing to it; nothing is saved meanwhile
	"ClientReady", "DialogueReply", -- (key, choiceId)
	"Begin", -- ({newGame: boolean}) from the title screen (host only)
	"RingBell", -- open the shop (also available as a prompt)
	"Ask", -- (questionId)
	"OfferWand", -- (wandId)
	"HaggleMove", -- ("hold" | "lower" | "charm")
	"Refuse",
	"CraftStart", -- ({pattern, wood, core, rune, coop})
	"Morning", -- ({job}) ask for a morning job; ({job, id, q}) hand it in, q 0..1 (server/Morning)
	"CraftDone", -- ({jobId, carve, core, bind, flick}) each 0..1
	"Window", -- a stand of the Great Window, both ways (server/WindowDesk)
	"HallTest", -- the card of the owner's test hall, both ways (server/HallTest)
	"GuildLetter", -- () the letter from the Guild has been read (server/GuildLetter)
	"Commission", -- the Guild's orders, both ways. client → ({look=true} | {order, wand}); server → (Commissions.view + paid | refused), see server/CommissionDesk
	"BuyUpgrade", -- (upgradeId) "stage" buys the next shop
	"ChooseJob", -- (jobId)
	"Stroll", -- (placeId | "home") take the road to a place we have been (server/Stroll)
	"FilmLeft", -- (film id) he has held the button: the server need not wait for the end either (Cast.untilLeft)
	"EquipWand", -- (wandId)
	"MissionInput", -- (kind, payload)
	"Cast", -- ({origin: Vector3, dir: Vector3, charge: number})
	"Ward", -- (on: boolean)
	"ReadyUp", -- (boolean) finish Dawn/Closing
	"Fault", -- ("fault", text) | ("perf", {fps, low, mem, q, dev}) the black box, see server/Faults
}
local folder: Folder
if RunService:IsServer() then
	folder = RS:FindFirstChild("Remotes") :: Folder
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		for _, n in Net.names do
			local r = Instance.new("RemoteEvent")
			r.Name = n
			r.Parent = folder
		end
		folder.Parent = RS
	end
else
	folder = RS:WaitForChild("Remotes") :: Folder
end
local function ev(name: string): RemoteEvent
	local r = folder:FindFirstChild(name) or folder:WaitForChild(name, 10)
	assert(r, "Net: unknown remote " .. name)
	return r :: RemoteEvent
end
function Net.fire(player: Player, name: string, ...: any)
	if type(player) == "table" and rawget(player, "said") then return (player :: any):hear(name, ...) end -- a stand-in of the hall's test (server/HallMates) has no screen
	ev(name):FireClient(player, ...)
end
function Net.all(name: string, ...: any) ev(name):FireAllClients(...) end
function Net.send(name: string, ...: any) ev(name):FireServer(...) end
function Net.on(name: string, fn: (...any) -> ()): RBXScriptConnection
	if RunService:IsServer() then
		return ev(name).OnServerEvent:Connect(function(player, ...)
			local ok, err = pcall(fn, player, ...)
			if not ok then warn(`[Net] {name} from {player.Name}: {err}`) end
		end)
	end
	return ev(name).OnClientEvent:Connect(fn)
end
return Net
