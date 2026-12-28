--!strict
-- The replicated state and common records. Owner: lead.
export type Affinity = { care: number, power: number, precision: number, luck: number, nature: number, mischief: number }
export type Wand = {
	id: string, name: string, wood: string, core: string, rune: string, handle: string, length: number, pattern: string?, -- nil = made before patterns existed
	grade: number, tier: string, temper: number, aff: Affinity, value: number, power: number,
	given: boolean, history: string, maker: string,
	marks: { { step: string, kind: string, text: string, at: number? } }?, -- slips that stay visible, at most 6 (CraftLink); at = 0 grip .. 1 tip; nil on older wands
}
export type CustomerView = { -- what every player may know
	id: string, name: string, look: string, want: string, greeting: string, budget: number, story: boolean,
	stage: string, -- "arriving" | "talking" | "testing" | "haggling" | "leaving"
	questions: { { id: string, text: string, asked: boolean } },
	tools: { string }, papers: { [string]: string }?, clues: { ClueView }, offer: number?, wandId: string?, wish: string?,
}
export type ClueView = { id: string, channel: string, text: string, private: boolean, finder: string? } -- never says if it is a red herring
export type PlayerInfo = { name: string, coat: number, ready: boolean, hp: number, maxHp: number, down: boolean, wandId: string?, where: string }
export type NightJob = { id: string, kind: string, title: string, blurb: string, area: string, danger: number, reward: string, unlocked: boolean, best: string? }
export type State = {
	phase: string, -- Title | Dawn | Day | Closing | Night | Finale | Ending
	day: number, stage: number, chapter: number, coins: number, rep: number,
	materials: { [string]: number }, wands: { [string]: Wand }, upgrades: { [string]: boolean },
	customer: CustomerView?, customersLeft: number, jobs: { NightJob }, paper: any?, order: any?,
	players: { [string]: PlayerInfo }, objective: string, flags: { [string]: any }, timer: number?, -- server time when it runs out
	mission: any?, -- {id, title, objective, step, bars = {{label,value,max,color}}, prompt}
}
return {}
